#!/usr/bin/env bash
set -Eeuo pipefail

# AIDA + Gemini final launcher
# - Ensures AIDA is up
# - Writes Gemini MCP config for AIDA
# - Saves full prep logs to logs/<timestamp>/log.txt
# - Retries startup automatically
# - Opens the AIDA web UI automatically
# - Launches Gemini in true interactive TTY mode
# - Saves Gemini terminal session to logs/<timestamp>/gemini-session.txt
#
# Usage:
#   chmod +x 1.sh
#   ./1.sh
#   ./1.sh --retry 3
#   ./1.sh --no-browser
#   ./1.sh --interactive-start
#
# After Gemini opens:
#   /mcp list
#   Load assessment "bond"

AIDA_DIR="/home/rap0at/AIDA"
BACKEND_DIR="$AIDA_DIR/backend"
START_SCRIPT="$AIDA_DIR/start.sh"

FRONTEND_URL="http://localhost:5173"
BACKEND_HEALTH_URL="http://localhost:8000/health"

GEMINI_CFG_DIR="$AIDA_DIR/.gemini"
GEMINI_CFG_FILE="$GEMINI_CFG_DIR/settings.json"

MAX_RETRIES=2
OPEN_BROWSER=1
NONINTERACTIVE_CONTINUE=1

TIMESTAMP="$(date '+%Y%m%d_%H%M%S')"
LOG_BASE_DIR="$AIDA_DIR/logs/$TIMESTAMP"
LOG_FILE="$LOG_BASE_DIR/log.txt"
GEMINI_SESSION_LOG="$LOG_BASE_DIR/gemini-session.txt"
LATEST_LINK="$AIDA_DIR/logs/latest"

mkdir -p "$LOG_BASE_DIR"
ln -sfn "$LOG_BASE_DIR" "$LATEST_LINK"

exec > >(tee -a "$LOG_FILE") 2>&1

log() {
  printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$*"
}

warn() {
  printf '[%s] [WARN] %s\n' "$(date '+%H:%M:%S')" "$*" >&2
}

fail() {
  printf '[%s] [ERROR] %s\n' "$(date '+%H:%M:%S')" "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage:
  ./1.sh [options]

Options:
  --retry <count>         Number of startup retries (default: 2)
  --no-browser            Do not open the AIDA web UI automatically
  --interactive-start     Do not auto-answer the start.sh port prompt
  --help                  Show this help
EOF
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || fail "Required command not found: $1"
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --retry)
        [[ $# -ge 2 ]] || fail "--retry requires a value"
        MAX_RETRIES="$2"
        shift 2
        ;;
      --no-browser)
        OPEN_BROWSER=0
        shift
        ;;
      --interactive-start)
        NONINTERACTIVE_CONTINUE=0
        shift
        ;;
      --help|-h)
        usage
        exit 0
        ;;
      *)
        fail "Unknown option: $1"
        ;;
    esac
  done
}

print_banner() {
  cat <<EOF

============================================================
AIDA + GEMINI FINAL LAUNCHER
============================================================
Project             : $AIDA_DIR
Backend             : $BACKEND_DIR
Frontend URL        : $FRONTEND_URL
Backend Health      : $BACKEND_HEALTH_URL
Retries             : $MAX_RETRIES
Browser Open        : $OPEN_BROWSER
Prep Log Directory  : $LOG_BASE_DIR
Prep Log File       : $LOG_FILE
Gemini Session Log  : $GEMINI_SESSION_LOG
Latest Link         : $LATEST_LINK
============================================================

EOF
}

check_prereqs() {
  log "Checking prerequisites"
  require_cmd docker
  require_cmd curl
  require_cmd python3
  require_cmd ss
  require_cmd tee
  require_cmd gemini
  require_cmd script

  [[ -d "$AIDA_DIR" ]] || fail "AIDA directory not found: $AIDA_DIR"
  [[ -d "$BACKEND_DIR" ]] || fail "Backend directory not found: $BACKEND_DIR"
  [[ -x "$BACKEND_DIR/venv/bin/python" ]] || fail "Missing backend venv python: $BACKEND_DIR/venv/bin/python"
  [[ -f "$BACKEND_DIR/mcp/aida_mcp_server.py" ]] || fail "Missing AIDA MCP server file: $BACKEND_DIR/mcp/aida_mcp_server.py"
  [[ -x "$START_SCRIPT" ]] || fail "Missing or non-executable start.sh: $START_SCRIPT"

  docker info >/dev/null 2>&1 || fail "Docker daemon is not available"
  docker compose version >/dev/null 2>&1 || fail "docker compose is not available"
}

