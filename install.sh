#!/usr/bin/env bash
# ==============================================================================
# HyprivOS — 1-Line Universal Ubuntu 24.04 Installer
# Usage:
#   curl -sL https://raw.githubusercontent.com/<YOUR_GITHUB_USER>/HyprivOS/main/install.sh | sudo bash
# ==============================================================================

set -euo pipefail

main() {

COLOR_RESET="\033[0m"
COLOR_CYAN="\033[1;36m"
COLOR_GREEN="\033[1;32m"
COLOR_YELLOW="\033[1;33m"
COLOR_BLUE="\033[1;34m"
COLOR_RED="\033[1;31m"
COLOR_WHITE="\033[1;37m"

clear 2>/dev/null || true
echo -e "${COLOR_CYAN}"
cat << "EOF"
  ██╗  ██╗██╗   ██╗██████╗ ██████╗ ██╗██╗   ██╗
  ██║  ██║╚██╗ ██╔╝██╔══██╗██╔══██╗██║██║   ██║
  ███████║ ╚████╔╝ ██████╔╝██████╔╝██║██║   ██║
  ██╔══██║  ╚██╔╝  ██╔═══╝ ██╔══██╗██║╚██╗ ██╔╝
  ██║  ██║   ██║   ██║     ██║  ██║██║ ╚████╔╝
  ╚═╝  ╚═╝   ╚═╝   ╚═╝     ╚═╝  ╚═╝╚═╝  ╚═══╝  OS
      Rust-Powered Linux Hosting Operating System
EOF
echo -e "${COLOR_RESET}"

INSTALL_DIR="/opt/hyprivos"
DATA_DIR="/home/hyprivos"
CONF_DIR="/etc/hyprivos"
ENV_FILE="${CONF_DIR}/hyprivos.env"
GITHUB_REPO="${HYPRIV_REPO:-HyprivTech/HyprivOS}"
GITHUB_RELEASE_API="https://api.github.com/repos/${GITHUB_REPO}/releases/latest"
RAW_BASE="https://raw.githubusercontent.com/${GITHUB_REPO}/main"
IPV4_PORT="${HYPRIV_PORT:-3456}"
IPV6_PORT="80"
LOG_FILE="/tmp/hyprivos-install.log"
: > "$LOG_FILE"

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  echo -e "${COLOR_RED}Error: Run as root or with sudo:${COLOR_RESET}"
  echo "  curl -sL ${RAW_BASE}/install.sh | sudo bash"
  exit 1
fi

CURRENT_PCT=0
SPINNER_PID=""
SPIN_CHARS=('|' '/' '-' '\')
if [ "${TERM:-}" = "linux" ]; then
  SPIN_COLORS=('1;36' '1;34' '1;35' '1;31' '1;33' '1;32')
else
  SPIN_COLORS=(
    '1;38;5;51'  '1;38;5;45'  '1;38;5;39'  '1;38;5;33'
    '1;38;5;63'  '1;38;5;99'  '1;38;5;135' '1;38;5;171'
    '1;38;5;207' '1;38;5;205' '1;38;5;203' '1;38;5;209'
    '1;38;5;215' '1;38;5;221' '1;38;5;226' '1;38;5;190'
    '1;38;5;154' '1;38;5;118' '1;38;5;82'  '1;38;5;47'
    '1;38;5;48'  '1;38;5;49'  '1;38;5;50'
  )
fi
SPIN_STEP=0

draw_bar() {
  local pct=$1
  local label=$2
  local spin_idx=${3:-$SPIN_STEP}
  local width=32
  local filled=$((pct * width / 100))
  local empty=$((width - filled))
  local bar=""
  local i
  for ((i=0; i<filled; i++)); do bar+="█"; done
  for ((i=0; i<empty; i++)); do bar+="░"; done

  if [ "$pct" -ge 100 ]; then
    printf "\r\033[2K  \033[1;36m[\033[1;32m%s\033[1;36m]\033[0m \033[1;32m%3d%%\033[0m  \033[1;32m✔\033[0m  %s" "$bar" "$pct" "$label"
  else
    local c_idx=$((spin_idx % ${#SPIN_CHARS[@]}))
    local col_idx=$((spin_idx % ${#SPIN_COLORS[@]}))
    local sch="${SPIN_CHARS[$c_idx]}"
    local scol="${SPIN_COLORS[$col_idx]}"
    printf "\r\033[2K  \033[1;36m[\033[1;32m%s\033[1;36m]\033[0m \033[1;33m%3d%%\033[0m  \033[%sm%s\033[0m  %s" "$bar" "$pct" "$scol" "$sch" "$label"
  fi
}

stop_spinner() {
  if [ -n "${SPINNER_PID:-}" ]; then
    kill "$SPINNER_PID" 2>/dev/null || true
    wait "$SPINNER_PID" 2>/dev/null || true
    SPINNER_PID=""
  fi
}

start_spinner() {
  local pct=$1
  local label=$2
  stop_spinner
  if [ -t 1 ]; then
    (
      trap 'exit 0' TERM INT
      local step=0
      while true; do
        draw_bar "$pct" "$label" "$step"
        step=$((step + 1))
        sleep 0.08
      done
    ) &
    SPINNER_PID=$!
  fi
}

trap stop_spinner EXIT INT TERM

progress_bar() {
  local target=$1
  local label=$2
  stop_spinner
  if [ "$target" -lt "$CURRENT_PCT" ]; then
    target=$CURRENT_PCT
  fi
  if [ -t 1 ]; then
    while [ "$CURRENT_PCT" -lt "$target" ]; do
      CURRENT_PCT=$((CURRENT_PCT + 1))
      SPIN_STEP=$((SPIN_STEP + 1))
      draw_bar "$CURRENT_PCT" "$label" "$SPIN_STEP"
      sleep 0.015
    done
    if [ "$target" -ge 100 ]; then
      draw_bar 100 "$label" 0
      printf "\n"
    else
      start_spinner "$CURRENT_PCT" "$label"
    fi
  else
    CURRENT_PCT=$target
    draw_bar "$target" "$label" 0
    if [ "$target" -ge 100 ]; then
      printf "\n"
    fi
  fi
}

IS_UPDATE=0
if [ "${HYPRIV_FORCE_INSTALL:-0}" != "1" ] && [ -f "$ENV_FILE" ] && [ -x "${INSTALL_DIR}/hyprivos-core" ] && [ -f "${DATA_DIR}/hyprivos.db" ]; then
  IS_UPDATE=1
  echo -e "  ${COLOR_GREEN}● Existing HyprivOS detected — running quick update (preserving users & data)${COLOR_RESET}"
fi

progress_bar 2 "Checking system requirements..."
ARCH="$(uname -m)"
AVAIL_DISK_MB="$(df -Pm / | awk 'NR==2 {print $4}')"
if [ "${AVAIL_DISK_MB:-0}" -lt 1536 ]; then
  stop_spinner
  echo ""
  echo -e "${COLOR_RED}Error: At least 1.5 GB free disk space is required.${COLOR_RESET}"
  exit 1
fi

if [ "$IS_UPDATE" -eq 0 ]; then
  progress_bar 14 "Preparing HyprivOS environment..."
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq </dev/null >>"$LOG_FILE" 2>&1 || true
  progress_bar 22 "Installing system packages..."
  apt-get install -y -qq \
    curl wget tar gzip unzip zip openssl sqlite3 \
    nginx certbot python3-certbot-nginx ufw quota \
    openssh-server network-manager iw wireless-tools iproute2 net-tools ca-certificates \
    xorg openbox xinit x11-xserver-utils unclutter udev dbus-x11 </dev/null >>"$LOG_FILE" 2>&1 || true

  progress_bar 28 "Installing HyprivOS components..."
  mkdir -p /etc/X11 /var/lib/hyprivos-kiosk
  cat > /etc/X11/Xwrapper.config <<'XEOF'
allowed_users=anybody
needs_root_rights=yes
XEOF

  if ! command -v google-chrome >/dev/null 2>&1 && ! command -v google-chrome-stable >/dev/null 2>&1; then
    CHROME_DEB="$(mktemp --suffix=.deb)"
    if curl -fsSL "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" -o "$CHROME_DEB" </dev/null >>"$LOG_FILE" 2>&1; then
      apt-get install -y -qq "$CHROME_DEB" </dev/null >>"$LOG_FILE" 2>&1 || apt-get install -f -y -qq </dev/null >>"$LOG_FILE" 2>&1 || true
    fi
    rm -f "$CHROME_DEB"
  fi
  if ! command -v google-chrome >/dev/null 2>&1 && ! command -v google-chrome-stable >/dev/null 2>&1 && ! command -v chromium >/dev/null 2>&1 && ! command -v chromium-browser >/dev/null 2>&1; then
    apt-get install -y -qq chromium </dev/null >>"$LOG_FILE" 2>&1 || apt-get install -y -qq chromium-browser </dev/null >>"$LOG_FILE" 2>&1 || snap install chromium </dev/null >>"$LOG_FILE" 2>&1 || true
  fi

  systemctl enable --now ssh.socket </dev/null >>"$LOG_FILE" 2>&1 || true
  systemctl enable --now ssh </dev/null >>"$LOG_FILE" 2>&1 || systemctl enable --now sshd </dev/null >>"$LOG_FILE" 2>&1 || true
  systemctl enable --now NetworkManager </dev/null >>"$LOG_FILE" 2>&1 || true

  progress_bar 32 "Configuring system performance & connectivity..."
  mkdir -p /etc/NetworkManager/conf.d /etc/systemd/logind.conf.d /etc/ssh/sshd_config.d
  cat << 'NMEOF' > /etc/NetworkManager/conf.d/hypriv-always-online.conf
[connection]
wifi.powersave = 2
NMEOF

  cat << 'LGEOF' > /etc/systemd/logind.conf.d/hypriv-server.conf
[Login]
KillUserProcesses=no
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
IdleAction=ignore
LGEOF
  systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target >>"$LOG_FILE" 2>&1 || true
  systemctl reload systemd-logind >>"$LOG_FILE" 2>&1 || true

  progress_bar 45 "Installing core services..."
  if ! command -v node >/dev/null 2>&1; then
    NS_TMP="$(mktemp)"
    if curl -fsSL https://deb.nodesource.com/setup_20.x -o "$NS_TMP" </dev/null >>"$LOG_FILE" 2>&1; then
      bash "$NS_TMP" </dev/null >>"$LOG_FILE" 2>&1 || true
    fi
    rm -f "$NS_TMP"
    apt-get install -y -qq nodejs </dev/null >>"$LOG_FILE" 2>&1 || true
  fi
  progress_bar 50 "Finalizing background services..."
  if command -v npm >/dev/null 2>&1 && ! command -v pm2 >/dev/null 2>&1; then
    npm install -g pm2 --silent </dev/null >>"$LOG_FILE" 2>&1 || true
  fi
else
  progress_bar 28 "Checking existing HyprivOS installation..."
  mkdir -p /etc/X11 /var/lib/hyprivos-kiosk
  cat > /etc/X11/Xwrapper.config <<'XEOF'
allowed_users=anybody
needs_root_rights=yes
XEOF
  systemctl enable --now ssh.socket </dev/null >>"$LOG_FILE" 2>&1 || true
  systemctl enable --now ssh </dev/null >>"$LOG_FILE" 2>&1 || systemctl enable --now sshd </dev/null >>"$LOG_FILE" 2>&1 || true
fi

progress_bar 55 "Setting up HyprivOS storage & user space..."
id -u hyprivos >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin hyprivos
mkdir -p "$INSTALL_DIR/frontend" "$DATA_DIR/users" "$DATA_DIR/backups" "$CONF_DIR" /run/hyprivos

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || echo "")"
SRC_BUNDLE_DIR=""

if [ -n "$SCRIPT_DIR" ] && [ -x "${SCRIPT_DIR}/HyprivOS" ] && [ -d "${SCRIPT_DIR}/frontend/dist" ]; then
  SRC_BUNDLE_DIR="$SCRIPT_DIR"
elif [ -n "$SCRIPT_DIR" ] && [ -x "${SCRIPT_DIR}/target/release/HyprivOS" ] && [ -d "${SCRIPT_DIR}/frontend/dist" ]; then
  SRC_BUNDLE_DIR="$SCRIPT_DIR"
fi

progress_bar 68 "Downloading HyprivOS..."
if [ -n "$SRC_BUNDLE_DIR" ]; then
  if [ -f "${SRC_BUNDLE_DIR}/target/release/HyprivOS" ]; then
    install -m 0755 "${SRC_BUNDLE_DIR}/target/release/HyprivOS" "${INSTALL_DIR}/hyprivos-core"
    install -m 0755 "${SRC_BUNDLE_DIR}/target/release/hyprivos-agent" "${INSTALL_DIR}/hyprivos-agent"
  else
    install -m 0755 "${SRC_BUNDLE_DIR}/HyprivOS" "${INSTALL_DIR}/hyprivos-core"
    install -m 0755 "${SRC_BUNDLE_DIR}/hyprivos-agent" "${INSTALL_DIR}/hyprivos-agent"
  fi
  rm -rf "${INSTALL_DIR}/frontend/dist"
  cp -r "${SRC_BUNDLE_DIR}/frontend/dist" "${INSTALL_DIR}/frontend/dist"
else
  TMP_DL="$(mktemp -d)"
  TAR_URL="$(curl -sL "$GITHUB_RELEASE_API" 2>/dev/null | grep -o 'https://[^"]*hyprivos-linux-x86_64\.tar\.gz' | head -n 1 || true)"
  [ -z "$TAR_URL" ] && TAR_URL="${RAW_BASE}/dist/hyprivos-linux-x86_64.tar.gz"
  if ! curl -fsSL -o "${TMP_DL}/hyprivos.tar.gz" "$TAR_URL" >>"$LOG_FILE" 2>&1; then
    stop_spinner
    echo ""
    echo -e "${COLOR_RED}Error: Could not download HyprivOS release archive from ${TAR_URL}${COLOR_RESET}"
    echo -e "Run inside the repository directory or upload dist/hyprivos-linux-x86_64.tar.gz to GitHub Releases."
    rm -rf "$TMP_DL"
    exit 1
  fi
  tar -xzf "${TMP_DL}/hyprivos.tar.gz" -C "${TMP_DL}" >>"$LOG_FILE" 2>&1
  if [ "$IS_UPDATE" -eq 1 ]; then
    systemctl stop hyprivos hyprivos-agent </dev/null >>"$LOG_FILE" 2>&1 || true
  fi
  install -m 0755 "${TMP_DL}/HyprivOS" "${INSTALL_DIR}/hyprivos-core"
  install -m 0755 "${TMP_DL}/hyprivos-agent" "${INSTALL_DIR}/hyprivos-agent"
  rm -rf "${INSTALL_DIR}/frontend/dist"
  cp -r "${TMP_DL}/frontend/dist" "${INSTALL_DIR}/frontend/dist"
  [ -d "${TMP_DL}/deployment" ] && cp -rf "${TMP_DL}/deployment" "${INSTALL_DIR}/"
  rm -rf "$TMP_DL"
fi

chown -R hyprivos:hyprivos "$DATA_DIR" "$INSTALL_DIR"
chown root:hyprivos /run/hyprivos
chmod 750 /run/hyprivos

stop_spinner
if [ "$IS_UPDATE" -eq 1 ]; then
  progress_bar 78 "Preserving existing accounts & configuration..."
  stop_spinner
  ADMIN_USER="$(grep '^HYPRIVOS_ADMIN_USERNAME=' "$ENV_FILE" 2>/dev/null | cut -d= -f2- || true)"
  ADMIN_USER="${ADMIN_USER:-admin}"
  ADMIN_PASS="(existing password preserved)"
else
  progress_bar 78 "Setting up administrator account..."
  stop_spinner
  ADMIN_USER="${HYPRIV_ADMIN_USER:-}"
  ADMIN_PASS="${HYPRIV_ADMIN_PASS:-}"

  if [ -z "$ADMIN_USER" ] || [ -z "$ADMIN_PASS" ]; then
    if [ -r /dev/tty ]; then
      echo ""
      echo -e "${COLOR_CYAN}--- Super Administrator Setup (Press Enter for defaults) ---${COLOR_RESET}"
      if [ -z "$ADMIN_USER" ]; then
        read -r -p "  Enter Admin Username [admin]: " INPUT_USER </dev/tty
        ADMIN_USER="${INPUT_USER:-admin}"
      fi
      while true; do
        read -r -s -p "  Enter Admin Password [admin@123]: " INPUT_PASS </dev/tty
        echo ""
        if [ -z "$INPUT_PASS" ]; then
          ADMIN_PASS="admin@123"
          break
        elif [ ${#INPUT_PASS} -lt 8 ]; then
          echo -e "  ${COLOR_RED}Password must be at least 8 characters (or press Enter for default admin@123).${COLOR_RESET}"
        else
          ADMIN_PASS="$INPUT_PASS"
          break
        fi
      done
    else
      ADMIN_USER="${ADMIN_USER:-admin}"
      ADMIN_PASS="${ADMIN_PASS:-admin@123}"
    fi
  fi

  ENC_KEY=""
  if [ -f "$ENV_FILE" ]; then
    ENC_KEY="$(grep '^HYPRIVOS_ENCRYPTION_KEY=' "$ENV_FILE" 2>/dev/null | cut -d= -f2- || true)"
  fi
  [ -z "$ENC_KEY" ] && ENC_KEY="$(openssl rand -hex 32)"

  cat > "$ENV_FILE" <<EOF
HYPRIVOS_BIND_ADDRESS=0.0.0.0:${IPV4_PORT}
HYPRIVOS_DATABASE_URL=sqlite://${DATA_DIR}/hyprivos.db?mode=rwc
HYPRIVOS_DATA_ROOT=${DATA_DIR}/users
HYPRIVOS_FRONTEND_DIR=${INSTALL_DIR}/frontend/dist
HYPRIVOS_AGENT_SOCKET=/run/hyprivos/agent.sock
HYPRIVOS_ENCRYPTION_KEY=${ENC_KEY}
HYPRIVOS_ADMIN_USERNAME=${ADMIN_USER}
HYPRIVOS_COOKIE_SECURE=false
EOF
  chmod 0640 "$ENV_FILE"
  chown root:hyprivos "$ENV_FILE"

  set -a
  source "$ENV_FILE"
  set +a
  "${INSTALL_DIR}/hyprivos-core" set-admin "$ADMIN_USER" "$ADMIN_PASS" >>"$LOG_FILE" 2>&1
  chown hyprivos:hyprivos "${DATA_DIR}/hyprivos.db"* 2>/dev/null || true
fi

progress_bar 86 "Initializing HyprivOS..."
cat > "${INSTALL_DIR}/mirror-displays.sh" <<'EOF'
#!/usr/bin/env bash
export DISPLAY="${DISPLAY:-:0}"
command -v xrandr >/dev/null 2>&1 || exit 0
CONNECTED="$(xrandr --query | awk '/ connected/{print $1}')"
[ -z "$CONNECTED" ] && exit 0
PRIMARY=""
for out in $CONNECTED; do
  case "$out" in eDP*|LVDS*|DSI*) PRIMARY="$out"; break ;; esac
done
[ -z "$PRIMARY" ] && PRIMARY="$(echo "$CONNECTED" | head -n1)"
xrandr --output "$PRIMARY" --auto --primary >/dev/null 2>&1 || true
PRIMARY_RES="$(xrandr --query | awk -v p="$PRIMARY" '$1==p {getline; while ($0 ~ /^[ \t]+/) { if ($0 ~ /\*/) { print $1; exit } if (getline <= 0) break }}')"
[ -z "$PRIMARY_RES" ] && PRIMARY_RES="$(xrandr --query | awk -v p="$PRIMARY" '$1==p {getline; print $1; exit}')"
for out in $CONNECTED; do
  if [ "$out" != "$PRIMARY" ]; then
    if [ -n "$PRIMARY_RES" ]; then
      xrandr --output "$out" --auto --same-as "$PRIMARY" --scale-from "$PRIMARY_RES" >/dev/null 2>&1 \
        || xrandr --output "$out" --auto --same-as "$PRIMARY" >/dev/null 2>&1 || true
    else
      xrandr --output "$out" --auto --same-as "$PRIMARY" >/dev/null 2>&1 || true
    fi
  fi
done
EOF
chmod 0755 "${INSTALL_DIR}/mirror-displays.sh"

cat > "${INSTALL_DIR}/kiosk-launch.sh" <<EOF
#!/usr/bin/env bash
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin"
export HOME="/root"
export XDG_RUNTIME_DIR="/run/user/0"
mkdir -p "\$XDG_RUNTIME_DIR" /var/lib/hyprivos-kiosk
xset -dpms s off s noblank || true
openbox-session &
sleep 1
${INSTALL_DIR}/mirror-displays.sh
if command -v udevadm >/dev/null 2>&1; then
  (
    udevadm monitor --udev --subsystem-match=drm 2>/dev/null | while read -r line; do
      case "\$line" in
        *change*|*add*)
          sleep 1
          ${INSTALL_DIR}/mirror-displays.sh
          ;;
      esac
    done
  ) &
fi
unclutter -idle 10 -root &
BROWSER_BIN="\$(command -v google-chrome-stable || command -v google-chrome || command -v chromium || command -v chromium-browser || echo /snap/bin/chromium)"
until curl -sf "http://127.0.0.1:${IPV4_PORT}/api/health" >/dev/null 2>&1; do sleep 1; done
${INSTALL_DIR}/mirror-displays.sh
exec "\$BROWSER_BIN" --no-sandbox --user-data-dir=/var/lib/hyprivos-kiosk --disable-dev-shm-usage --disable-gpu-sandbox --kiosk --window-position=0,0 --start-fullscreen --noerrdialogs --disable-infobars --disable-session-crashed-bubble --test-type --app="http://127.0.0.1:${IPV4_PORT}"
EOF
chmod 0755 "${INSTALL_DIR}/kiosk-launch.sh"

# Write SystemD services
cat > /etc/systemd/system/hyprivos-agent.service <<EOF
[Unit]
Description=HyprivOS Privileged System Agent
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
Group=root
Environment=HYPRIVOS_AGENT_SOCKET=/run/hyprivos/agent.sock
Environment=HYPRIVOS_DATA_ROOT=${DATA_DIR}/users
ExecStart=${INSTALL_DIR}/hyprivos-agent
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/hyprivos.service <<EOF
[Unit]
Description=HyprivOS Core Platform (IPv4 :${IPV4_PORT})
After=network-online.target hyprivos-agent.service
Requires=hyprivos-agent.service

[Service]
Type=simple
User=root
Group=root
WorkingDirectory=${INSTALL_DIR}
EnvironmentFile=${ENV_FILE}
ExecStart=${INSTALL_DIR}/hyprivos-core
Restart=always
RestartSec=3
NoNewPrivileges=false

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/hyprivos-kiosk.service <<EOF
[Unit]
Description=HyprivOS Fullscreen Desktop Kiosk Session
Conflicts=getty@tty1.service
After=network-online.target systemd-user-sessions.service hyprivos.service ssh.service getty@tty1.service
Wants=network-online.target hyprivos.service ssh.service

[Service]
Type=simple
User=root
TTYPath=/dev/tty1
StandardInput=tty
StandardOutput=journal
StandardError=journal
ExecStart=/usr/bin/xinit ${INSTALL_DIR}/kiosk-launch.sh -- :0 -nolisten tcp vt1
Restart=always
RestartSec=3

[Install]
WantedBy=graphical.target
EOF

# Install `hypriv` CLI command
cat > /usr/local/bin/hypriv <<EOF
#!/usr/bin/env bash
set -euo pipefail
ENV_FILE="${ENV_FILE}"
[ -f "\$ENV_FILE" ] && { set -a; source "\$ENV_FILE"; set +a; }

case "\${1:-help}" in
  status)
    systemctl status hyprivos hyprivos-agent hyprivos-kiosk --no-pager
    ;;
  start)
    systemctl start hyprivos-agent hyprivos
    echo "HyprivOS started."
    ;;
  stop)
    systemctl stop hyprivos hyprivos-agent
    echo "HyprivOS stopped."
    ;;
  restart)
    systemctl restart hyprivos-agent hyprivos
    echo "HyprivOS restarted."
    ;;
  logs)
    journalctl -u hyprivos -u hyprivos-agent -f
    ;;
  reset-password)
    read -r -s -p "Enter New Admin Password (min 8 chars): " NEW_PW
    echo ""
    if [ \${#NEW_PW} -lt 8 ]; then
      echo "Error: Password must be at least 8 characters."
      exit 1
    fi
    ${INSTALL_DIR}/hyprivos-core reset-password "\$NEW_PW"
    systemctl restart hyprivos
    echo "✔ Admin password reset complete."
    ;;
  mirror-displays)
    ${INSTALL_DIR}/mirror-displays.sh
    echo "✔ Mirrored connected displays."
    ;;
  enable-kiosk)
    systemctl disable getty@tty1.service 2>/dev/null || true
    systemctl set-default graphical.target
    systemctl enable --now hyprivos-kiosk.service
    echo "✔ Fullscreen OS UI enabled at boot."
    ;;
  disable-kiosk)
    systemctl disable --now hyprivos-kiosk.service 2>/dev/null || true
    systemctl enable getty@tty1.service 2>/dev/null || true
    systemctl set-default multi-user.target
    echo "✔ Console TTY restored."
    ;;
  uninstall)
    echo "Uninstalling HyprivOS..."
    systemctl stop hyprivos-kiosk hyprivos hyprivos-agent 2>/dev/null || true
    systemctl disable hyprivos-kiosk hyprivos hyprivos-agent 2>/dev/null || true
    rm -f /etc/systemd/system/hyprivos*.service
    rm -f /etc/nginx/sites-enabled/hyprivos.conf /etc/nginx/sites-available/hyprivos.conf
    systemctl set-default multi-user.target 2>/dev/null || true
    systemctl daemon-reload
    rm -rf "${INSTALL_DIR}" "${CONF_DIR}"
    rm -f /usr/local/bin/hypriv /usr/bin/hypriv
    systemctl reload nginx 2>/dev/null || true
    echo "✔ HyprivOS binaries & services removed (customer data preserved under ${DATA_DIR})."
    ;;
  *)
    echo "HyprivOS CLI Management"
    echo "  sudo hypriv status          - Check core, agent & UI kiosk status"
    echo "  sudo hypriv start|stop|restart"
    echo "  sudo hypriv logs            - Live system journal logs"
    echo "  sudo hypriv reset-password  - Reset Super Admin password"
    echo "  sudo hypriv mirror-displays - Duplicate output across all monitors"
    echo "  sudo hypriv enable-kiosk    - Auto-boot into HyprivOS UI on console"
    echo "  sudo hypriv disable-kiosk   - Restore Linux console login"
    echo "  sudo hypriv uninstall       - Uninstall HyprivOS cleanly"
    ;;
