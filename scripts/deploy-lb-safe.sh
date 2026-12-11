#!/usr/bin/env bash
set -Eeuo pipefail

# CampusAlert Nginx 안전 배포 스크립트
# 대상: Ubuntu 24.04 lb01
# 필요 파일:
#   app/index.html
#   config/campusalert.nginx.generated
#   config/campusalert-cache.conf

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

NEW_SITE="$PROJECT_DIR/config/campusalert.nginx.generated"
NEW_CACHE="$PROJECT_DIR/config/campusalert-cache.conf"
NEW_HTML="$PROJECT_DIR/app/index.html"

SITE="/etc/nginx/sites-available/campusalert"
CACHE="/etc/nginx/conf.d/campusalert-cache.conf"
HTML="/var/www/campusalert/index.html"

ENABLED_SITE="/etc/nginx/sites-enabled/campusalert"
DEFAULT_SITE="/etc/nginx/sites-enabled/default"

BACKUP_DIR=""
TMP_DIR=""
DEPLOY_STARTED=0
COMMITTED=0

# 기존 파일과 심볼릭 링크의 존재 여부 기록
HAD_SITE=0
HAD_CACHE=0
HAD_HTML=0
HAD_ENABLED_SITE=0
HAD_DEFAULT_SITE=0

echo "[1/6] 필수 파일 및 환경 확인"

for file in "$NEW_SITE" "$NEW_CACHE" "$NEW_HTML"; do
    if [[ ! -s "$file" ]]; then
        echo "필수 파일이 없거나 비어 있습니다: $file"
        exit 1
    fi
done

if ! command -v nginx >/dev/null 2>&1; then
    echo "Nginx가 설치되어 있지 않습니다."
    exit 1
fi

if ! sudo -v; then
    echo "sudo 인증에 실패했습니다."
    exit 1
fi

# 기존 설정 복구
rollback() {
    echo "[ROLLBACK] 기존 설정 복구 시작"

    local failed=0

    restore_item() {
        local had_item="$1"
        local backup="$2"
        local destination="$3"

        if [[ "$had_item" -eq 1 ]]; then
            if ! sudo cp -a "$backup" "$destination"; then
                failed=1
            fi
        else
            if ! sudo rm -f "$destination"; then
                failed=1
            fi
        fi
    }

    restore_item "$HAD_SITE" "$BACKUP_DIR/site" "$SITE"
    restore_item "$HAD_CACHE" "$BACKUP_DIR/cache" "$CACHE"
    restore_item "$HAD_HTML" "$BACKUP_DIR/html" "$HTML"

    restore_item "$HAD_ENABLED_SITE" \
        "$BACKUP_DIR/enabled" "$ENABLED_SITE"

    restore_item "$HAD_DEFAULT_SITE" \
        "$BACKUP_DIR/default" "$DEFAULT_SITE"

    if [[ "$failed" -eq 1 ]]; then
        echo "경고: 일부 파일 복구에 실패했습니다."
        return 1
    fi

    if ! sudo nginx -t; then
        echo "경고: 복구된 Nginx 설정 검사에 실패했습니다."
        return 1
    fi

    if sudo systemctl is-active --quiet nginx; then
        sudo systemctl reload nginx || return 1
    else
        sudo systemctl start nginx || return 1
    fi

    echo "[ROLLBACK] 기존 설정 복구 완료"
}

# 오류 발생 시 자동 복구
on_error() {
    local exit_code=$?

    trap - ERR
    set +e

    if [[ "$DEPLOY_STARTED" -eq 1 && "$COMMITTED" -eq 0 ]]; then
        echo "배포 도중 오류가 발생했습니다."
        rollback || echo "주의: 자동 복구를 완료하지 못했습니다."
    fi

    exit "$exit_code"
}

cleanup() {
    if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
        rm -rf "$TMP_DIR"
    fi
}

trap on_error ERR
trap cleanup EXIT

echo "[2/6] 캐시 디렉터리 준비"

sudo install -d -o www-data -g www-data \
    /var/cache/nginx/campusalert

echo "[3/6] 새로운 Nginx 설정 사전 검사"

TMP_DIR="$(mktemp -d)"

cat > "$TMP_DIR/nginx.conf" <<EOF
events {
    worker_connections 128;
}

http {
    include /etc/nginx/mime.types;
    include $NEW_CACHE;
    include $NEW_SITE;
}
EOF

sudo nginx -t -c "$TMP_DIR/nginx.conf"


echo "[4/6] 기존 설정 및 웹페이지 백업"

BACKUP_DIR="$(mktemp -d "$HOME/campusalert-lb-backup.XXXXXX")"

if sudo test -e "$SITE" || sudo test -L "$SITE"; then
    sudo cp -a "$SITE" "$BACKUP_DIR/site"
    HAD_SITE=1
fi

if sudo test -e "$CACHE" || sudo test -L "$CACHE"; then
    sudo cp -a "$CACHE" "$BACKUP_DIR/cache"
    HAD_CACHE=1
fi

if sudo test -e "$HTML" || sudo test -L "$HTML"; then
    sudo cp -a "$HTML" "$BACKUP_DIR/html"
    HAD_HTML=1
fi

if sudo test -e "$ENABLED_SITE" || sudo test -L "$ENABLED_SITE"; then
    sudo cp -a "$ENABLED_SITE" "$BACKUP_DIR/enabled"
    HAD_ENABLED_SITE=1
fi

if sudo test -e "$DEFAULT_SITE" || sudo test -L "$DEFAULT_SITE"; then
    sudo cp -a "$DEFAULT_SITE" "$BACKUP_DIR/default"
    HAD_DEFAULT_SITE=1
fi

echo "기존 설정 백업 완료"

echo "[5/6] 새 설정 적용"

DEPLOY_STARTED=1

sudo install -d /var/www/campusalert

sudo install -m 644 "$NEW_CACHE" "$CACHE"
sudo install -m 644 "$NEW_SITE" "$SITE"
sudo install -m 644 "$NEW_HTML" "$HTML"

sudo ln -sfn "$SITE" "$ENABLED_SITE"
sudo rm -f "$DEFAULT_SITE"

echo "Nginx 최종 설정 검사"

sudo nginx -t

echo "[6/6] Nginx 서비스 재적용"

if sudo systemctl is-active --quiet nginx; then
    sudo systemctl reload nginx
else
    sudo systemctl start nginx
fi

sudo systemctl enable nginx

echo "HTTP Health Check"

curl --fail --silent --show-error \
    --retry 5 \
    --retry-delay 2 \
    --retry-connrefused \
    http://127.0.0.1/health

COMMITTED=1

echo
echo "===================================="
echo "CampusAlert Nginx 배포 성공"
echo "기존 설정 백업: $BACKUP_DIR"
echo "===================================="
