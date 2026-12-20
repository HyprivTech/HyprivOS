#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="/opt/hyprivos"
ROLLBACK_DIR="/opt/hyprivos.rollback.$(date +%Y%m%d%H%M%S)"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run as root: sudo bash deployment/update.sh"
  exit 1
fi

echo "Backing up current installation to $ROLLBACK_DIR..."
cp -a "$INSTALL_DIR" "$ROLLBACK_DIR"
bash deployment/backup.sh || true

rollback() {
  echo "Upgrade failed; rolling back..."
  systemctl stop hyprivos hyprivos-agent || true
  rm -rf "$INSTALL_DIR"
  mv "$ROLLBACK_DIR" "$INSTALL_DIR"
  systemctl start hyprivos-agent hyprivos || true
  exit 1
}
trap rollback ERR

install -m 0755 target/release/HyprivOS "$INSTALL_DIR/hyprivos-core"
install -m 0755 target/release/hyprivos-agent "$INSTALL_DIR/hyprivos-agent"
rm -rf "$INSTALL_DIR/frontend/dist"
cp -r frontend/dist "$INSTALL_DIR/frontend/dist"

systemctl restart hyprivos-agent
systemctl restart hyprivos
sleep 2
bash deployment/health-check.sh
trap - ERR
echo "HyprivOS updated cleanly."
