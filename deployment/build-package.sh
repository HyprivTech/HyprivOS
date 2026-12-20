#!/usr/bin/env bash
# ==============================================================================
# HyprivOS — Portable Linux x86_64 Executable Package Builder
# Builds frontend/dist + optimized Rust core/agent binaries into dist/hyprivos-linux-x86_64.tar.gz
# ==============================================================================

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${PROJECT_ROOT}/dist"
RELEASE_NAME="hyprivos-linux-x86_64"
STAGE_DIR="/tmp/${RELEASE_NAME}-stage"

echo "==> [1/4] Building Svelte 5 frontend production bundle..."
cd "${PROJECT_ROOT}/frontend"
npm ci --silent 2>/dev/null || npm install --silent
npm run build

echo "==> [2/4] Compiling optimized Rust release binaries..."
cd "${PROJECT_ROOT}"
cargo build --release --workspace

echo "==> [3/4] Staging portable release archive..."
rm -rf "${DIST_DIR}" "${STAGE_DIR}"
mkdir -p "${DIST_DIR}" "${STAGE_DIR}/frontend" "${STAGE_DIR}/deployment/nginx" "${STAGE_DIR}/deployment/systemd"

cp -f "${PROJECT_ROOT}/target/release/HyprivOS" "${STAGE_DIR}/HyprivOS"
cp -f "${PROJECT_ROOT}/target/release/hyprivos-agent" "${STAGE_DIR}/hyprivos-agent"
chmod +x "${STAGE_DIR}/HyprivOS" "${STAGE_DIR}/hyprivos-agent"

cp -r "${PROJECT_ROOT}/frontend/dist" "${STAGE_DIR}/frontend/dist"
cp -f "${PROJECT_ROOT}/install.sh" "${STAGE_DIR}/install.sh"
cp -f "${PROJECT_ROOT}/deployment/nginx/hyprivos.conf" "${STAGE_DIR}/deployment/nginx/hyprivos.conf"
cp -f "${PROJECT_ROOT}/deployment/systemd/"*.service "${STAGE_DIR}/deployment/systemd/"
cp -f "${PROJECT_ROOT}/deployment/health-check.sh" "${STAGE_DIR}/deployment/health-check.sh" 2>/dev/null || true
cp -f "${PROJECT_ROOT}/deployment/uninstall.sh" "${STAGE_DIR}/deployment/uninstall.sh" 2>/dev/null || true
cp -f "${PROJECT_ROOT}/deployment/update.sh" "${STAGE_DIR}/deployment/update.sh" 2>/dev/null || true
cp -f "${PROJECT_ROOT}/deployment/backup.sh" "${STAGE_DIR}/deployment/backup.sh" 2>/dev/null || true
cp -f "${PROJECT_ROOT}/deployment/restore.sh" "${STAGE_DIR}/deployment/restore.sh" 2>/dev/null || true
chmod +x "${STAGE_DIR}/install.sh"

echo "==> [4/4] Compressing ${RELEASE_NAME}.tar.gz..."
tar -czvf "${DIST_DIR}/${RELEASE_NAME}.tar.gz" -C "${STAGE_DIR}" .
(cd "${DIST_DIR}" && sha256sum "${RELEASE_NAME}.tar.gz" > "${RELEASE_NAME}.tar.gz.sha256")
rm -rf "${STAGE_DIR}"

echo ""
echo "✔ Portable executable build ready:"
ls -lh "${DIST_DIR}/${RELEASE_NAME}.tar.gz"
