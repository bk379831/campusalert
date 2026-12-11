#!/usr/bin/env bash
set -euo pipefail

# CampusAlert 웹 서버 자동 배포
# 실행 위치: CampusAlert 프로젝트 루트
# 대상: Ubuntu 24.04 웹 서버

APP_DIR="/home/ubuntu/campusalert"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "[1/5] Python 및 필수 패키지 설치"
sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y python3 python3-venv python3-pip curl

echo "[2/5] 애플리케이션 파일 배치"
sudo install -d -o ubuntu -g ubuntu "$APP_DIR"
sudo install -o ubuntu -g ubuntu -m 644 \
  "$PROJECT_DIR/app/app.py" "$APP_DIR/app.py"
sudo install -o ubuntu -g ubuntu -m 644 \
  "$PROJECT_DIR/app/requirements.txt" "$APP_DIR/requirements.txt"

echo "[3/5] Python 가상환경 및 의존성 설치"
if [ ! -f "$APP_DIR/.venv/bin/python" ]; then
  sudo -u ubuntu python3 -m venv "$APP_DIR/.venv"
fi
sudo -u ubuntu "$APP_DIR/.venv/bin/python" -m pip install \
  -r "$APP_DIR/requirements.txt"

echo "[4/5] systemd 서비스 등록"
sudo install -o root -g root -m 644 \
  "$PROJECT_DIR/config/campusalert.service" \
  /etc/systemd/system/campusalert.service

sudo systemctl daemon-reload
sudo systemctl enable campusalert
sudo systemctl restart campusalert

echo "[5/5] 서비스 상태 확인"
sudo systemctl is-active --quiet campusalert

# 서버 내부에서 Flask API 확인
curl --fail --silent --show-error --retry 5 \
  --retry-delay 2 --retry-connrefused \
  http://127.0.0.1:8000/health

echo
echo "CampusAlert 웹 서버 배포 완료"
