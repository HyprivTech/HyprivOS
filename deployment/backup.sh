#!/usr/bin/env bash
set -euo pipefail

DATA_DIR="/home/hyprivos"
CONF_DIR="/etc/hyprivos"
OUT_DIR="/home/hyprivos/backups"
mkdir -p "$OUT_DIR"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
ARCHIVE="$OUT_DIR/hyprivos-backup-$STAMP.tar.gz"

tar -czf "$ARCHIVE" \
  "$DATA_DIR/hyprivos.db" \
  "$CONF_DIR" \
  /etc/nginx/sites-available/hyprivos-*.conf 2>/dev/null || tar -czf "$ARCHIVE" "$DATA_DIR/hyprivos.db" "$CONF_DIR"

sha256sum "$ARCHIVE" > "$ARCHIVE.sha256"
echo "Backup created: $ARCHIVE"
