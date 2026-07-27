#!/usr/bin/env bash
# 需以 root 运行: sudo bash scripts/ci-deploy.sh
set -euo pipefail

cd /var/www/ouropia/pockoin-cmf-lab

echo "==> git update"
git fetch origin
git checkout main
git pull --ff-only origin main

echo "==> vps-deploy"
bash scripts/vps-deploy.sh