show_ports() {
  log "Checking ports 5432 / 8000 / 5173"
  ss -lntp 2>/dev/null | egrep ':(5432|8000|5173)\b' || true
}

write_gemini_config() {
  log "Writing Gemini MCP config for AIDA"
  mkdir -p "$GEMINI_CFG_DIR"

  cat > "$GEMINI_CFG_FILE" <<EOF
{
  "mcpServers": {
    "aida": {
      "command": "$BACKEND_DIR/venv/bin/python",
      "args": [
        "$BACKEND_DIR/mcp/aida_mcp_server.py"
      ],
      "cwd": "$BACKEND_DIR",
      "env": {
        "PYTHONPATH": "$BACKEND_DIR",
        "DATABASE_URL": "postgresql://aida:aida@localhost:5432/aida_assessments"
      }
    }
  }
}
EOF

  log "Gemini config written: $GEMINI_CFG_FILE"
}

wait_http_ok() {
  local url="$1"
  local name="$2"
  local tries="${3:-40}"
  local delay="${4:-2}"

  for ((i=1; i<=tries; i++)); do
    if curl -fsS "$url" >/dev/null 2>&1; then
      log "$name is ready: $url"
      return 0
    fi
    sleep "$delay"
  done

  return 1
}

open_browser() {
  local url="$1"

  if [[ "$OPEN_BROWSER" -ne 1 ]]; then
    log "Browser auto-open disabled"
    return 0
  fi

  if command -v xdg-open >/dev/null 2>&1; then
    log "Opening browser: $url"
    nohup xdg-open "$url" >/dev/null 2>&1 &
    return 0
  fi

  warn "xdg-open not found; browser was not opened automatically"
}

restart_stack() {
  log "Restarting stack"
  cd "$AIDA_DIR"
  docker compose down || true
  sleep 2
}

start_aida_once() {
  log "Starting AIDA"
  cd "$AIDA_DIR"

  if [[ "$NONINTERACTIVE_CONTINUE" -eq 1 ]]; then
    printf 'y\n' | ./start.sh
  else
    ./start.sh
  fi
}

collect_container_logs() {
  log "Collecting recent container logs"
  docker compose ps || true
  docker logs aida_backend --tail 100 2>/dev/null || true
  docker logs aida_frontend --tail 100 2>/dev/null || true
  docker logs aida_postgres --tail 100 2>/dev/null || true
  docker logs aida-pentest --tail 100 2>/dev/null || true
}

start_aida_with_retry() {
  local attempt=1

  while (( attempt <= MAX_RETRIES )); do
    log "Startup attempt $attempt / $MAX_RETRIES"

    if start_aida_once; then
      if wait_http_ok "$BACKEND_HEALTH_URL" "Backend" 40 2 && \
         wait_http_ok "$FRONTEND_URL" "Frontend" 40 2; then
        log "AIDA services are healthy"
        docker compose ps || true
        return 0
      fi
    fi

    warn "Startup attempt $attempt failed"
    collect_container_logs

    if (( attempt < MAX_RETRIES )); then
      restart_stack
      log "Retrying after failure..."
    fi

    ((attempt++))
  done

  return 1
}

print_ready_message() {
  cat <<EOF

============================================================
READY
============================================================
Frontend:
  $FRONTEND_URL

Gemini MCP config:
  $GEMINI_CFG_FILE

Prep logs:
  $LOG_FILE

Gemini session log:
  $GEMINI_SESSION_LOG

Next in browser:
  1) Create or select the assessment you want to use

Next in Gemini:
  /mcp list
  Load assessment "<name>"

============================================================

EOF
}

launch_gemini() {
  log "Launching Gemini in interactive TTY mode"
  cd "$AIDA_DIR"

  # Keep prep logs in log.txt, and record the interactive Gemini session separately.
  script -q -f -c "gemini" "$GEMINI_SESSION_LOG"
}

main() {
  parse_args "$@"
  check_prereqs
  print_banner
  show_ports
  write_gemini_config

  if ! start_aida_with_retry; then
    fail "AIDA failed to start after $MAX_RETRIES attempts. See log: $LOG_FILE"
  fi

  open_browser "$FRONTEND_URL"
  print_ready_message
  launch_gemini
}

main "$@"
