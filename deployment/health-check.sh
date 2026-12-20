#!/usr/bin/env bash
set -euo pipefail

URL="${1:-http://127.0.0.1:8080/api/health}"
RESP="$(curl -fsS "$URL")"
echo "$RESP" | grep -q '"ok":true'
echo "HyprivOS health check passed: $RESP"
