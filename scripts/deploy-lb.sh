#!/usr/bin/env bash
set -euo pipefail

# CampusAlert 로드 밸런서 자동 배포
# 실행 위치: Ubuntu 24.04 로드 밸런서
# 프로젝트의 app/, config/, scripts/ 폴더가 필요함

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "[1/5] Nginx 설치"
sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y nginx curl

echo "[2/5] 캐시 디렉터리 생성"
sudo install -d -o www-data -g www-data \
  /var/cache/nginx/campusalert

echo "[3/5] 설정 파일 배치"
sudo install -o root -g root -m 644 \
  "$PROJECT_DIR/config/campusalert-cache.conf" \
  /etc/nginx/conf.d/campusalert-cache.conf

sudo install -o root -g root -m 644 \
  "$PROJECT_DIR/config/campusalert.nginx.generated" \
  /etc/nginx/sites-available/campusalert

sudo ln -sfn /etc/nginx/sites-available/campusalert \
  /etc/nginx/sites-enabled/campusalert

sudo rm -f /etc/nginx/sites-enabled/default

echo "[4/5] 웹페이지 배치"
sudo install -d /var/www/campusalert
sudo install -o root -g root -m 644 \
  "$PROJECT_DIR/app/index.html" \
  /var/www/campusalert/index.html

echo "[5/5] Nginx 설정 및 서비스 확인"
sudo nginx -t
sudo systemctl enable nginx
sudo systemctl reload-or-restart nginx

curl --fail --silent --show-error --retry 5 \
  --retry-delay 2 --retry-connrefused \
  http://127.0.0.1/health

echo
echo "CampusAlert 로드 밸런서 배포 완료"
