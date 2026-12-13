"""
text_processor.py
Stage 1 & 2A: Text Preparing, Glyph Metric Measurement,
Word Wrapping, and Pagination.
"""

from typing import Dict, List, Tuple

from HersheyFonts import HersheyFonts
from config import PlotterConfig

GlyphData = Tuple[float, List[List[Tuple[float, float]]]]


class TextLayoutEngine:
    def __init__(self, config: PlotterConfig):
        self.cfg = config
        self.hf = HersheyFonts()
        self.hf.load_default_font(self.cfg.font_name)
        self._glyph_cache: Dict[str, GlyphData] = {}

    def prepare_text(
        self,
        raw_text: str,
        unsupported_policy: str = "replace",
    ) -> str:
        valid_policies = {"replace", "ignore", "strict"}
        if unsupported_policy not in valid_policies:
            raise ValueError(f"Unknown unsupported_policy: {unsupported_policy}")

        if not raw_text or not raw_text.strip():
            raise ValueError("Input text is empty; nothing to plot.")

        text = (
            raw_text.replace("\r\n", "\n")
            .replace("\r", "\n")
            .replace("\t", "    ")
        )

        lines = [line.rstrip() for line in text.strip().split("\n")]
        lines = [line for line in lines if line != ""]
        if not lines:
            raise ValueError("Input text contains only whitespace/empty lines.")

        cleaned_lines: List[str] = []
        for line in lines:
            out_chars: List[str] = []
            for ch in line:
                if 32 <= ord(ch) <= 126:
                    out_chars.append(ch)
                elif unsupported_policy == "strict":
                    raise ValueError(
                        f"Unsupported character encountered: {repr(ch)} (U+{ord(ch):04X})"
                    )
                elif unsupported_policy == "replace":
                    out_chars.append("?")
                elif unsupported_policy == "ignore":
                    continue

            cleaned_lines.append("".join(out_chars))

        final_text = "\n".join(cleaned_lines).strip()
        if not final_text:
            raise ValueError("Text became empty after removing unsupported characters.")
        return final_text

    def get_glyph_data(self, ch: str) -> GlyphData:
        if len(ch) != 1:
            raise ValueError("get_glyph_data expects exactly one character.")

        if ch in self._glyph_cache:
            return self._glyph_cache[ch]

        if ch == " ":
            result = (self.cfg.word_spacing_mm, [])
            self._glyph_cache[ch] = result
            return result

        raw_lines = list(self.hf.lines_for_text(ch))
        if not raw_lines:
            result = (self.cfg.font_height_mm * 0.5, [])
            self._glyph_cache[ch] = result
            return result

        strokes_raw: List[List[Tuple[float, float]]] = []
        for p1, p2 in raw_lines:
            pt1 = (float(p1[0]), float(p1[1]))
            pt2 = (float(p2[0]), float(p2[1]))
            if strokes_raw and strokes_raw[-1][-1] == pt1:
                strokes_raw[-1].append(pt2)
            else:
                strokes_raw.append([pt1, pt2])

        all_x = [pt[0] for stroke in strokes_raw for pt in stroke]
        min_x, max_x = min(all_x), max(all_x)

        scale = self.cfg.scale
        base_h = self.cfg.hershey_base_height

        strokes_mm: List[List[Tuple[float, float]]] = []
        for stroke in strokes_raw:
            mapped_stroke = [
                (
                    (x - min_x) * scale,
                    (base_h + y) * scale,
                )
                for (x, y) in stroke
            ]
            strokes_mm.append(mapped_stroke)

        advance_width_mm = max(
            (max_x - min_x) * scale,
            self.cfg.font_height_mm * 0.25,
        )
        result = (advance_width_mm, strokes_mm)
        self._glyph_cache[ch] = result
        return result

    def measure_word_mm(self, word: str) -> float:
        if not word:
            return 0.0
        total = 0.0
        for idx, ch in enumerate(word):
            w, _ = self.get_glyph_data(ch)
            total += w
            if idx < len(word) - 1:
                total += self.cfg.char_spacing_mm
        return total

    def _split_long_word(self, word: str) -> List[str]:
        max_width = self.cfg.max_line_width_mm
        chunks: List[str] = []
        current_chars: List[str] = []
        current_width = 0.0

        for ch in word:
            ch_w, _ = self.get_glyph_data(ch)
            if ch_w > max_width:
                raise ValueError(
                    f"Character {repr(ch)} has width {ch_w:.2f} mm, "
                    f"exceeding max line width {max_width:.2f} mm."
                )

            added_w = ch_w if not current_chars else (self.cfg.char_spacing_mm + ch_w)
            if current_chars and (current_width + added_w > max_width):
                chunks.append("".join(current_chars))
                current_chars = [ch]
                current_width = ch_w
            else:
                current_chars.append(ch)
                current_width += added_w

        if current_chars:
            chunks.append("".join(current_chars))
        return chunks

    def wrap_text(self, prepared_text: str) -> List[str]:
        max_width = self.cfg.max_line_width_mm
        if max_width <= 0:
            raise ValueError("max_line_width_mm must be greater than zero.")

        if not prepared_text:
            return []

        wrapped_lines: List[str] = []
        paragraphs = prepared_text.split("\n")

        for para in paragraphs:
            words = para.split()
            current_line_words: List[str] = []
            current_line_width = 0.0

            for word in words:
                word_w = self.measure_word_mm(word)

                if word_w > max_width:
                    if current_line_words:
                        wrapped_lines.append(" ".join(current_line_words))
                        current_line_words = []
                        current_line_width = 0.0
                    long_chunks = self._split_long_word(word)
                    wrapped_lines.extend(long_chunks[:-1])
                    last_chunk = long_chunks[-1]
                    current_line_words = [last_chunk]
                    current_line_width = self.measure_word_mm(last_chunk)
                    continue

                if not current_line_words:
                    current_line_words = [word]
                    current_line_width = word_w
                else:
                    candidate_width = (
                        current_line_width + self.cfg.word_spacing_mm + word_w
                    )
                    if candidate_width > max_width:
                        wrapped_lines.append(" ".join(current_line_words))
                        current_line_words = [word]
                        current_line_width = word_w
                    else:
                        current_line_words.append(word)
                        current_line_width = candidate_width

            if current_line_words:
                wrapped_lines.append(" ".join(current_line_words))

        return wrapped_lines

    def paginate(self, lines: List[str]) -> List[List[str]]:
        per_page = self.cfg.max_lines_per_page
        if per_page <= 0:
            raise ValueError(
                "max_lines_per_page must be >= 1; "
                "check paper_height, margin, and line_spacing."
            )
        if not lines:
            return []
        return [lines[i : i + per_page] for i in range(0, len(lines), per_page)]