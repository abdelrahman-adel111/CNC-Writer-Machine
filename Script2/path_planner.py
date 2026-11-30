"""
path_planner.py
Stage 2B & 2C: Glyph-to-Path Generation, Bounds Validation, and Step Conversion.
"""

from dataclasses import dataclass
from typing import List, Tuple
from config import PlotterConfig
from text_processor import TextLayoutEngine


@dataclass(frozen=True)
class PathPoint:
    pen_down: bool      # False = MOVE_UP (travel), True = MOVE_DOWN (draw)
    x_mm: float
    y_mm: float


@dataclass(frozen=True)
class MotionCommand:
    """
    Matches cnc_firmware.c / cnc_sender.py protocol:
      - 'U'       : Pen up
      - 'D'       : Pen down
      - 'M dx dy' : Relative stepper move in integer steps
      - 'H'       : Home
    """
    op: str             # 'U', 'D', 'M', or 'H'
    dx: int = 0
    dy: int = 0

    def to_protocol_str(self) -> str:
        if self.op == "M":
            return f"M {self.dx} {self.dy}"
        return self.op


class MotionPlanner:
    def __init__(self, config: PlotterConfig, layout_engine: TextLayoutEngine):
        self.cfg = config
        self.layout = layout_engine

    def generate_page_paths(self, page_lines: List[str]) -> List[PathPoint]:
        """
        Convert a single page of text lines into a sequence of target (x_mm, y_mm)
        positions with pen state (up/down).
        """
        waypoints: List[PathPoint] = []
        cursor_y = self.cfg.margin_mm

        for line in page_lines:
            cursor_x = self.cfg.margin_mm
            for idx, ch in enumerate(line):
                if ch == " ":
                    cursor_x += self.cfg.word_spacing_mm
                    continue

                char_width_mm, strokes_mm = self.layout.get_glyph_data(ch)

                for stroke in strokes_mm:
                    if not stroke:
                        continue
                    # Move to start of stroke with pen UP
                    start_x = cursor_x + stroke[0][0]
                    start_y = cursor_y + stroke[0][1]
                    waypoints.append(PathPoint(pen_down=False, x_mm=start_x, y_mm=start_y))

                    # Draw through remaining points of stroke with pen DOWN
                    for pt_x, pt_y in stroke[1:]:
                        waypoints.append(
                            PathPoint(
                                pen_down=True,
                                x_mm=cursor_x + pt_x,
                                y_mm=cursor_y + pt_y,
                            )
                        )

                cursor_x += char_width_mm
                if idx < len(line) - 1 and line[idx + 1] != " ":
                    cursor_x += self.cfg.char_spacing_mm

            cursor_y += self.cfg.line_spacing_mm

        return waypoints

    def validate_bounds(self, waypoints: List[PathPoint], clamp: bool = False) -> List[PathPoint]:
        """
        Safety gate: verify all coordinates lie within [margin, paper_dim - margin].
        If clamp=False (default), raises ValueError on out-of-bounds points.
        """
        validated: List[PathPoint] = []
        for wp in waypoints:
            x, y = wp.x_mm, wp.y_mm
            out_x = x < self.cfg.safe_x_min - 1e-6 or x > self.cfg.safe_x_max + 1e-6
            out_y = y < self.cfg.safe_y_min - 1e-6 or y > self.cfg.safe_y_max + 1e-6

            if out_x or out_y:
                if not clamp:
                    raise ValueError(
                        f"Coordinate ({x:.2f}, {y:.2f}) exceeds safe bounds "
                        f"X:[{self.cfg.safe_x_min}, {self.cfg.safe_x_max}], "
                        f"Y:[{self.cfg.safe_y_min}, {self.cfg.safe_y_max}]."
                    )
                x = min(max(x, self.cfg.safe_x_min), self.cfg.safe_x_max)
                y = min(max(y, self.cfg.safe_y_min), self.cfg.safe_y_max)

            validated.append(PathPoint(pen_down=wp.pen_down, x_mm=x, y_mm=y))
        return validated

    def _emit_chunked_move(self, commands: List[MotionCommand], dx: int, dy: int) -> None:
        """Split any move exceeding firmware MAX_STEPS (30000) into safe chunks."""
        limit = self.cfg.max_step_chunk
        rem_x, rem_y = dx, dy
        while rem_x != 0 or rem_y != 0:
            step_x = max(-limit, min(limit, rem_x))
            step_y = max(-limit, min(limit, rem_y))
            commands.append(MotionCommand("M", step_x, step_y))
            rem_x -= step_x
            rem_y -= step_y

    def waypoints_to_commands(self, waypoints: List[PathPoint], return_home: bool = True) -> List[MotionCommand]:
        """
        Convert absolute millimeter waypoints into relative integer step commands
        ('U', 'D', 'M dx dy') while tracking accumulated integer steps to prevent
        floating-point rounding drift.
        """
        commands: List[MotionCommand] = []
        current_steps_x = 0
        current_steps_y = 0
        pen_is_down = False

        # Ensure pen starts UP
        commands.append(MotionCommand("U"))

        for wp in waypoints:
            target_steps_x = round(wp.x_mm * self.cfg.steps_per_mm_x)
            target_steps_y = round(wp.y_mm * self.cfg.steps_per_mm_y)

            dx = target_steps_x - current_steps_x
            dy = target_steps_y - current_steps_y

            if not wp.pen_down:
                # Travel move: lift pen first if currently down
                if pen_is_down:
                    commands.append(MotionCommand("U"))
                    pen_is_down = False
                if dx != 0 or dy != 0:
                    self._emit_chunked_move(commands, dx, dy)
            else:
                # Drawing move: lower pen first if currently up
                if not pen_is_down:
                    commands.append(MotionCommand("D"))
                    pen_is_down = True
                if dx != 0 or dy != 0:
                    self._emit_chunked_move(commands, dx, dy)

            current_steps_x = target_steps_x
            current_steps_y = target_steps_y

        # Lift pen at end of page
        if pen_is_down:
            commands.append(MotionCommand("U"))

        # Return carriage to (0, 0) origin so next page or run starts cleanly
        if return_home and (current_steps_x != 0 or current_steps_y != 0):
            self._emit_chunked_move(commands, -current_steps_x, -current_steps_y)

        return commands
