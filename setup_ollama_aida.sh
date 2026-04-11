#!/usr/bin/env bash
set -e

# 스크립트 위치 기준으로 AIDA 디렉토리 경로 계산 (상위 디렉토리의 AIDA 폴더)
AIDA_DIR=$(realpath "$(dirname "$0")/../AIDA")
OLLAMA_API_URL="http://127.0.0.1:11434/v1"
DEFAULT_MODEL="qwen2.5-coder:7b"

echo "======================================================="
echo " AIDA + 로컬 Ollama(완전 무료/오프라인) 연동 설정 시작"
echo " (AIDA 경로: $AIDA_DIR)"
echo "======================================================="

if [ ! -f "$AIDA_DIR/start.sh" ]; then
    echo "오류: AIDA 디렉토리를 찾을 수 없습니다: $AIDA_DIR"
    exit 1
fi

# 1. Ollama 설치 확인
if ! command -v ollama &> /dev/null; then
    echo "[*] Ollama를 설치합니다..."
    curl -fsSL https://ollama.com/install.sh | sh
else
    echo "[*] Ollama가 이미 설치되어 있습니다."
fi

# 2. Ollama 서비스 시작
if ! systemctl is-active --quiet ollama; then
    echo "[*] Ollama 서비스를 시작합니다..."
    sudo systemctl enable ollama || true
    sudo systemctl start ollama || true
    sleep 3
fi

# 3. 모델 다운로드
if ! ollama list | grep -q "${DEFAULT_MODEL%:*} "; then
    echo "[*] 모델($DEFAULT_MODEL) 다운로드 중..."
    ollama pull "$DEFAULT_MODEL"
fi

# 4. Qwen CLI 설치
if ! command -v qwen &> /dev/null; then
    echo "[*] Qwen CLI를 설치합니다..."
    if command -v npm &> /dev/null; then
        npm install -g @qwen-code/qwen-code@latest || sudo npm install -g @qwen-code/qwen-code@latest || true
    else
        echo "[!] 오류: npm이 설치되어 있지 않아 Qwen CLI를 설치할 수 없습니다."
        exit 1
    fi
else
    echo "[*] Qwen CLI가 이미 설치되어 있습니다."
fi

# 5. 실행 스크립트 생성 (1.sh 스타일 적용)
LAUNCHER_SCRIPT="$AIDA_DIR/start_aida_ollama.sh"
echo "[*] AIDA 자동 실행 및 AI 터미널 연동 스크립트($LAUNCHER_SCRIPT)를 생성합니다..."

cat << 'EOF' > "$LAUNCHER_SCRIPT"
#!/usr/bin/env bash
set -Eeuo pipefail

AIDA_DIR=$(realpath "$(dirname "$0")")
BACKEND_DIR="$AIDA_DIR/backend"
START_SCRIPT="$AIDA_DIR/start.sh"

FRONTEND_URL="http://localhost:5173"
BACKEND_HEALTH_URL="http://localhost:8000/health"
OLLAMA_API_URL="http://127.0.0.1:11434/v1"
DEFAULT_MODEL="qwen2.5-coder:7b"

MAX_RETRIES=2
TIMESTAMP="$(date '+%Y%m%d_%H%M%S')"
LOG_BASE_DIR="$AIDA_DIR/logs/$TIMESTAMP"
LOG_FILE="$LOG_BASE_DIR/log.txt"
OLLAMA_SESSION_LOG="$LOG_BASE_DIR/ollama-session.txt"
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

echo "============================================================"
echo " AIDA + OLLAMA LAUNCHER (Automated Flow)"
echo " Logs: $LOG_FILE"
echo "============================================================"

if ! start_aida_with_retry; then
  fail "AIDA failed to start after $MAX_RETRIES attempts."
fi

if command -v xdg-open >/dev/null 2>&1; then
  log "Opening browser: $FRONTEND_URL"
  nohup xdg-open "$FRONTEND_URL" >/dev/null 2>&1 &
elif command -v open >/dev/null 2>&1; then
  log "Opening browser: $FRONTEND_URL"
  nohup open "$FRONTEND_URL" >/dev/null 2>&1 &
else
  warn "xdg-open and open not found; cannot open browser automatically"
fi

cat <<MSG

============================================================
READY
============================================================
Frontend: $FRONTEND_URL
Logs: $LOG_FILE
Ollama Session Log: $OLLAMA_SESSION_LOG

Next in AI Terminal:
  (Interactive command prompt)
============================================================

MSG

log "Launching AI Terminal (qwen) in interactive mode"
cd "$AIDA_DIR"
script -q -f -c "python3 aida.py --cli qwen --base-url \"$OLLAMA_API_URL\" --api-key \"ollama\" --model \"$DEFAULT_MODEL\"" "$OLLAMA_SESSION_LOG"
EOF

chmod +x "$LAUNCHER_SCRIPT"

echo "[+] 설정 완료! 바로 자동 웹/터미널 플로우를 실행합니다..."
exec "$LAUNCHER_SCRIPT"