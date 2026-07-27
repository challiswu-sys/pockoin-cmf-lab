#!/usr/bin/env bash
#
# Reload nginx after static files on disk already updated.
# Does NOT touch git. You pull / checkout the desired branch yourself first.
#
# Usage (as root):
#   cd /var/www/ouropia/pockoin-cmf-lab   # already on the right branch
#   bash scripts/vps-deploy.sh
#
# Optional env:
#   APP_DIR=/var/www/ouropia/pockoin-cmf-lab
#   SERVICE_NAME=pockoin-cmf-lab

set -euo pipefail

APP_DIR="${APP_DIR:-/var/www/ouropia/pockoin-cmf-lab}"
SERVICE_NAME="${SERVICE_NAME:-pockoin-cmf-lab}"
LOCATION_FILE="/etc/nginx/locations.d/10-${SERVICE_NAME}.conf"

if [[ "${EUID:-0}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

if [[ ! -d "${APP_DIR}" ]]; then
  echo "Missing app directory: ${APP_DIR}"
  exit 1
fi

if [[ ! -f "${APP_DIR}/index.html" ]]; then
  echo "ERROR: ${APP_DIR}/index.html not found."
  exit 1
fi

if [[ ! -f "${LOCATION_FILE}" ]]; then
  echo "WARNING: ${LOCATION_FILE} missing. Run scripts/vps-init.sh first."
fi

echo "==> Reload nginx (serving files already in ${APP_DIR})"
nginx -t
systemctl reload nginx

echo "Deploy finished (no git operations)."
echo "URL path: /pockoin-cmf-lab"
echo "Files:    ${APP_DIR}"
echo "nginx:    ${LOCATION_FILE}"