esac
EOF
chmod 0755 /usr/local/bin/hypriv
ln -sf /usr/local/bin/hypriv /usr/bin/hypriv 2>/dev/null || true

progress_bar 93 "Applying network & security settings..."
if [ "$IS_UPDATE" -eq 0 ] || [ ! -f /etc/nginx/sites-available/hyprivos.conf ]; then
  cat > /etc/nginx/sites-available/hyprivos.conf <<EOF
server {
    listen [::]:${IPV6_PORT} default_server ipv6only=on;
    server_name _;

    client_max_body_size 256M;

    location / {
        proxy_pass http://127.0.0.1:${IPV4_PORT};
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 3600s;
    }
}
EOF
  rm -f /etc/nginx/sites-enabled/default
  ln -sf /etc/nginx/sites-available/hyprivos.conf /etc/nginx/sites-enabled/hyprivos.conf
  nginx -t </dev/null >>"$LOG_FILE" 2>&1 && systemctl reload nginx </dev/null >>"$LOG_FILE" 2>&1 || true

  ufw allow 22/tcp comment 'SSH' </dev/null >>"$LOG_FILE" 2>&1 || true
  ufw allow ${IPV6_PORT}/tcp comment 'HyprivOS IPv6 Web' </dev/null >>"$LOG_FILE" 2>&1 || true
  ufw allow 443/tcp comment 'HTTPS' </dev/null >>"$LOG_FILE" 2>&1 || true
  ufw allow ${IPV4_PORT}/tcp comment 'HyprivOS IPv4 Web' </dev/null >>"$LOG_FILE" 2>&1 || true
  ufw --force enable </dev/null >>"$LOG_FILE" 2>&1 || true
