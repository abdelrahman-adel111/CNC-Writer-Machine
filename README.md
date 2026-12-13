# CNC Writing Machine Pipeline

## Project Goal
An end-to-end pipeline and web demo for a CNC writing machine that takes text or an image/PDF, optionally summarizes English text via a cloud LLM or keeps it as-is, allows human review and approval, and generates vector toolpaths and hardware protocol commands for CNC plotting.

---

## Architecture

The web application (`Web/app.py`) orchestrates the workflow by calling independent task modules rather than running a local VLM microservice:

* **Text Extraction Module (`Script1/script1.py`)**: Reads uploaded images or PDFs (extracting embedded PDF text directly or running OCR via `PaddleOCR`, `EasyOCR`, or `Tesseract`) and returns text with confidence metadata.
* **Summarization Module (`llm/llm_module.py`)**: Called only when `Summarize` mode is selected. Uses configured cloud LLM APIs (such as Groq/Gemini) via `.env` with retry and fallback logic for English-only summarization; skipped completely in `Keep Text As-Is` mode.
* **Toolpath & Protocol Module (`Script2/script2_main.py`)**: Converts approved text into Hershey vector paths and movement protocol commands (`U`, `D`, relative moves), supporting `--dry-run` and `--clamp` checks.
* **Web Orchestrator & UI (`Web/`)**: Provides the input/upload form (`index.html`), background job progress view (`processing.html`), review/approval, simulation/command preview, and export controls (`result.html`).
* **Startup Launcher (`start_demo.py`)**: Starts the Flask web app (`Web/app.py`) and checks `/health` and build ID (`script2-integrated-v1`) without any local VLM/Ollama server or port `8001`.

---

## Workflow

`Text / Image / PDF` -> `Script1 (Text/OCR)` -> `[Optional] llm_module.py (English Summary)` -> `Human Review & Approval` -> `Script2 (Hershey / PIC Protocol)` -> `Simulation, Preview & Export`

1. The user enters text or uploads an image/PDF and picks `Summarize` or `Keep Text As-Is`.
2. A background job runs text extraction (for files) and, if requested, English summarization.
3. The result view shows the text/summary for review and editing before locking the toolpath.
4. Once approved, the user can inspect simulation/protocol commands and export outputs.

---

## Key Design & Operational Notes

* **English-only summarization**: LLM usage is scoped to English summarization of provided text; `Keep Text As-Is` bypasses the LLM completely.
* **Human-in-the-loop gate**: Explicit review and approval are required before treating output as ready for toolpath/hardware use.
* **Configuration & secrets**: API keys and model settings live in `.env` (never committed to Git).
* **Current scope & limitations**: OCR quality depends on image clarity and environment setup; cloud summarization depends on API keys, quotas, and network access; physical CNC serial execution requires connected hardware and safety checks.

---

## Quick Run & Verification

* Start web demo: `python start_demo.py` (`http://127.0.0.1:5000`)
* Run web tests: `python -m unittest discover -s Web/tests -p "test_*.py"`
* Dry-run toolpath check: `python Script2/script2_main.py --text "Sample text" --dry-run --clamp`