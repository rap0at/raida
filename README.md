# RAIDA
## Dual-Engine Offensive Security Orchestration Platform

> **RAIDA** combines a **deterministic operator-driven engine** (`rapoat.py`) with an **AI-orchestrated assessment engine** (the local AIDA stack, CLI wrapper, Docker services, and MCP path) under a single project direction.
>
> - **RAPOAT path**: fast, direct, UI-driven offensive validation and report generation
> - **AIDA path**: assessment-centric orchestration, Dockerized runtime, MCP integration, and AI-assisted chaining
>
> This project is intended for **authorized security testing, lab validation, purple-team exercises, and controlled red-team operations only**.

---

## Table of Contents

- [What RAIDA Is](#what-raida-is)
- [Why the Project Uses Two Engines](#why-the-project-uses-two-engines)
- [Code-Synced Repository Layout](#code-synced-repository-layout)
- [RAPOAT Mode](#rapoat-mode)
- [AIDA Mode](#aida-mode)
- [End-to-End Operating Model](#end-to-end-operating-model)
- [Install and Start Flow](#install-and-start-flow)
- [Practical Workflows](#practical-workflows)
- [Realistic Internal Red-Team Scenarios](#realistic-internal-red-team-scenarios)
- [Safe Proof-of-Validation Examples](#safe-proof-of-validation-examples)
- [Reporting Model](#reporting-model)
- [Architecture and Flow Diagrams](#architecture-and-flow-diagrams)
- [Troubleshooting](#troubleshooting)
- [Legal and Ethical Use](#legal-and-ethical-use)

---

## What RAIDA Is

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

## Why the Project Uses Two Engines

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

## Code-Synced Repository Layout

The current repository root is described here using the files that are relevant to the present RAIDA direction:

```text
raida/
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
If you cloned the repo and **do not see the expected extracted supporting files or folders**, extract the archive first before attempting the full workflow.

---

## RAPOAT Mode

### Purpose

`rapoat.py` is the **direct execution path**.

It is built around:

- Flask application setup
- HTML UI rendering through an embedded template
- threaded attack state management
- finding aggregation
- local report generation
- optional AI-assisted behavior through `full_ai_mode`

### Confirmed implementation characteristics

The code shows:

- Flask app initialization
- global attack state such as `attack_thread`, `log_queue`, `attack_progress`, and `attack_status`
- embedded UI branding for RAPOAT
- local report object generation
- PoC text generation for discovered findings
- import linkage to `full_ai_mode`
- optional AI key handling

### Confirmed RAPOAT reporting features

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

### RAPOAT execution model

```mermaid
flowchart TD
    A[Target Input] --> B[Flask UI Launch]
    B --> C[Attack Thread Starts]
    C --> D[Checks and Findings Collection]
    D --> E[Report Object Update]
    E --> F[Text Report Generation]
    D --> G[Optional AI-Assisted Branch]
```

### RAPOAT mindset

RAPOAT is strongest when used as a:

- reactive tester
- operator console
- faster validation layer
- evidence collection layer

It is the part of RAIDA that should feel immediate.

---

## AIDA Mode

### Purpose

The AIDA side of RAIDA is the **AI-driven orchestration path**.

It is represented in this repository by:

- `start.sh`
- `aida.py`
- `start_mcp.sh`
- `setup_gemini_aida.sh`
- Docker Compose files

### Confirmed AIDA startup model

`start.sh` is a unified launcher with modes for:

- **Production** on `localhost:31337`
- **LAN-accessible production**
- **Development** on `localhost:5173`

It also:

- checks Docker availability
- checks Docker daemon
- prefers Docker Compose plugin but falls back to standalone
- checks for port conflicts on key ports
- creates `.venv` if missing
- creates `backend/venv` if missing
- installs `requirements.txt`
- installs backend requirements if present
- waits for:
  - PostgreSQL
  - backend
  - frontend
- exposes success URLs for frontend, backend, and API docs

### Confirmed AIDA CLI wrapper behavior

`aida.py` is a CLI launcher that:

- auto-ensures dependencies
- can create and reuse `.venv`
- supports multiple AI CLI choices
- accepts `--assessment`
- can disable MCP
- can set model / permission mode / quiet mode
- uses backend API defaults around `http://localhost:8000/api`
- builds assessment-aware context and MCP config

### Confirmed MCP bootstrap path

`start_mcp.sh`:

- creates a venv if missing
- upgrades pip / setuptools / wheel
- installs dependencies from `requirements.txt`
- tests MCP import
- launches the AIDA MCP server

### Confirmed Gemini helper path

`setup_gemini_aida.sh`:

- checks for Gemini CLI
- installs it if missing when possible
- locates backend Python
- writes Gemini MCP settings
- points MCP server execution to the AIDA backend MCP server
- prepares a launcher script

### AIDA execution model

```mermaid
flowchart TD
    A[Start Script] --> B[Docker and Compose Checks]
    B --> C[.venv and backend venv]
    C --> D[Postgres, Backend, Frontend]
    D --> E[AIDA Dashboard]
    D --> F[AIDA CLI Wrapper]
    F --> G[MCP Server]
    G --> H[AI Client]
    H --> I[Assessment Workflow]
```

### AIDA mindset

AIDA is strongest when used as a:

- structured assessment engine
- AI reasoning layer
- attack-chain assistant
- persistent workflow manager
- dashboard-backed orchestration path

---

## End-to-End Operating Model

RAIDA should be understood as a **dual-engine operational platform**, not a single exploit runner.

```mermaid
flowchart LR
    U[RAIDA Operator Entry] --> X{Choose Path}
    X --> R[RAPOAT Path]
    X --> A[AIDA Path]
    R --> E[Evidence and Findings]
    A --> E
    E --> O[Reports and Remediation Output]
```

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
- you want a dashboard plus MCP path

### Use both when

- RAPOAT validates quickly
- AIDA expands laterally and documents strategically

---

## Install and Start Flow

This section is written to match the current repository direction.

### Recommended quick view

```text
1) Clone repository
2) Extract unzipme.zip
3) Create Python virtual environment
4) Install Python requirements
5) Install Playwright browsers
6) Ensure external tools are installed
7) Start RAPOAT directly or start AIDA stack with Docker
8) Optionally bootstrap MCP or Gemini integration
```

### Step 1 — Clone the repository

```bash
git clone https://github.com/rap0at/raida.git
cd raida
```

### Step 2 — Extract `unzipme.zip`

If the archive is present and contains files required by your local setup, extract it before anything else.

#### Linux or macOS

```bash
unzip unzipme.zip
```

#### If `unzip` is not installed

```bash
sudo apt update
sudo apt install unzip -y
```

#### Verify extraction

```bash
ls -la
```

You should confirm that the files and folders expected by your local RAIDA build are now present.

### Step 3 — Create the Python virtual environment

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
```

### Step 4 — Install Python dependencies

```bash
pip install -r requirements.txt
```

> The current startup logic can also auto-create `.venv` and install dependencies if missing when `start.sh` runs, but manual setup is the clearest first-time path.

### Step 5 — Install Playwright browsers

The repository requirements indicate that Playwright browser binaries must also be installed.

```bash
playwright install
```

If Playwright is not recognized yet:

```bash
python -m playwright install
```

### Step 6 — Install external tool dependencies

The current requirements comments indicate that these command-line tools should be present in `PATH` for fuller functionality:

```text
nmap
nikto
nuclei
```

#### Debian / Ubuntu / Kali example

```bash
sudo apt update
sudo apt install -y nmap nikto
```

Install Nuclei separately if not already available in your environment.

### Step 7A — Start RAPOAT directly

For the direct local execution path:

```bash
source .venv/bin/activate
python3 rapoat.py
```

Then open the local UI endpoint if your build exposes one, or follow the Flask console output.

#### RAPOAT start checklist

- `.venv` is active
- dependencies are installed
- Playwright is installed
- local browser dependencies are available
- target is supplied through the UI
- optional AI keys are configured if you use AI-assisted behavior

### Step 7B — Start AIDA stack through Docker

The AIDA-side startup script is designed to manage the stack for you.

#### Production mode

```bash
./start.sh
```

Expected primary URL:

```text
http://localhost:31337
```

#### LAN-accessible mode

```bash
./start.sh --lan
```

#### Development mode

```bash
./start.sh --dev
```

Expected frontend URL in dev mode:

```text
http://localhost:5173
```

#### Fast mode

```bash
./start.sh --fast
```

This skips some checks for quicker startup.

### Step 8 — Use the AIDA CLI wrapper

After the AIDA stack is up, use the local CLI wrapper.

#### Auto-detect supported AI CLI

```bash
python3 aida.py --assessment test
```

#### Force a specific CLI

```bash
python3 aida.py --assessment test --cli claude
```

#### More examples

```bash
python3 aida.py --assessment internal-web --cli auto
python3 aida.py --assessment corp-lab --no-mcp
python3 aida.py --assessment test --quiet
```

### Step 9 — Optional MCP startup

If you need to start the MCP server separately:

```bash
./start_mcp.sh
```

This script handles:

- venv creation
- dependency installation
- MCP import test
- AIDA MCP server startup

### Step 10 — Optional Gemini integration

If your RAIDA branch uses Gemini for AIDA-side orchestration:

```bash
./setup_gemini_aida.sh
```

This prepares Gemini CLI integration and writes MCP settings for the AIDA backend server.

### First-run verification checklist

#### RAPOAT side

- `python3 rapoat.py` starts without import failures
- UI renders
- report file generation works
- required external binaries are callable

#### AIDA side

- `./start.sh` completes
- frontend responds
- backend health endpoint responds
- PostgreSQL is ready
- `python3 aida.py --assessment test` launches properly
- the chosen AI CLI is actually installed and in `PATH`

---

## Practical Workflows

### Workflow A — Fast web validation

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

### Workflow B — AI-assisted assessment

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

### Workflow C — Combined RAIDA model

```text
RAPOAT first pass
→ immediate web and service validation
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

## Realistic Internal Red-Team Scenarios

These are **authorized-operation scenarios** written for professional documentation.  
They are intended to describe how RAIDA can be positioned during a legitimate engagement, not to provide unauthorized attack instructions.

### Scenario 1 — Internet-facing foothold to internal expansion

**Narrative**

A public web asset exposes a weakness that provides initial access or privileged application visibility.  
RAPOAT is used first for rapid validation and evidence capture.  
AIDA then manages the broader assessment path, correlating services, credentials, and follow-on actions inside the engagement scope.

**Suggested RAIDA split**

- RAPOAT: web and UI validation, immediate evidence, quick report
- AIDA: longer attack-chain reasoning, service expansion, assessment narrative

**Deliverables**

- initial access evidence
- impacted assets map
- privilege escalation opportunities
- corrective priority list

### Scenario 2 — Flat internal network with exposed services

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

### Scenario 3 — Legacy web portal with weak identity controls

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

### Scenario 4 — Security review of AI-assisted pentest workflow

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

### Scenario 5 — Purple-team replay and evidence hardening

**Narrative**

A known historical incident or previously reported exposure is replayed in a controlled lab to measure detection, analyst handling, and reporting quality.

RAPOAT can be used to reproduce the validation side quickly.  
AIDA can be used to document the assessment flow and build a cleaner investigation narrative.

**Deliverables**

- replay chronology
- telemetry expectations
- detection gaps
- report quality improvements

### Scenario 6 — Internal service hardening assessment

**Narrative**

The goal is not compromise for its own sake, but mapping how far a limited foothold could realistically progress if service exposure, defaults, and trust sprawl are left unresolved.

This is the most realistic day-to-day use case:

- initial validation with RAPOAT
- structured expansion with AIDA
- final report centered on containment and hardening

---

## Safe Proof-of-Validation Examples

This section intentionally avoids exploit payloads and harmful step-by-step tradecraft.  
Use it as documentation language for authorized testing reports and README examples.

### Web finding validation record

```text
Target: https://internal-app.example
Observation: input handling anomaly observed in authenticated workflow
Validation path: RAPOAT quick check and response capture
Evidence captured: request metadata, response delta, UI screenshot/log, report entry
Outcome: issue reproduced in authorized scope; manual review confirmed risk class
```

### Exposed service validation record

```text
Target: 10.10.20.15
Observation: service exposure discovered during assessment
Validation path: AIDA-side scan correlation plus operator review
Evidence captured: service banner, scope confirmation, result log, affected host record
Outcome: weak configuration confirmed; escalation potential assessed separately
```

### Weak identity control validation record

```text
Target: internal portal / role boundary
Observation: resource access inconsistent with expected privilege model
Validation path: RAPOAT request and response collection plus operator verification
Evidence captured: user role context, object reference, returned data class, screenshots
Outcome: access-control flaw confirmed inside approved test window
```

### Assessment chain note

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

## Reporting Model

RAIDA should produce reports that separate:

- what was observed
- how it was validated
- what the impact is
- what the client should fix first

### RAPOAT-side reporting

The confirmed `Report` logic supports:

- executive summary
- checks performed
- vulnerability details
- request details
- response details
- severity aggregation
- future vectors

#### Suggested report sections

```text
I. Executive Summary
II. Checks Performed
III. Vulnerability Details
IV. Evidence
V. Risk Narrative
VI. Remediation
VII. Future Testing Vectors
```

### AIDA-side reporting

AIDA is best used to maintain:

- assessment chronology
- command and tool reasoning context
- finding cards or structured notes
- chain logic
- workspace-level continuity

#### Suggested merged engagement appendix

```text
A. Assessment Metadata
B. Toolchain Used
C. Timeline of Significant Events
D. Key Findings
E. Chaining Opportunities Observed
F. Detection and Logging Notes
G. Prioritized Remediation Roadmap
```

### Severity matrix

| Severity | Meaning | Typical action |
|---|---|---|
| Critical | Immediate compromise or broad unsafe impact | urgent containment |
| High | material exploitation or privilege abuse path | accelerated fix |
| Medium | meaningful weakness requiring context | scheduled remediation |
| Low | limited direct impact but valid weakness | hardening backlog |
| Info | environmental or contextual observation | document or monitor |

---

## Architecture and Flow Diagrams

### Operational graph

```mermaid
flowchart LR
    T[Target and Scope] --> R[RAPOAT Validation]
    T --> A[AIDA Assessment]
    R --> E[Evidence]
    A --> E
    E --> RP[Report]
    RP --> RM[Remediation Plan]
```

### Red-team documentation graph

```mermaid
flowchart TD
    A[Recon Clue] --> B[Validation]
    B --> C[Evidence Preservation]
    C --> D[Risk Classification]
    D --> E[Chain Decision]
    E --> F[Client-Facing Report]
```

### Engine comparison

| Area | RAPOAT | AIDA |
|---|---|---|
| Control style | direct / deterministic | AI-assisted / assessment-led |
| Runtime | local Python app | Docker + backend + frontend + CLI |
| Best use | fast validation | structured orchestration |
| Reporting style | immediate local report | workspace / assessment narrative |
| Operator role | primary driver | supervisor / reviewer |

---

## Troubleshooting

### `unzipme.zip` was not extracted

**Symptom**

Expected files or folders are missing.

**Action**

```bash
unzip unzipme.zip
ls -la
```

### `ModuleNotFoundError` when running RAPOAT

**Symptom**

Import failure on `python3 rapoat.py`.

**Action**

```bash
source .venv/bin/activate
pip install -r requirements.txt
python -m playwright install
```

### Playwright errors

**Symptom**

Browser runtime is not installed.

**Action**

```bash
python -m playwright install
```

### External tools not found

**Symptom**

Checks silently skip or log tool absence.

**Action**

Ensure `nmap`, `nikto`, and `nuclei` are installed and in `PATH`.

### Docker stack does not start

**Symptom**

`./start.sh` fails.

**Check**

- Docker is installed
- Docker daemon is running
- there is no hard port conflict on backend or frontend ports

### AI CLI not found

**Symptom**

`python3 aida.py --assessment test` exits with a missing CLI warning.

**Action**

Install a supported AI CLI and verify it is in `PATH`.

### MCP server problems

**Symptom**

MCP startup fails or the AI client cannot attach.

**Action**

```bash
./start_mcp.sh
```

Then verify the backend venv and MCP dependencies.

---

## Legal and Ethical Use

RAIDA is for:

- approved pentests
- internal security validation
- controlled labs
- purple-team exercises
- authorized red-team operations

Do **not** use this project against systems, identities, data, or networks without explicit written authorization.

---

## Final Positioning Statement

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

## Minimal Command Summary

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