fi

progress_bar 97 "Starting HyprivOS..."
systemctl daemon-reload </dev/null >>"$LOG_FILE" 2>&1
systemctl enable hyprivos-agent hyprivos </dev/null >>"$LOG_FILE" 2>&1
systemctl enable --now ssh.socket </dev/null >>"$LOG_FILE" 2>&1 || true
systemctl enable --now ssh </dev/null >>"$LOG_FILE" 2>&1 || systemctl enable --now sshd </dev/null >>"$LOG_FILE" 2>&1 || true
systemctl set-default graphical.target </dev/null >>"$LOG_FILE" 2>&1 || true
systemctl disable getty@tty1.service </dev/null >>"$LOG_FILE" 2>&1 || true
systemctl enable hyprivos-kiosk.service </dev/null >>"$LOG_FILE" 2>&1 || true
systemctl restart hyprivos-agent hyprivos </dev/null >>"$LOG_FILE" 2>&1
if [ "$IS_UPDATE" -eq 1 ]; then
  systemctl restart hyprivos-kiosk.service </dev/null >>"$LOG_FILE" 2>&1 || true
  progress_bar 100 "HyprivOS update complete!"
else
  progress_bar 100 "HyprivOS installation complete!"
fi

WAN_IPV4="$(curl -s -4 --connect-timeout 2 https://api.ipify.org 2>/dev/null || true)"
LAN_IPV4="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}' || true)"
SHOW_IPV4="${WAN_IPV4:-${LAN_IPV4:-YOUR_SERVER_IPV4}}"
WAN_IPV6="$(curl -s -6 --connect-timeout 2 https://api64.ipify.org 2>/dev/null || ip -6 addr show scope global 2>/dev/null | awk '/inet6/ && !/temporary/ {split($2,a,"/"); print a[1]; exit}' || true)"

