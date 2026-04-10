#!/bin/bash
# ==============================================================================
# AIDA + Ollama 자동화 설정 및 연동 스크립트 (Kali Linux 권장)
# ==============================================================================

set -e

# 설정할 기본 모델 (코드 작성 및 보안 도구 분석에 뛰어난 Qwen 2.5 Coder 모델 사용)
DEFAULT_MODEL="qwen2.5-coder:7b"
OLLAMA_API_URL="http://127.0.0.1:11434/v1"

echo "======================================================="
echo " AIDA + 로컬 Ollama(완전 무료/오프라인) 연동 설정 시작"
echo "======================================================="

# 1. Ollama 설치 확인 및 자동 설치
if ! command -v ollama &> /dev/null; then
    echo "[*] 로컬에 Ollama가 설치되어 있지 않습니다. 다운로드 및 설치를 진행합니다..."
    curl -fsSL https://ollama.com/install.sh | sh
else
    echo "[+] Ollama가 이미 설치되어 있습니다."
fi

# 2. Ollama 서비스 시작
echo "[*] Ollama 서비스 상태를 확인합니다..."
if systemctl is-active --quiet ollama; then
    echo "[+] Ollama 서비스가 실행 중입니다."
else
    echo "[*] Ollama 서비스를 시작합니다..."
    sudo systemctl enable ollama || true
    sudo systemctl start ollama || true
    sleep 3
fi

# 3. 모델 다운로드 여부 확인 및 자동 다운로드
echo "[*] 기본 모델($DEFAULT_MODEL) 존재 여부를 확인합니다..."
if ! ollama list | grep -q "${DEFAULT_MODEL%:*} "; then
    echo "[*] 모델이 없습니다. $DEFAULT_MODEL 모델을 다운로드합니다. (시간이 걸릴 수 있습니다)"
    ollama pull "$DEFAULT_MODEL"
else
    echo "[+] $DEFAULT_MODEL 모델이 이미 준비되어 있습니다."
fi

# 4. AIDA 연동을 위한 Qwen CLI 설치
if ! command -v qwen &> /dev/null; then
    echo "[*] AIDA와 로컬 모델 연동에 필요한 Qwen CLI를 설치합니다..."
    if command -v npm &> /dev/null; then
        sudo npm install -g @qwen-code/qwen-code@latest
    else
        bash -c "$(curl -fsSL https://qwen-code-assets.oss-cn-hangzhou.aliyuncs.com/installation/install-qwen.sh)"
    fi
    echo "[+] Qwen CLI 설치 완료."
else
    echo "[+] Qwen CLI가 이미 설치되어 있습니다."
fi

# 5. AIDA + Ollama 완벽 연동 실행 스크립트 생성 (1.sh 방식 적용)
LAUNCHER_SCRIPT="start_aida_ollama.sh"
echo "[*] AIDA 자동 실행 및 AI 터미널 연동 스크립트($LAUNCHER_SCRIPT)를 생성합니다..."

cat << 'EOF' > "$LAUNCHER_SCRIPT"
#!/usr/bin/env bash
set -e

MODEL="qwen2.5-coder:7b"
BASE_URL="http://127.0.0.1:11434/v1"
API_KEY="ollama"
FRONTEND_URL="http://localhost:5173"
BACKEND_HEALTH_URL="http://localhost:8000/health"

echo "=================================================="
echo "로컬 Ollama($MODEL)와 함께 AIDA를 시작합니다..."
echo "=================================================="

# AIDA 디렉토리에서 실행하는지 확인
if [ ! -f "start.sh" ]; then
    echo "오류: 이 스크립트는 AIDA 최상위 디렉토리에서 실행해야 합니다."
    exit 1
fi

log() {
  printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$*"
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

# 1. AIDA 백그라운드 구동 (자동 Yes 응답 처리)
log "AIDA(start.sh) 스크립트 구동을 확인 및 시작합니다..."
# docker compose로 구동되는 AIDA를 백그라운드에서 초기화
printf 'y\n' | ./start.sh >/dev/null 2>&1 &

# 2. 서비스 헬스 체크 대기
log "백엔드 및 프론트엔드 연결을 대기합니다..."
if wait_http_ok "$BACKEND_HEALTH_URL" "Backend" 40 2 && wait_http_ok "$FRONTEND_URL" "Frontend" 40 2; then
  log "AIDA 서비스가 모두 준비되었습니다."
else
  echo "오류: AIDA 서비스가 정상적으로 시작되지 않았습니다."
  exit 1
fi

# 3. 자동으로 웹 컨트롤 브라우저 열기
if command -v xdg-open >/dev/null 2>&1; then
    log "웹 컨트롤 브라우저 오픈: $FRONTEND_URL"
    nohup xdg-open "$FRONTEND_URL" >/dev/null 2>&1 &
elif command -v open >/dev/null 2>&1; then
    log "웹 컨트롤 브라우저 오픈: $FRONTEND_URL"
    nohup open "$FRONTEND_URL" >/dev/null 2>&1 &
fi

# 4. 터미널 AI 명령 대화창 실행
log "Ollama 모델과 연동된 터미널 AI 명령 대화창을 실행합니다..."
sleep 1

# AIDA의 Qwen CLI 모드를 사용하여 Ollama 모델로 직접 터미널 UI 실행
python3 aida.py --cli qwen \
    --base-url "$BASE_URL" \
    --api-key "$API_KEY" \
    --model "$MODEL" \
    "$@"
EOF

chmod +x "$LAUNCHER_SCRIPT"

echo "======================================================="
echo "[+] 모든 설정이 성공적으로 완료되었습니다!"
echo "[+] 이제 다음 명령어로 언제든지 웹 브라우저와 AI 터미널을 동시에 실행할 수 있습니다:"
echo ""
echo "    ./$LAUNCHER_SCRIPT"
echo "======================================================="