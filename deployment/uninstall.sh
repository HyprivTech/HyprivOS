#!/usr/bin/env bash
set -euo pipefail

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run as root: sudo bash deployment/uninstall.sh"
  exit 1
fi

systemctl stop hyprivos hyprivos-agent 2>/dev/null || true
systemctl disable hyprivos hyprivos-agent 2>/dev/null || true
rm -f /etc/systemd/system/hyprivos.service /etc/systemd/system/hyprivos-agent.service
systemctl daemon-reload

rm -f /etc/nginx/sites-enabled/hyprivos.conf /etc/nginx/sites-available/hyprivos.conf
nginx -t && systemctl reload nginx || true

rm -rf /opt/hyprivos /run/hyprivos
echo "HyprivOS binaries and services removed. Customer data preserved at /home/hyprivos and /etc/hyprivos."