echo ""
echo -e "${COLOR_CYAN}================================================================${COLOR_RESET}"
if [ "$IS_UPDATE" -eq 1 ]; then
  echo -e "${COLOR_GREEN}  ✔ HyprivOS Successfully Updated & Restarted!${COLOR_RESET}"
else
  echo -e "${COLOR_GREEN}  ✔ HyprivOS Successfully Installed & Running!${COLOR_RESET}"
fi
echo -e "${COLOR_CYAN}================================================================${COLOR_RESET}"
echo ""
echo -e "  ${COLOR_WHITE}Access URLs:${COLOR_RESET}"
echo -e "    IPv4 Login URL (Port ${IPV4_PORT}): ${COLOR_YELLOW}http://${SHOW_IPV4}:${IPV4_PORT}${COLOR_RESET}"
if [ -n "$WAN_IPV6" ]; then
  echo -e "    IPv6 Login URL (Port ${IPV6_PORT}):   ${COLOR_YELLOW}http://[${WAN_IPV6}]${COLOR_RESET}"
else
  echo -e "    IPv6 Login URL (Port ${IPV6_PORT}):   ${COLOR_YELLOW}http://[<YOUR_SERVER_IPV6>]${COLOR_RESET}"
fi
if [ -n "$LAN_IPV4" ] && [ "$LAN_IPV4" != "$SHOW_IPV4" ]; then
  echo -e "    LAN URL:                    ${COLOR_BLUE}http://${LAN_IPV4}:${IPV4_PORT}${COLOR_RESET}"
