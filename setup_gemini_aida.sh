#!/usr/bin/env bash
set -Eeuo pipefail

# ==============================================================================
# AIDA + Gemini 자동화 설정 및 연동 스크립트 (Kali Linux 권장)
# ==============================================================================
# 이 스크립트는 AIDA를 백그라운드에서 실행하고, Gemini MCP 설정을 자동 구성한 뒤,
# 웹 브라우저와 Gemini CLI 터미널 대화창을 자동으로 열어줍니다.

AIDA_DIR=$(pwd)
if [ ! -f "start.sh" ]; then
    echo "오류: 이 스크립트는 AIDA 최상위 디렉토리에서 실행해야 합니다."
    exit 1
fi

BACKEND_DIR="$AIDA_DIR/backend"
START_SCRIPT="$AIDA_DIR/start.sh"

FRONTEND_URL="http://localhost:5173"
BACKEND_HEALTH_URL="http://localhost:8000/health"

GEMINI_CFG_DIR="$HOME/.gemini"
GEMINI_CFG_FILE="$GEMINI_CFG_DIR/settings.json"

log() {
  printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$*"
}

fail() {
  printf '[%s] [ERROR] %s\n' "$(date '+%H:%M:%S')" "$*" >&2
  exit 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || fail "필수 명령어를 찾을 수 없습니다: $1"
}

check_prereqs() {
  log "필수 구성 요소 확인 중..."
  require_cmd docker
  require_cmd curl
  require_cmd python3
  require_cmd gemini

  [[ -d "$BACKEND_DIR" ]] || fail "Backend 디렉토리를 찾을 수 없습니다: $BACKEND_DIR"
  [[ -f "$BACKEND_DIR/mcp/aida_mcp_server.py" ]] || fail "AIDA MCP 서버 파일을 찾을 수 없습니다."
}

write_gemini_config() {
  log "Gemini MCP 구성 파일(settings.json)을 생성합니다..."
  mkdir -p "$GEMINI_CFG_DIR"

  # 백엔드 venv python 경로 확인
  PYTHON_BIN="$BACKEND_DIR/venv/bin/python"
  if [ ! -x "$PYTHON_BIN" ]; then
      log "백엔드 venv가 감지되지 않아 시스템 Python3를 사용합니다."
      PYTHON_BIN="python3"
  fi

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
  log "Gemini 설정 완료: $GEMINI_CFG_FILE"
}

wait_http_ok() {
  local url="$1"
  local name="$2"
  local tries="${3:-40}"
  local delay="${4:-2}"

  for ((i=1; i<=tries; i++)); do
    if curl -fsS "$url" >/dev/null 2>&1; then
      log "$name 서비스 연결 완료: $url"
      return 0
    fi
    sleep "$delay"
  done
  return 1
}

start_aida() {
  log "AIDA(start.sh) 스크립트 구동을 시작합니다..."
  # docker compose로 구동되는 AIDA를 백그라운드에서 초기화 (포트 충돌 방지를 위해 y 자동 입력)
  printf 'y\n' | ./start.sh >/dev/null 2>&1 &
}

open_browser() {
  if command -v xdg-open >/dev/null 2>&1; then
    log "웹 브라우저를 엽니다: $FRONTEND_URL"
    nohup xdg-open "$FRONTEND_URL" >/dev/null 2>&1 &
  elif command -v open >/dev/null 2>&1; then
    log "웹 브라우저를 엽니다: $FRONTEND_URL"
    nohup open "$FRONTEND_URL" >/dev/null 2>&1 &
  else
    log "웹 브라우저를 자동으로 열 수 없습니다. 직접 접속해주세요: $FRONTEND_URL"
  fi
}

launch_gemini() {
  log "Gemini CLI 터미널 모드를 시작합니다..."
  sleep 1
  
  echo "=================================================="
  echo "[+] AIDA + Gemini 연동이 완료되었습니다."
  echo "1. 브라우저에서 사용할 Assessment를 생성/선택하세요."
  echo "2. 이 터미널에서 다음 명령어를 입력하세요:"
  echo "   /mcp list"
  echo "   Load assessment \"생성한이름\""
  echo "=================================================="
  
  gemini
}

main() {
  check_prereqs
  write_gemini_config
  start_aida
  
  log "백엔드 및 프론트엔드 연결을 대기합니다..."
  if wait_http_ok "$BACKEND_HEALTH_URL" "Backend" 40 2 && wait_http_ok "$FRONTEND_URL" "Frontend" 40 2; then
    log "AIDA 서비스가 모두 준비되었습니다."
  else
    fail "AIDA 서비스가 정상적으로 시작되지 않았습니다."
  fi

  open_browser
  launch_gemini
}

main "$@"
