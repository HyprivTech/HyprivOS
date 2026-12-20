#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: sudo bash deployment/restore.sh /home/hyprivos/backups/hyprivos-backup-....tar.gz"
  exit 1
fi

ARCHIVE="$1"
if [[ ! -f "$ARCHIVE" ]]; then
  echo "Archive not found: $ARCHIVE"
  exit 1
fi

if [[ -f "$ARCHIVE.sha256" ]]; then
  sha256sum -c "$ARCHIVE.sha256"
fi

systemctl stop hyprivos hyprivos-agent || true
tar -xzf "$ARCHIVE" -C /
systemctl start hyprivos-agent hyprivos
echo "Restore complete."