fi
echo ""
echo -e "  ${COLOR_WHITE}Administrator Credentials:${COLOR_RESET}"
echo -e "    Username:  ${COLOR_GREEN}${ADMIN_USER}${COLOR_RESET}"
echo -e "    Password:  ${COLOR_GREEN}${ADMIN_PASS}${COLOR_RESET}"
echo ""
echo -e "  ${COLOR_WHITE}Essential Management Commands:${COLOR_RESET}"
echo -e "    ${COLOR_CYAN}sudo hypriv status${COLOR_RESET}          - Check service status"
echo -e "    ${COLOR_CYAN}sudo hypriv restart${COLOR_RESET}         - Restart HyprivOS & agent"
echo -e "    ${COLOR_CYAN}sudo hypriv reset-password${COLOR_RESET}  - Reset Super Admin password"
echo -e "    ${COLOR_CYAN}sudo hypriv logs${COLOR_RESET}            - View live system logs"
echo -e "    ${COLOR_CYAN}sudo hypriv disable-kiosk${COLOR_RESET}   - Restore console terminal login"
echo -e "    ${COLOR_CYAN}sudo hypriv uninstall${COLOR_RESET}       - Uninstall HyprivOS cleanly"
echo ""
echo -e "  📄 Install log: ${LOG_FILE}"
echo ""

