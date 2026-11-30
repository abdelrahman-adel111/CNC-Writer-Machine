"""
script2_main.py
Main Orchestrator for Script 2:
Takes final text -> prepares & paginates -> generates paths -> validates bounds ->
converts to stepper commands -> transmits to PIC16F877A via cnc_sender.py.

Usage:
    python script2_main.py --port COM3 --text "Hello CNC World!"
    python script2_main.py --port COM3 --file input.txt --dry-run
"""

import argparse
from pathlib import Path
from typing import List

from config import PlotterConfig
from text_processor import TextLayoutEngine
from path_planner import MotionCommand, MotionPlanner
from cnc_sender import CNCSender, CNCError


def execute_commands_on_cnc(cnc: CNCSender, commands: List[MotionCommand]) -> None:
    """Transmit a list of MotionCommands sequentially, waiting for 'OK' after each."""
    for cmd in commands:
        if cmd.op == "U":
            cnc.pen_up()
        elif cmd.op == "D":
            cnc.pen_down()
        elif cmd.op == "M":
            cnc.move(cmd.dx, cmd.dy)
        elif cmd.op == "H":
            cnc.home()
        else:
            raise ValueError(f"Unsupported motion op: {cmd.op}")


def run_pipeline(
    raw_text: str,
    config: PlotterConfig,
    dry_run: bool = False,
    unsupported_policy: str = "replace",
    clamp_bounds: bool = False,
) -> List[List[MotionCommand]]:
    """
    Full Script 2 processing pipeline returning per-page MotionCommand lists.
    If dry_run=False, transmits each page to the CNC plotter via CNCSender.
    """
    layout = TextLayoutEngine(config)
    planner = MotionPlanner(config, layout)

    # 1. Text Preparing
    prepared_text = layout.prepare_text(raw_text, unsupported_policy=unsupported_policy)

    # 2. Word Wrapping & Pagination
    wrapped_lines = layout.wrap_text(prepared_text)
    pages = layout.paginate(wrapped_lines)

    all_page_commands: List[List[MotionCommand]] = []
    for page_idx, page_lines in enumerate(pages, start=1):
        # 3. Glyph to Path Generation
        waypoints = planner.generate_page_paths(page_lines)
        # 4. Bounds Validation (Safety Gate)
        safe_waypoints = planner.validate_bounds(waypoints, clamp=clamp_bounds)
        # 5. Steps & Commands Conversion
        commands = planner.waypoints_to_commands(safe_waypoints, return_home=True)
        all_page_commands.append(commands)

    if dry_run:
        for idx, cmds in enumerate(all_page_commands, start=1):
            print(f"--- Page {idx}/{len(all_page_commands)}: {len(cmds)} commands ---")
            for c in cmds[:15]:
                print(" ", c.to_protocol_str())
            if len(cmds) > 15:
                print(f"  ... ({len(cmds) - 15} more commands)")
        return all_page_commands

    # 6. Serial Transmission via cnc_sender.py
    cnc = CNCSender(port=config.serial_port, baud=config.baud_rate, timeout=config.serial_timeout_s)
    try:
        cnc.home()
        for page_idx, commands in enumerate(all_page_commands, start=1):
            print(f"[Page {page_idx}/{len(all_page_commands)}] Sending {len(commands)} commands...")
            execute_commands_on_cnc(cnc, commands)
            if page_idx < len(all_page_commands):
                input(f"Page {page_idx} finished. Load next A4 sheet and press Enter to continue...")
        print("All pages plotted successfully.")
    except CNCError as err:
        print(f"CNC Communication Error: {err}")
        raise
    finally:
        cnc.close()

    return all_page_commands


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Script 2: Text-to-CNC Plotter Pipeline")
    source_group = parser.add_mutually_exclusive_group(required=True)
    source_group.add_argument("--text", type=str, help="Direct input text string to plot")
    source_group.add_argument("--file", type=Path, help="Path to UTF-8 text file to plot")

    parser.add_argument("--port", type=str, default="COM3", help="Serial port (e.g., COM3 or /dev/ttyUSB0)")
    parser.add_argument("--steps-x", type=float, default=80.0, help="Stepper calibration: steps per mm on X")
    parser.add_argument("--steps-y", type=float, default=80.0, help="Stepper calibration: steps per mm on Y")
    parser.add_argument("--font-height", type=float, default=5.0, help="Character height in mm (default: 5.0)")
    parser.add_argument("--dry-run", action="store_true", help="Generate commands without opening Serial port")
    parser.add_argument(
        "--unsupported",
        choices=["replace", "ignore", "strict"],
        default="replace",
        help="How to handle non-ASCII characters",
    )
    parser.add_argument("--clamp", action="store_true", help="Clamp out-of-bounds coordinates instead of raising")
    return parser.parse_args()


if __name__ == "__main__":
    args = parse_args()
    raw_input_text = args.text if args.text is not None else args.file.read_text(encoding="utf-8")

    cfg = PlotterConfig(
        serial_port=args.port,
        steps_per_mm_x=args.steps_x,
        steps_per_mm_y=args.steps_y,
        font_height_mm=args.font_height,
    )

    run_pipeline(
        raw_text=raw_input_text,
        config=cfg,
        dry_run=args.dry_run,
        unsupported_policy=args.unsupported,
        clamp_bounds=args.clamp,
    )
