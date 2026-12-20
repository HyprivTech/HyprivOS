<p align="center">
  <img src="assets/logo.png" alt="HyprivOS Logo" width="110" />
</p>

<h1 align="center">HyprivOS</h1>
<p align="center">
  <strong>Universal Linux Server Management Operating System &amp; Web Desktop</strong><br/>
  Ultra-Lightweight Rust Core (Axum + Tokio + SQLx) &amp; Responsive Svelte 5 Desktop Environment
</p>

---

## What is HyprivOS?

**HyprivOS** transforms any **Ubuntu 24.04 LTS** server, VPS, or dedicated PC into a complete, browser-accessible operating system—eliminating everyday terminal overhead while preserving bare-metal performance and strict Linux isolation.

### Why HyprivOS? (Public Benefits)
- **Complete Browser Desktop OS**: Start Menu, Taskbar Telemetry (CPU, RAM, Disk, LAN/WAN IPv4, IPv6, Wi-Fi, Battery, Date/Time), top-to-bottom Desktop Shortcuts, and automatic per-domain Website Folders right on the Desktop.
- **Ubuntu 24 Auto-Boot OS Mode + Multi-Monitor Mirroring**: Boots directly into the fullscreen HyprivOS desktop on TTY1 and automatically duplicates/mirrors any external HDMI/DP/VGA monitor plugged into your server or laptop instead of extending displays.
- **Instant Hosting & Dual-Stack IPv4 + IPv6 Networking**:
  - **Setup Wizard & Domain Manager**: Provision websites in 4 steps, auto-create `domains/<domain>/public_html`, verify A/AAAA DNS records (with editable storage-only WAN IPv4 override + static/auto IPv6 NIC control), generate dual-stack IPv4 + IPv6 Nginx vhosts, and enable **Let's Encrypt SSL**.
- **Built-in Mail Server & Full Webmail Suite**:
  - Configure mail domains with dual-stack IPv4/IPv6 MX, SPF, DKIM, and DMARC records, copyable `.env` & REST Mail API (`POST /api/mail/v1/send`), **Third-Party Outgoing SMTP Relay** (Resend, Brevo, Amazon SES, SendGrid—keeping incoming MX direct), and a full Inbox/Sent/Drafts/Trash client with rich formatting, attachments, colourful image signatures, delivery reports, and live mail logs.
- **File Manager & VS Code-Style IDE**: Color-coded format badges, `Ctrl+C`/`X`/`V`/`A`, `F2` rename, ZIP compress/extract, folder-scoped Terminal inside IDE, auto-formatting, and live syntax error diagnostics.
- **Servers, Databases, Cron, Firewall & Admin Control Center**:
  - Manage PM2 & systemd processes, PostgreSQL / MariaDB / MongoDB engines & backups, Cron schedules, UFW firewall rules, GitHub commits, Billing QR, and **Users** (user avatars, username/password management, quotas, plus Linux `root` OS password management).
- **Security First**: Argon2id password hashing, HttpOnly CSRF-protected sessions, strict per-user sandboxing, **Admin-only Floating Sudo Lock** (cache sudo once in protected server RAM), and **LAN-Only Login Recovery Terminal** (automatically hidden on public IPv4/IPv6).
- **Zero Source Exposure**: Public release ships compiled Rust binaries and pre-built frontend assets—maximum speed and clean deployment.

---

## Screenshots

### Secure Login Screen
<p align="center">
  <img src="assets/login.png" alt="HyprivOS Login Screen" width="100%" />
</p>

### Desktop OS & Live Telemetry
<p align="center">
  <img src="assets/dashboard.png" alt="HyprivOS Desktop Dashboard" width="100%" />
</p>

### About & System Overview
<p align="center">
  <img src="assets/about.png" alt="About HyprivOS" width="100%" />
</p>

---

## System Requirements

- **Operating System**: Ubuntu 24.04 LTS (`x86_64` / AMD64)
- **RAM**: Minimum 512 MB (2 GB+ recommended for databases & builds)
- **Disk Space**: Minimum 2 GB free
- **Permissions**: `root` or `sudo` access

---

## 1-Line Installation (Ubuntu 24.04 LTS)

Connect to your Ubuntu server terminal (SSH or local console) and run:

```bash
curl -sL https://raw.githubusercontent.com/HyprivTech/HyprivOS/main/install.sh | sudo bash
```

### Default Login & Setup Behavior
- During installation you will be prompted for **Admin Username** and **Admin Password**.
- **If you simply press `Enter` for both prompts**, HyprivOS sets:
  - **Username**: `admin`
  - **Password**: `admin@123`
- For non-interactive unattended installation:
  ```bash
  curl -sL https://raw.githubusercontent.com/HyprivTech/HyprivOS/main/install.sh | sudo HYPRIV_ADMIN_USER=admin HYPRIV_ADMIN_PASS="admin@123" bash
  ```

---

## Access URLs (Default Ports)

Once installation finishes, open your browser using **either**:
- **IPv4 Login URL (Port `3456`)**: `http://<YOUR-SERVER-IPV4>:3456`
- **IPv6 Login URL (Port `80`)**: `http://[<YOUR-SERVER-IPV6>]`

Both URLs, along with your configured Username and Password, are printed clearly at the end of the installer.

---

## CLI & SystemD Management Commands

Manage HyprivOS from any SSH session or local TTY terminal with the `hypriv` CLI:

```bash
sudo hypriv status           # Check HyprivOS core, agent, and UI kiosk status
sudo hypriv restart          # Restart HyprivOS & agent
sudo hypriv stop             # Stop services
sudo hypriv start            # Start services
sudo hypriv logs             # View live system logs
sudo hypriv reset-password   # Reset the Super Admin password interactively
sudo hypriv mirror-displays  # Duplicate output across all connected monitors
sudo hypriv enable-kiosk     # Boot TTY1 directly into HyprivOS UI
sudo hypriv disable-kiosk    # Restore traditional Linux console login
sudo hypriv uninstall        # Remove HyprivOS binaries and systemd services
sudo hypriv help             # Show all CLI commands
```

---

## Support HyprivOS

### Buy Me a Coffee — Fuel Future Development

If HyprivOS makes managing your Linux servers faster and easier, consider supporting independent development:

<p align="center">
  <img src="assets/upi-qr.png" alt="HyprivOS UPI Payment QR Code" width="240" />
  <br/>
  <strong>SCAN &bull; PAY &bull; SUPPORT</strong>
  <br/><br/>
  <strong>UPI ID</strong><br/>
  <code>hyprivos@nyes</code>
  <br/><br/>
  <sub>Thank you for supporting HyprivOS &bull; Powered by Hypriv Technology (www.hypriv.com)</sub>
</p>
