# Smart CNC Writing Machine

An end-to-end automated 2D CNC plotting system that transforms digital documents, scanned images, or direct text into physical handwriting on A4 paper. The pipeline integrates multi-engine OCR, grounded cloud LLM summarization, a human-in-the-loop review gate, single-stroke Hershey vector path planning, and real-time UART stepper/servo control on a **PIC16F877A** microcontroller.

---

## System Architecture

```text
Text / Image / PDF
       │
       ▼
┌────────────────────────────┐
│  Document Extractor (OCR)  │  ← PyMuPDF (native PDF) / PaddleOCR / EasyOCR / Tesseract
└─────────────┬──────────────┘
              │
              ▼
┌────────────────────────────┐
│   LLM Summarization (Opt.) │  ← Groq / OpenAI-compatible API (English summary)
└─────────────┬──────────────┘
              │
              ▼
┌────────────────────────────┐
│  Human Review & Approval   │  ← Web UI review gate & text editor
└─────────────┬──────────────┘
              │
              ▼
┌────────────────────────────┐
│      Motion Controller     │  ← Hershey vector layout, word wrap, pagination & step conversion
└─────────────┬──────────────┘
              │  UART (9600 baud: U, D, M dx dy, H, L)
              ▼
┌────────────────────────────┐
│  PIC16F877A Firmware & HW  │  ← Bresenham linear interpolation, Timer1 Servo PWM & Limit Switches
└────────────────────────────┘
```

---

## Repository Structure

```text
smart-cnc-writing-machine/
├── document-extractor/            # PDF text extraction, image preprocessing & multi-backend OCR
│   ├── document_extractor.py      # Core DocumentProcessor (PyMuPDF, PaddleOCR, EasyOCR, Tesseract)
│   ├── pdf_utils.py               # Native PDF text coverage detection
│   ├── evaluate_ocr.py            # Character/Word Error Rate (CER/WER) evaluation CLI
│   └── tests/                     # Unit & benchmark tests for OCR pipelines
├── llm/                           # Cloud LLM summarization module
│   ├── llm_module.py              # Grounded English summarization with excerpt chunking & fallback
│   ├── .env.example               # Environment variable template (GROQ_API_KEY, GROQ_MODEL)
│   └── requirements.txt           # LLM module dependencies
├── motion-controller/             # Vector layout, toolpath planning & serial transmission
│   ├── config.py                  # A4 paper dimensions, margins, Hershey font & stepper calibration
│   ├── text_processor.py          # ASCII sanitization, glyph metrics, word wrapping & pagination
│   ├── path_planner.py            # Stroke-to-waypoint generation, bounds validation & step chunking
│   ├── serial_transmission.py     # PySerial ASCII protocol sender with handshake verification
│   ├── motion_controller_main.py  # CLI & Web UI pipeline orchestrator
│   └── requirements.txt           # Motion controller dependencies
├── web-interface/                 # Flask web application & interactive plotter preview
│   ├── app.py                     # Background job runner, preview server & review gate endpoints
│   ├── templates/                 # HTML templates (index, processing, result, error)
│   ├── static/                    # Stylesheets and client-side toolpath visualizer
│   ├── tests/                     # End-to-end web workflow and processing tests
│   └── requirements.txt           # Web & OCR dependencies
├── firmware/                      # Embedded C firmware & Proteus simulation
│   ├── cnc-writing-machine.c      # mikroC PRO for PIC firmware for PIC16F877A @ 12 MHz
│   ├── cnc-writing-machine.hex    # Compiled production firmware binary
│   └── cnc-writing-machine.pdsprj # Proteus hardware simulation schematic
└── start_demo.py                  # One-command launcher for the Flask web interface
```

---

## Key Features & Engineering Highlights

- **Hybrid Document Extraction (`document-extractor/`)**: Extracts text directly from digitally searchable PDFs via `PyMuPDF` (`pdf_text`) and automatically falls back to perspective-corrected, contrast-enhanced OCR (`PaddleOCR` → `EasyOCR` → `Tesseract`) for scanned PDFs and images.
- **Grounded Cloud Summarization (`llm/`)**: Optional English summarization via OpenAI-compatible APIs (configured for Groq in `llm/.env`), automatically bypassed when OCR confidence drops below `90%` or when *Keep Text As-Is* mode is selected.
- **Human-in-the-Loop Safety Gate (`web-interface/`)**: Enforces explicit text review and approval before unlocking 1:1 toolpath simulation exports, `.TXT` downloads, or live UART transmission to hardware.
- **Drift-Free Vector Toolpath Planning (`motion-controller/`)**:
  - Maps ASCII characters using single-stroke Hershey fonts (`futural`) without standard G-Code overhead.
  - Wraps and paginates text to A4 bounds (`210 × 297 mm` with `10 mm` safety margins).
  - Tracks cumulative integer steps (`200 steps/mm` for T8 lead screws at `1/8` microstepping) to eliminate floating-point rounding drift and splits long moves into safe firmware chunks (`≤ 30,000` steps).
- **Deterministic PIC16F877A Firmware (`firmware/`)**:
  - **MCU & Clock**: `PIC16F877A` running at `12 MHz` (`mikroC PRO for PIC`).
  - **Motion & Pen Control**: Coordinated 2-axis Bresenham linear interpolation (`PORTB.F1–F4`), Timer1 interrupt-driven 50 Hz servo PWM on `PORTB.F0` (`1700 µs` pen-up, `1300 µs` pen-down), and active-high hardware limit switch protection on `PORTB.F6–F7`.
  - **Custom ASCII UART Protocol (`9600` baud)**:
    - `U` — Pen Up
    - `D` — Pen Down
    - `M dx dy` — Coordinated relative stepper move (integer steps)
    - `H` — Auto-home X and Y axes with limit switch backoff
    - `L` — Query real-time limit switch states (`X=0/1 Y=0/1`)
    - **Handshake**: Firmware replies `OK` after completing each command or `ERR` on invalid/out-of-bounds input.

---

## Quick Start

### 1. Install Dependencies
```bash
pip install -r web-interface/requirements.txt
pip install -r llm/requirements.txt
pip install -r motion-controller/requirements.txt
```

### 2. Configure LLM Credentials (Optional)
Copy `llm/.env.example` to `llm/.env` and provide your API key:
```env
GROQ_API_KEY=your_groq_api_key_here
GROQ_MODEL=qwen/qwen3.8-27b
```
*(If no API key is configured, the pipeline seamlessly falls back to extracted-text mode without interrupting toolpath generation.)*

### 3. Launch the Web Studio
```bash
python start_demo.py
```
Open **[http://127.0.0.1:5000](http://127.0.0.1:5000)** in your browser to upload a document or paste text, review the output, inspect the 1:1 A4 toolpath simulation, and stream commands to your COM port.

---

## CLI Usage & Verification

### Dry-Run Toolpath Generation (No Hardware Required)
```bash
python motion-controller/motion_controller_main.py --text "Hello CNC World" --dry-run --clamp
```

### Plot Directly to Connected Hardware / Virtual Serial Port
```bash
python motion-controller/motion_controller_main.py --file sample.txt --port COM3
```

### Standalone OCR Extraction
```bash
python document-extractor/document_extractor.py path/to/document.pdf --lang en -o output.json
```

### Run Automated Test Suites
```bash
python -m unittest discover -s web-interface/tests
python -m unittest discover -s document-extractor/tests
```