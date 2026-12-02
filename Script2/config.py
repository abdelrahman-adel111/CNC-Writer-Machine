"""
config.py
Configuration Constants for CNC Plotter Text-to-Motion Pipeline (Script 2)
"""

from dataclasses import dataclass


@dataclass(frozen=True)
class PlotterConfig:
    # Paper & Margin Dimensions (mm)
    paper_width_mm: float = 210.0          # A4 width
    paper_height_mm: float = 297.0         # A4 height
    margin_mm: float = 10.0                # Safe margin on all 4 sides

    # Font & Spacing Settings (mm)
    font_name: str = "futural"             # Hershey single-stroke font name
    # Standard cap height in Hershey grid units
    hershey_base_height: float = 21.0
    font_height_mm: float = 3.8            # Smaller character height on paper
    char_spacing_mm: float = 1.0           # Horizontal gap between characters
    word_spacing_mm: float = 3.0           # Horizontal gap for spaces between words
    line_spacing_mm: float = 8.5           # Comfortable vertical spacing between lines

    # Mechanical Stepper Calibration
    steps_per_mm_x: float = 200.0          # T8 Lead Screw (8mm/rev) @ 1/8 microstepping
    steps_per_mm_y: float = 200.0          # T8 Lead Screw (8mm/rev) @ 1/8 microstepping
    max_step_chunk: int = 30000            # Firmware limit: |dx|, |dy| <= 30000

    # Serial Connection Settings
    serial_port: str = "COM3"
    baud_rate: int = 9600
    serial_timeout_s: float = 60.0

    @property
    def max_line_width_mm(self) -> float:
        return self.paper_width_mm - (2.0 * self.margin_mm)

    @property
    def max_page_height_mm(self) -> float:
        return self.paper_height_mm - (2.0 * self.margin_mm)

    @property
    def max_lines_per_page(self) -> int:
        return int(self.max_page_height_mm // self.line_spacing_mm)

    @property
    def scale(self) -> float:
        return self.font_height_mm / self.hershey_base_height

    @property
    def safe_x_min(self) -> float:
        return self.margin_mm

    @property
    def safe_x_max(self) -> float:
        return self.paper_width_mm - self.margin_mm

    @property
    def safe_y_min(self) -> float:
        return self.margin_mm

    @property
    def safe_y_max(self) -> float:
        return self.paper_height_mm - self.margin_mm