if [ "$IS_UPDATE" -eq 0 ] && [ "${HYPRIV_NO_REBOOT:-0}" != "1" ]; then
  echo -e "  ${COLOR_YELLOW}Launching HyprivOS Login Session (soft reboot — SSH stays online)...${COLOR_RESET}"
  for sec in 10 9 8 7 6 5 4 3 2 1; do
    sch="${SPIN_CHARS[$((sec % ${#SPIN_CHARS[@]}))]}"
    scol="${SPIN_COLORS[$((sec % ${#SPIN_COLORS[@]}))]}"
    printf "\r\033[2K  \033[%sm%s\033[0m  Soft rebooting to HyprivOS Login in \033[1;33m%2ds\033[0m... (Ctrl+C to skip)" "$scol" "$sch" "$sec"
    sleep 1
  done
  printf "\r\033[2K  \033[1;32m✔\033[0m  Switching to HyprivOS Login...\n"
  systemctl daemon-reload </dev/null >/dev/null 2>&1 || true
  systemctl stop getty@tty1.service </dev/null >/dev/null 2>&1 || true
  systemctl restart hyprivos-agent hyprivos </dev/null >/dev/null 2>&1 || true
  systemctl restart hyprivos-kiosk.service </dev/null >/dev/null 2>&1 || true
  chvt 1 </dev/null >/dev/null 2>&1 || true
fi

}

main "$@"
