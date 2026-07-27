#!/usr/bin/env bash
#
# One-time VPS bootstrap for POCKOIN CMF Lab (static site).
# Registers locations.d + shared port-80 gateway.
#
# Prerequisites (you do these yourself — this script never touches git):
#   - App code already present at APP_DIR (correct branch checked out)
#   - index.html exists
#
# Usage (on the server as root):
#   bash scripts/vps-init.sh
#
# Defaults:
#   APP_DIR=/var/www/ouropia/pockoin-cmf-lab
#   URL_PATH=/pockoin-cmf-lab

set -euo pipefail

APP_ROOT="${APP_ROOT:-/var/www/ouropia}"
APP_DIR="${APP_DIR:-${APP_ROOT}/pockoin-cmf-lab}"
URL_PATH="${URL_PATH:-/pockoin-cmf-lab}"
SERVICE_NAME="${SERVICE_NAME:-pockoin-cmf-lab}"
LOCATIONS_DIR="/etc/nginx/locations.d"
LOCATION_FILE="${LOCATIONS_DIR}/10-${SERVICE_NAME}.conf"
GATEWAY_SITE="/etc/nginx/sites-available/ouropia"
GATEWAY_ENABLED="/etc/nginx/sites-enabled/ouropia"

URL_PATH="/${URL_PATH#/}"
URL_PATH="${URL_PATH%/}"

if [[ "${EUID:-0}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

if [[ ! -d "${APP_DIR}" ]]; then
  echo "ERROR: APP_DIR not found: ${APP_DIR}"
  echo "Put the app code there first (clone/checkout yourself), then re-run."
  exit 1
fi

if [[ ! -f "${APP_DIR}/index.html" ]]; then
  echo "ERROR: ${APP_DIR}/index.html not found."
  exit 1
fi

echo "==> Installing / ensuring nginx + tools"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y \
  ca-certificates \
  curl \
  nginx \
  ufw \
  certbot \
  python3-certbot-nginx

mkdir -p "${LOCATIONS_DIR}"
chmod 755 "${APP_ROOT}" "${APP_DIR}"

echo "==> Writing independent location config: ${LOCATION_FILE}"
cat >"${LOCATION_FILE}" <<EOF
# ${SERVICE_NAME} — owns path ${URL_PATH}
# Loaded by gateway: include /etc/nginx/locations.d/*.conf;

location ${URL_PATH} {
  root ${APP_ROOT};
  index index.html;
  try_files \$uri \$uri/ ${URL_PATH}/index.html;
  client_max_body_size 20m;
}
EOF

echo "==> Ensuring shared port-80 gateway: ${GATEWAY_SITE}"
cat >"${GATEWAY_SITE}" <<'EOF'
# Shared HTTP entry for this host.
# Each app registers its own file under /etc/nginx/locations.d/
server {
  listen 80 default_server;
  listen [::]:80 default_server;
  server_name _;

  include /etc/nginx/locations.d/*.conf;
}
EOF

ln -sfn "${GATEWAY_SITE}" "${GATEWAY_ENABLED}"

shopt -s nullglob
for enabled in /etc/nginx/sites-enabled/*; do
  base="$(basename "${enabled}")"
  if [[ "${base}" == "ouropia" || "${base}" == "default" ]]; then
    continue
  fi
  if grep -Eq 'listen[[:space:]]+[\[\]:]*80' "${enabled}" 2>/dev/null; then
    echo "==> Disabling competing port-80 site: ${enabled}"
    rm -f "${enabled}"
  fi
done
shopt -u nullglob
rm -f /etc/nginx/sites-enabled/default

nginx -t
systemctl enable nginx
systemctl reload nginx

echo "==> Configuring firewall"
ufw allow OpenSSH
ufw allow 'Nginx Full'
ufw --force enable || true

cat <<EOF

Bootstrap complete for ${SERVICE_NAME} (no git operations).

  App root:     ${APP_DIR}
  URL path:     ${URL_PATH}
  Location cfg: ${LOCATION_FILE}
  Gateway:      ${GATEWAY_SITE}

Verify:
  curl -I http://127.0.0.1${URL_PATH}
  curl -I http://127.0.0.1${URL_PATH}/
  curl -I http://127.0.0.1${URL_PATH}/index.html

EOF
