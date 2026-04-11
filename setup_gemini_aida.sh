#!/usr/bin/env bash
set -Eeuo pipefail

AIDA_DIR=$(realpath "$(dirname "$0")/../AIDA")
BACKEND_DIR="$AIDA_DIR/backend"
GEMINI_CFG_DIR="$HOME/.gemini"
GEMINI_CFG_FILE="$GEMINI_CFG_DIR/settings.json"

echo "======================================================="
echo " AIDA + Gemini(Cloud AI) 연동 설정 시작"
echo " (AIDA 경로: $AIDA_DIR)"
echo "======================================================="

if [ ! -f "$AIDA_DIR/start.sh" ]; then
    echo "오류: AIDA 디렉토리를 찾을 수 없습니다: $AIDA_DIR"
    exit 1
fi

# 1. Gemini CLI 필수 명령어 확인 및 자동 설치
if ! command -v gemini &> /dev/null; then
    echo "[*] Gemini CLI가 설치되어 있지 않습니다. 자동 설치를 진행합니다..."
    if command -v npm &> /dev/null; then
        npm install -g @google/gemini-cli || sudo npm install -g @google/gemini-cli
    else
        echo "[!] 오류: npm이 설치되어 있지 않아 Gemini CLI를 설치할 수 없습니다."
        exit 1
    fi
else
    echo "[*] Gemini CLI가 이미 설치되어 있습니다."
fi

# 2. 백엔드 venv python 경로 확인
PYTHON_BIN="$BACKEND_DIR/venv/bin/python"
if [ ! -x "$PYTHON_BIN" ]; then
    echo "[*] 백엔드 venv가 감지되지 않아 시스템 Python3를 사용합니다."
    PYTHON_BIN="python3"
fi

# 3. Gemini MCP 구성 파일(settings.json)을 생성합니다.
echo "[*] Gemini MCP 구성 파일(settings.json)을 생성합니다..."
mkdir -p "$GEMINI_CFG_DIR"

cat > "$GEMINI_CFG_FILE" <<EOF
{
  "mcpServers": {
    "aida": {
      "command": "$PYTHON_BIN",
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

# 4. AIDA + Gemini 실행 스크립트 생성 (1.sh 스타일 적용)
LAUNCHER_SCRIPT="$AIDA_DIR/start_aida_gemini.sh"
echo "[*] AIDA 자동 실행 및 AI 터미널 연동 스크립트($LAUNCHER_SCRIPT)를 생성합니다..."

cat << 'EOF' > "$LAUNCHER_SCRIPT"
#!/usr/bin/env bash
set -Eeuo pipefail

AIDA_DIR=$(realpath "$(dirname "$0")")
BACKEND_DIR="$AIDA_DIR/backend"
START_SCRIPT="$AIDA_DIR/start.sh"

FRONTEND_URL="http://localhost:5173"
BACKEND_HEALTH_URL="http://localhost:8000/health"

MAX_RETRIES=2
TIMESTAMP="$(date '+%Y%m%d_%H%M%S')"
LOG_BASE_DIR="$AIDA_DIR/logs/$TIMESTAMP"
LOG_FILE="$LOG_BASE_DIR/log.txt"
GEMINI_SESSION_LOG="$LOG_BASE_DIR/gemini-session.txt"
LATEST_LINK="$AIDA_DIR/logs/latest"

mkdir -p "$LOG_BASE_DIR"
ln -sfn "$LOG_BASE_DIR" "$LATEST_LINK"

exec > >(tee -a "$LOG_FILE") 2>&1

log() { printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
warn() { printf '[%s] [WARN] %s\n' "$(date '+%H:%M:%S')" "$*" >&2; }
fail() { printf '[%s] [ERROR] %s\n' "$(date '+%H:%M:%S')" "$*" >&2; exit 1; }

wait_http_ok() {
  local url="$1"
  local name="$2"
  for ((i=1; i<=40; i++)); do
    if curl -fsS "$url" >/dev/null 2>&1; then
      log "$name is ready: $url"
      return 0
    fi
    sleep 2
  done
  return 1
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
  printf 'y\n' | ./start.sh
}

start_aida_with_retry() {
  local attempt=1
  while (( attempt <= MAX_RETRIES )); do
    log "Startup attempt $attempt / $MAX_RETRIES"
    if start_aida_once; then
      if wait_http_ok "$BACKEND_HEALTH_URL" "Backend" && \
         wait_http_ok "$FRONTEND_URL" "Frontend"; then
        log "AIDA services are healthy"
        return 0
      fi
    fi
    warn "Startup attempt $attempt failed"
    if (( attempt < MAX_RETRIES )); then
      restart_stack
      log "Retrying after failure..."
    fi
    ((attempt++))
  done
  return 1
}

echo "============================================================