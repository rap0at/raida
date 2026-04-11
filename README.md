# RAIDA
## Dual-Engine Offensive Security Orchestration Platform

> **RAIDA** combines a **deterministic operator-driven engine** (`rapoat.py`) with an **AI-orchestrated assessment engine** (`AIDA` stack and CLI wrapper) under a single project direction.
>
> - **RAPOAT side**: fast, direct, UI-driven offensive checks and report generation
> - **AIDA side**: assessment-centric orchestration, Dockerized lab/runtime, MCP integration, and AI-assisted chaining
>
> This repository is intended for **authorized security testing, lab validation, purple-team exercises, and controlled red-team operations only**.

---

## Table of Contents

- [1. What RAIDA is](#1-what-raida-is)
- [2. Why the project is split into two engines](#2-why-the-project-is-split-into-two-engines)
- [3. Code-synced repository layout](#3-code-synced-repository-layout)
- [4. Engine A — RAPOAT mode](#4-engine-a--rapoat-mode)
- [5. Engine B — AIDA mode](#5-engine-b--aida-mode)
- [6. End-to-end operating model](#6-end-to-end-operating-model)
- [7. Install & start flow](#7-install--start-flow)
- [8. Practical workflows](#8-practical-workflows)
- [9. Realistic internal red-team scenarios](#9-realistic-internal-red-team-scenarios)
- [10. Safe proof-of-validation examples](#10-safe-proof-of-validation-examples)
- [11. Reporting model](#11-reporting-model)
- [12. Graphs / SVG architecture](#12-graphs--svg-architecture)
- [13. Troubleshooting](#13-troubleshooting)
- [14. Legal / ethical use](#14-legal--ethical-use)

---

## 1. What RAIDA is

RAIDA is not a single monolithic engine.

It is a **dual-path platform concept**:

1. **RAPOAT execution path**  
   A local Python application centered around `rapoat.py`, Flask UI rendering, queue/thread state, reporting, and selective AI-assisted functionality.

2. **AIDA orchestration path**  
   A Docker-backed, assessment-oriented environment using `start.sh`, the local `aida.py` CLI wrapper, MCP bootstrap scripts, backend virtual environments, and AI client integration.

That split is deliberate:

- **RAPOAT** favors **speed, reproducibility, UI control, and direct execution**
- **AIDA** favors **stateful assessments, structured workflow, attack-chain reasoning, and AI tool control**

---

## 2. Why the project is split into two engines

RAIDA is easier to maintain and more realistic in actual red-team operations when the two engines remain **parallel but compatible**, rather than being force-merged.

### RAPOAT is best for
- operator-led testing
- quick target validation
- deterministic flows
- web/UI-led interaction
- rapid local reporting

### AIDA is best for
- full assessment lifecycle
- AI-assisted planning and chaining
- Dockerized pentest runtime
- persistent workspace behavior
- MCP-connected model workflows

### Result
RAIDA can support both:
- **“I know what I want to run.”**
- **“Let the AI assist the assessment path.”**

---

## 3. Code-synced repository layout

The current repository root exposes the following top-level components:

```text
raida/
├── 1.sh
├── aida.py
├── docker-compose.yml
├── docker-compose.prod.yml
├── docker-compose.hub.yml
├── full_ai_mode.py
├── rapoat.py
├── requirements.txt
├── restart.sh
├── setup_gemini_aida.sh
├── setup_ollama_aida.sh
├── start.sh
├── start_mcp.sh
├── stop.sh
└── unzipme.zip
```

### Why `unzipme.zip` matters
This repository currently includes a bundled archive named `unzipme.zip`.  
If you cloned the repo and **do not see the expected extracted supporting files/folders**, extract the archive first before attempting the full workflow.

---

## 4. Engine A — RAPOAT mode

## Purpose

`rapoat.py` is the **direct execution path**.  
It is built around:

- **Flask** application setup
- HTML UI rendering through an embedded template
- threaded attack state management
- finding aggregation
- local report generation
- optional AI-assisted behavior through `full_ai_mode`

## Confirmed implementation characteristics

The code shows:

- Flask app initialization
- global attack state (`attack_thread`, `log_queue`, `attack_progress`, `attack_status`)
- embedded UI template titled:

```text
RAP0AT - Reactive Attack & Penetration Orchestration Automator
```

- local report object generation
- PoC text generation for discovered findings
- import linkage to `full_ai_mode`
- optional Gemini / Claude key handling

## Confirmed RAPOAT reporting features

The built-in `Report` class in `rapoat.py` tracks:

- target
- timestamp
- findings
- check summary
- future vectors
- request details
- response details
- severity summary
- vulnerability detail sections

It also generates text-based proof material for findings such as:

- SQL Injection
- Command Injection / RCE
- XSS
- CRLF Injection
- Open Redirect
- File Inclusion / XXE / SSRF
- IDOR
- Weak Credentials / Brute Force

## RAPOAT execution model

```mermaid
flowchart TD
    A[Target Input] --> B[Flask UI / Launch]
    B --> C[Attack Thread Starts]
    C --> D[Checks and Findings Collection]
    D --> E[Report Object Update]
    E --> F[Text Report Generation]
    D --> G[Optional AI-Assisted Branch]
```

## RAPOAT mindset

RAPOAT is strongest when used as a:

- **reactive tester**
- **operator console**
- **faster validation layer**
- **evidence collection layer**

It is the part of RAIDA that should feel immediate.

---

## 5. Engine B — AIDA mode

## Purpose

The AIDA side of RAIDA is the **AI-driven orchestration path**.

It is represented in this repository by:

- `start.sh`
- `aida.py`
- `start_mcp.sh`
- `setup_gemini_aida.sh`
- Docker Compose files

## Confirmed AIDA startup model

`start.sh` is a unified launcher with modes for:

- **Production** on `localhost:31337`
- **LAN-accessible production**
- **Development** on `localhost:5173`

It also:

- checks Docker availability
- checks Docker daemon
- prefers Docker Compose plugin but falls back to standalone
- checks for port conflicts on:
  - 5432
  - 8000
  - frontend port
- creates `.venv` if missing
- creates `backend/venv` if missing
- installs `requirements.txt`
- installs backend requirements if present
- waits for:
  - PostgreSQL
  - backend
  - frontend
- exposes success URLs:
  - frontend
  - backend
  - API docs

## Confirmed AIDA CLI wrapper behavior

`aida.py` is a professional CLI launcher that:

- auto-ensures dependencies
- can create and reuse `.venv`
- supports:
  - Claude Code
  - Kimi CLI
  - Qwen Code
  - auto-detection
- accepts `--assessment`
- can disable MCP
- can set model / permission mode / quiet mode
- uses backend API defaults around `http://localhost:8000/api`
- references a PostgreSQL assessment database URL
- builds assessment-aware context and MCP config

## Confirmed MCP bootstrap path

`start_mcp.sh`:

- creates a venv if missing
- upgrades pip / setuptools / wheel
- installs dependencies from `requirements.txt`
- tests MCP import
- launches `mcp/aida_mcp_server.py`

## Confirmed Gemini helper path

`setup_gemini_aida.sh`:

- checks for Gemini CLI
- installs it if missing via npm when possible
- locates backend Python
- writes Gemini MCP settings
- points MCP server execution to the AIDA backend MCP server
- prepares a launcher script

## AIDA execution model

```mermaid
flowchart TD
    A[./start.sh] --> B[Docker + Compose Checks]
    B --> C[.venv / backend venv]
    C --> D[Postgres + Backend + Frontend]
    D --> E[AIDA Dashboard]
    D --> F[aida.py CLI]
    F --> G[MCP Server]
    G --> H[AI Client]
    H --> I[Assessment Workflow]
```

## AIDA mindset

AIDA is strongest when used as a:

- **structured assessment engine**
- **AI reasoning layer**
- **attack-chain assistant**
- **persistent workflow manager**
- **dashboard-backed orchestration path**

---

## 6. End-to-end operating model

RAIDA should be understood as a **dual-engine operational platform**, not a single exploit runner.

```svg
<svg width="980" height="340" viewBox="0 0 980 340" xmlns="http://www.w3.org/2000/svg">
  <style>
    .box { fill:#0f172a; stroke:#60a5fa; stroke-width:2; rx:12; }
    .box2 { fill:#111827; stroke:#34d399; stroke-width:2; rx:12; }
    .box3 { fill:#1f2937; stroke:#f59e0b; stroke-width:2; rx:12; }
    .txt { fill:#e5e7eb; font-family:Arial, Helvetica, sans-serif; font-size:16px; }
    .sub { fill:#cbd5e1; font-family:Arial, Helvetica, sans-serif; font-size:13px; }
    .arrow { stroke:#94a3b8; stroke-width:2; marker-end:url(#m); }
  </style>
  <defs>
    <marker id="m" markerWidth="10" markerHeight="10" refX="9" refY="3" orient="auto">
      <polygon points="0 0, 10 3, 0 6" fill="#94a3b8"/>
    </marker>
  </defs>

  <rect class="box" x="40" y="120" width="220" height="90"/>
  <text class="txt" x="90" y="155">RAIDA Operator Entry</text>
  <text class="sub" x="82" y="180">Target / objective / constraints</text>

  <rect class="box2" x="380" y="50" width="240" height="90"/>
  <text class="txt" x="450" y="85">RAPOAT Path</text>
  <text class="sub" x="418" y="110">Fast UI-driven execution + reporting</text>

  <rect class="box3" x="380" y="200" width="240" height="90"/>
  <text class="txt" x="468" y="235">AIDA Path</text>
  <text class="sub" x="402" y="260">Assessment + Docker + MCP + AI chaining</text>

  <rect class="box" x="730" y="120" width="200" height="90"/>
  <text class="txt" x="778" y="155">Shared Outcome</text>
  <text class="sub" x="760" y="180">Evidence / findings / reports</text>

  <line class="arrow" x1="260" y1="145" x2="380" y2="95"/>
  <line class="arrow" x1="260" y1="185" x2="380" y2="245"/>
  <line class="arrow" x1="620" y1="95" x2="730" y2="145"/>
  <line class="arrow" x1="620" y1="245" x2="730" y2="185"/>
</svg>

### Recommended division of labor

### Use RAPOAT when
- you want immediate local execution
- you already know what to test
- you want tight UI-driven flow
- you want fast text reporting

### Use AIDA when
- you want a full assessment workspace
- you want AI tool orchestration
- you want Dockerized reproducibility
- you want a dashboard + MCP path

### Use both when
- RAPOAT validates quickly
- AIDA expands laterally and documents strategically

---

## 7. Install & start flow

This section is written to match the current repository direction.

## 7.1 Recommended quick view

```text
1) Clone repository
2) Extract unzipme.zip
3) Create Python virtual environment
4) Install Python requirements
5) Install Playwright browsers
6) Ensure external tools are installed
7) Start RAPOAT directly OR start AIDA stack with Docker
8) Optionally bootstrap MCP / Gemini integration
```

---

## 7.2 Step 1 — Clone the repository

```bash
git clone https://github.com/rap0at/raida.git
cd raida
```

---

## 7.3 Step 2 — Extract `unzipme.zip`

If the archive is present and contains files required by your local setup, extract it before anything else.

### Linux / macOS

```bash
unzip unzipme.zip
```

### If `unzip` is not installed

```bash
sudo apt update
sudo apt install unzip -y
```

### Verify extraction

```bash
ls -la
```

You should confirm that the files/folders expected by your local RAIDA build are now present.

---

## 7.4 Step 3 — Create the Python virtual environment

RAPOAT and the local helper scripts expect a Python environment.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
```

---

## 7.5 Step 4 — Install Python dependencies

```bash
pip install -r requirements.txt
```

> The project’s current startup logic also auto-creates `.venv` and installs requirements if missing when `start.sh` runs, but manual setup is still the clearest first-time path.

---

## 7.6 Step 5 — Install Playwright browsers

The repository requirements comments explicitly indicate that Playwright browser binaries must also be installed.

```bash
playwright install
```

If Playwright is not recognized yet, try:

```bash
python -m playwright install
```

---

## 7.7 Step 6 — Install external tool dependencies

The current repository requirements comments indicate the following command-line tools should be present in `PATH` for fuller functionality:

```text
nmap
nikto
nuclei
```

Depending on your AIDA-side usage, additional tools may also be needed in the containerized stack.

### Debian / Ubuntu / Kali example

```bash
sudo apt update
sudo apt install -y nmap nikto
```

Install Nuclei separately if not already available in your environment.

---

## 7.8 Step 7A — Start RAPOAT directly

For the direct local execution path:

```bash
source .venv/bin/activate
python3 rapoat.py
```

Then open the local UI endpoint if your build exposes one, or follow the console output shown by Flask.

### RAPOAT start checklist

- `.venv` active
- dependencies installed
- Playwright installed
- local browser dependencies available
- target supplied through UI
- optional AI keys configured if you use AI-assisted behavior

---

## 7.9 Step 7B — Start AIDA stack through Docker

The AIDA-side startup script is designed to manage the stack for you.

### Production mode

```bash
./start.sh
```

Expected primary URL:

```text
http://localhost:31337
```

### LAN-accessible mode

```bash
./start.sh --lan
```

### Development mode

```bash
./start.sh --dev
```

Expected frontend URL in dev mode:

```text
http://localhost:5173
```

### Fast mode

```bash
./start.sh --fast
```

This skips some checks for quicker startup.

---

## 7.10 Step 8 — Use the AIDA CLI wrapper

After the AIDA stack is up, use the local CLI wrapper.

### Auto-detect supported AI CLI

```bash
python3 aida.py --assessment test
```

### Force a specific CLI

```bash
python3 aida.py --assessment test --cli claude
```

### Examples

```bash
python3 aida.py --assessment internal-web --cli auto
python3 aida.py --assessment corp-lab --no-mcp
python3 aida.py --assessment test --quiet
```

---

## 7.11 Step 9 — Optional MCP startup

If you need to start the MCP server path separately:

```bash
./start_mcp.sh
```

This script handles:

- venv creation
- dependency installation
- MCP import test
- launch of `mcp/aida_mcp_server.py`

---

## 7.12 Step 10 — Optional Gemini integration

If your RAIDA branch uses Gemini for AIDA-side orchestration:

```bash
./setup_gemini_aida.sh
```

This script prepares Gemini CLI integration and writes MCP settings for the AIDA backend server.

---

## 7.13 First-run verification checklist

### RAPOAT side
- `python3 rapoat.py` starts without import failures
- UI renders
- report file generation works
- required external binaries are callable

### AIDA side
- `./start.sh` completes
- frontend responds
- backend health endpoint responds
- PostgreSQL is ready
- `python3 aida.py --assessment test` launches properly
- AI CLI is actually installed and in `PATH`

---

## 8. Practical workflows

## Workflow A — Fast web validation

```text
Target received
→ RAPOAT UI launch
→ quick direct checks
→ evidence gathered
→ local report written
→ operator decides next step
```

Best for:
- triage
- rapid validation
- scoped web checks
- proof collection

## Workflow B — AI-assisted assessment

```text
Assessment created
→ AIDA stack started
→ CLI + MCP + AI client linked
→ recon + scans + chaining
→ findings tracked
→ assessment narrative grows over time
```

Best for:
- long-running engagements
- structured test plans
- repeatable AI-assisted assessments
- collaborative work

## Workflow C — Combined RAIDA model

```text
RAPOAT first pass
→ immediate web/service validation
→ evidence and hypotheses
→ AIDA assessment expansion
→ deeper chain exploration
→ consolidated operator narrative
```

Best for:
- realistic red-team progression
- recon-to-decision handoff
- balancing speed and structure

---

## 9. Realistic internal red-team scenarios

These are **authorized-operation scenarios** written for professional documentation.  
They are intended to describe how RAIDA can be positioned during a legitimate engagement, not to provide unauthorized attack instructions.

## Scenario 1 — Internet-facing foothold to internal expansion

**Narrative**

A public web asset exposes a weakness that provides initial access or privileged application visibility.  
RAPOAT is used first for rapid validation and evidence capture.  
AIDA then manages the broader assessment path, correlating services, credentials, and follow-on actions inside the engagement scope.

**Suggested RAIDA split**
- RAPOAT: web/UI validation, immediate evidence, quick report
- AIDA: longer attack-chain reasoning, service expansion, assessment narrative

**Deliverables**
- initial access evidence
- impacted assets map
- privilege escalation opportunities
- corrective priority list

---

## Scenario 2 — Flat internal network with exposed services

**Narrative**

A segmented-but-poorly-governed internal environment exposes services that reveal weak configuration, anonymous access, or administrative overexposure.

The AIDA-side scan logic is especially relevant here because it is built to ingest scan outputs and reason about service exposure.  
RAPOAT can be used for targeted validation on specific hosts discovered during the assessment.

**What to document**
- exposed services
- risky defaults
- authentication gaps
- unnecessary trust relationships
- blast radius

---

## Scenario 3 — Legacy web portal with weak identity controls

**Narrative**

An internal business portal is reachable via VPN or jump host and appears to use aging frameworks or poorly reviewed access-control logic.

RAPOAT is appropriate for:
- fast UI-based parameter checks
- access-control validation
- response evidence collection
- report generation

AIDA is appropriate for:
- carrying forward hypotheses
- correlating scan results
- turning point findings into broader assessment steps

**Deliverables**
- access-control narrative
- affected user classes
- privilege boundary weaknesses
- remediation sequence

---

## Scenario 4 — Security review of AI-assisted pentest workflow

**Narrative**

The client wants to evaluate whether an AI-supported assessment workflow can be integrated into internal red-team operations without losing operator control.

This is exactly where RAIDA’s two-engine split is valuable:

- RAPOAT provides deterministic operator control
- AIDA provides AI-supported orchestration
- the engagement measures where automation helps and where human review must remain mandatory

**Deliverables**
- governance recommendations
- automation boundary map
- operator approval checkpoints
- logging and audit guidance

---

## Scenario 5 — Purple-team replay and evidence hardening

**Narrative**

A known historical incident or previously reported exposure is replayed in a controlled lab to measure detection, analyst handling, and reporting quality.

RAPOAT can be used to reproduce the validation side quickly.  
AIDA can be used to document the assessment flow and build a cleaner investigation narrative.

**Deliverables**
- replay chronology
- telemetry expectations
- detection gaps
- report quality improvements

---

## Scenario 6 — Internal service hardening assessment

**Narrative**

The goal is not compromise for its own sake, but **mapping how far a limited foothold could realistically progress** if service exposure, defaults, and trust sprawl are left unresolved.

This is the most realistic day-to-day use case:
- initial validation with RAPOAT
- structured expansion with AIDA
- final report centered on containment and hardening

---

## 10. Safe proof-of-validation examples

This section intentionally avoids exploit payloads and harmful step-by-step tradecraft.  
Use it as documentation language for authorized testing reports and README examples.

## 10.1 Web finding validation record

```text
Target: https://internal-app.example
Observation: input handling anomaly observed in authenticated workflow
Validation path: RAPOAT quick check and response capture
Evidence captured: request metadata, response delta, UI screenshot/log, report entry
Outcome: issue reproduced in authorized scope; manual review confirmed risk class
```

## 10.2 Exposed service validation record

```text
Target: 10.10.20.15
Observation: service exposure discovered during assessment
Validation path: AIDA-side scan correlation + operator review
Evidence captured: service banner, scope confirmation, result log, affected host record
Outcome: weak configuration confirmed; escalation potential assessed separately
```

## 10.3 Weak identity control validation record

```text
Target: internal portal / role boundary
Observation: resource access inconsistent with expected privilege model
Validation path: RAPOAT request/response collection + operator verification
Evidence captured: user role context, object reference, returned data class, screenshots
Outcome: access-control flaw confirmed inside approved test window
```

## 10.4 Assessment chain note

```text
Initial clue
→ validation
→ evidence preservation
→ follow-on hypothesis
→ chained assessment step
→ remediation-focused reporting
```

That sequence is the safest and most professional way to describe RAIDA usage.

---

## 11. Reporting model

RAIDA should produce reports that separate:

- **what was observed**
- **how it was validated**
- **what the impact is**
- **what the client should fix first**

## 11.1 RAPOAT-side reporting

The confirmed `Report` logic supports:

- executive summary
- checks performed
- vulnerability details
- request details
- response details
- severity aggregation
- future vectors

### Suggested report sections

```text
I. Executive Summary
II. Checks Performed
III. Vulnerability Details
IV. Evidence
V. Risk Narrative
VI. Remediation
VII. Future Testing Vectors
```

## 11.2 AIDA-side reporting

AIDA is best used to maintain:

- assessment chronology
- command / tool reasoning context
- finding cards or structured notes
- chain logic
- workspace-level continuity

### Suggested merged engagement appendix

```text
A. Assessment Metadata
B. Toolchain Used
C. Timeline of Significant Events
D. Key Findings
E. Chaining Opportunities Observed
F. Detection / Logging Notes
G. Prioritized Remediation Roadmap
```

## 11.3 Severity matrix

| Severity | Meaning | Typical action |
|---|---|---|
| Critical | Immediate compromise or broad unsafe impact | urgent containment |
| High | material exploitation or privilege abuse path | accelerated fix |
| Medium | meaningful weakness requiring context | scheduled remediation |
| Low | limited direct impact but valid weakness | hardening backlog |
| Info | environmental or contextual observation | document / monitor |

---

## 12. Graphs / SVG architecture

## 12.1 Operational graph

```mermaid
flowchart LR
    T[Target / Scope] --> R[RAPOAT Validation]
    T --> A[AIDA Assessment]
    R --> E[Evidence]
    A --> E
    E --> RP[Report]
    RP --> RM[Remediation Plan]
```

## 12.2 Red-team documentation graph

```mermaid
flowchart TD
    A[Recon Clue] --> B[Validation]
    B --> C[Evidence Preservation]
    C --> D[Risk Classification]
    D --> E[Chain Decision]
    E --> F[Client-Facing Report]
```

## 12.3 Engine comparison

| Area | RAPOAT | AIDA |
|---|---|---|
| Control style | direct / deterministic | AI-assisted / assessment-led |
| Runtime | local Python app | Docker + backend + frontend + CLI |
| Best use | fast validation | structured orchestration |
| Reporting style | immediate local report | workspace / assessment narrative |
| Operator role | primary driver | supervisor / reviewer |

---

## 13. Troubleshooting

## `unzipme.zip` was not extracted
Symptom:
- expected files/folders missing

Action:
```bash
unzip unzipme.zip
ls -la
```

---

## `ModuleNotFoundError` when running RAPOAT
Symptom:
- import failure on `python3 rapoat.py`

Action:
```bash
source .venv/bin/activate
pip install -r requirements.txt
python -m playwright install
```

---

## Playwright errors
Symptom:
- browser runtime not installed

Action:
```bash
python -m playwright install
```

---

## External tools not found
Symptom:
- checks silently skip or log tool absence

Action:
- ensure `nmap`, `nikto`, `nuclei` are installed and in `PATH`

---

## Docker stack does not start
Symptom:
- `./start.sh` fails

Check:
- Docker installed
- Docker daemon running
- no hard port conflict on 5432 / 8000 / frontend port

---

## AI CLI not found
Symptom:
- `python3 aida.py --assessment test` exits with missing CLI warning

Action:
- install supported AI CLI and verify it is in `PATH`

---

## MCP server problems
Symptom:
- MCP startup fails or AI client cannot attach

Action:
```bash
./start_mcp.sh
```

Then verify the backend venv and required MCP dependencies.

---

## 14. Legal / ethical use

RAIDA is for:

- approved pentests
- internal security validation
- controlled labs
- purple-team exercises
- authorized red-team operations

Do **not** use this project against systems, identities, data, or networks without explicit written authorization.

---

## Final positioning statement

RAIDA is best understood as:

- a **fast local offensive validation layer** through RAPOAT
- plus a **stateful AI-assisted assessment layer** through AIDA
- held together by a practical operator workflow

It is not just a scanner, and it is not just a dashboard.

It is a **two-engine security operations platform** designed to let the operator choose between:
- immediacy
- orchestration
- or a combined engagement model

---

## Minimal command summary

### RAPOAT path

```bash
git clone https://github.com/rap0at/raida.git
cd raida
unzip unzipme.zip
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python -m playwright install
python3 rapoat.py
```

### AIDA path

```bash
git clone https://github.com/rap0at/raida.git
cd raida
unzip unzipme.zip
chmod +x start.sh start_mcp.sh setup_gemini_aida.sh
./start.sh
python3 aida.py --assessment test
```

### Optional Gemini MCP path

```bash
./setup_gemini_aida.sh
./start.sh
python3 aida.py --assessment test --cli auto
```
