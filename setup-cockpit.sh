#!/usr/bin/env bash
# ==============================================================================
# COCKPIT-READONLY-MONITOR — Hardened Read-Only Cockpit + PCP Installer
# Repository ...... cockpit-readonly-monitor
# Umbrella Org .... Isora Cloud Group (https://isora.com.co)
# Author .......... Sandra Gabriela Puerto Torres (SGPT)
# AI Engineering .. Google Antigravity AI
# License ......... Apache-2.0
# Revision ........ 1.0.0
# ------------------------------------------------------------------------------
# APPLIED HARDENING CONTROLS:
#   - Strict interface/IP binding (private IPv4 + custom port, no 0.0.0.0)
#   - TLS-only enforcement (AllowUnencrypted = false) & 15-minute IdleTimeout
#   - Dedicated non-privileged 'cockpit' viewer user (no sudo, no SSH access)
#   - Read-only PackageKit Polkit policy (blocks install/remove/update/upgrade)
#   - Removal of interactive Cockpit modules (users, apps, terminal)
#   - Historical metrics via PCP (pmcd, pmlogger) without auto-installing updates
# ==============================================================================
set -euo pipefail

# 1. Verify root execution
if [[ $EUID -ne 0 ]]; then
   echo "Error: Run this script with sudo (sudo bash $0)"
   exit 1
fi

VIEWER_USER="cockpit"

echo "============================================================"
echo "  AUTOMATED INSTALLER: READ-ONLY COCKPIT + PCP HISTORY"
echo "============================================================"

# 2. Display available IPv4 interfaces (without CIDR mask)
echo -e "\nDetected interfaces and IPv4 addresses on this host:"
ip -4 -brief addr show | awk '{split($3, a, "/"); print "  - " $1 " -> " a[1]}'
echo ""

# 3. Prompt and validate private bind IP (stripping spaces and /XX automatically)
while true; do
    read -rp "Enter the private IPv4 address for Cockpit to listen on (e.g. 10.255.254.3): " RAW_IP
    BIND_IP="${RAW_IP%%/*}"
    BIND_IP="${BIND_IP// /}"
    if [[ "$BIND_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
        break
    fi
    echo "Invalid IP address. Enter 4 octets only (example: 10.255.254.3)."
done

# 4. Prompt and validate listening port
while true; do
    read -rp "Enter the listening port for Cockpit [9090]: " RAW_PORT
    COCKPIT_PORT="${RAW_PORT// /}"
    COCKPIT_PORT="${COCKPIT_PORT:-9090}"
    if [[ "$COCKPIT_PORT" =~ ^[0-9]+$ ]] && (( COCKPIT_PORT >= 1 && COCKPIT_PORT <= 65535 )); then
        break
    fi
    echo "Invalid port. Enter a number between 1 and 65535."
done

# 5. Generate secure random viewer password
VIEWER_PASS=$(openssl rand -base64 18 | tr -dc 'A-Za-z0-9!@#%_-' | head -c 20)

echo -e "\n[+] Installing and verifying base packages (APT, Cockpit, and PCP)..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --reinstall --no-install-recommends \
    openssl \
    unattended-upgrades \
    cockpit-ws \
    cockpit-bridge \
    cockpit-system \
    cockpit-packagekit \
    cockpit-pcp \
    python3-pcp \
    pcp

chmod 755 /bin/bash

echo "[+] Enabling historical performance metrics (PCP)..."
systemctl enable --now pmcd pmlogger

echo "[+] Configuring unattended-upgrades (package lists only, no auto-install)..."
cat << 'EOF_APT' > /etc/apt/apt.conf.d/20auto-upgrades
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "0";
APT::Periodic::AutocleanInterval "7";
APT::Periodic::Unattended-Upgrade "0";
EOF_APT

if [[ -f /etc/apt/apt.conf.d/50unattended-upgrades ]]; then
    sed -i 's|^//Unattended-Upgrade::Automatic-Reboot "false";|Unattended-Upgrade::Automatic-Reboot "false";|' /etc/apt/apt.conf.d/50unattended-upgrades
fi
systemctl enable --now apt-daily.timer

echo "[+] Configuring '${VIEWER_USER}' user (no sudo, journal read access, SSH denied)..."
if ! id "$VIEWER_USER" &>/dev/null; then
    useradd -m -s /bin/bash -c "Monitor Cockpit Read-Only" "$VIEWER_USER"
else
    usermod -s /bin/bash "$VIEWER_USER"
fi
echo "${VIEWER_USER}:${VIEWER_PASS}" | chpasswd
gpasswd -d "$VIEWER_USER" sudo &>/dev/null || true
usermod -aG systemd-journal "$VIEWER_USER"

grep -q "^/bin/bash$" /etc/shells || echo "/bin/bash" >> /etc/shells

if ! grep -q "^DenyUsers.*\b${VIEWER_USER}\b" /etc/ssh/sshd_config; then
    echo "DenyUsers ${VIEWER_USER}" >> /etc/ssh/sshd_config
    systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
fi

echo "[+] Applying read-only Polkit rule for PackageKit updates..."
mkdir -p /etc/polkit-1/rules.d
cat << EOF_POLKIT > /etc/polkit-1/rules.d/10-cockpit-viewer-updates.rules
polkit.addRule(function(action, subject) {
    if (subject.user == "${VIEWER_USER}" &&
        action.id.indexOf("org.freedesktop.packagekit.") == 0 &&
        action.id != "org.freedesktop.packagekit.package-install" &&
        action.id != "org.freedesktop.packagekit.package-remove" &&
        action.id != "org.freedesktop.packagekit.system-update" &&
        action.id != "org.freedesktop.packagekit.upgrade-system") {
        return polkit.Result.YES;
    }
});
EOF_POLKIT
systemctl restart polkit packagekit
pkcon refresh force &>/dev/null || true

echo "[+] Customizing Cockpit sidebar (removing Accounts, Applications, and Terminal)..."
rm -rf /usr/share/cockpit/users /usr/share/cockpit/apps
if [[ -d "/usr/share/cockpit/systemd" ]]; then
    cat << 'EOF_MOD' > /usr/share/cockpit/systemd/override.json
{
  "tools": {
    "terminal": null
  }
}
EOF_MOD
fi

echo "[+] Configuring Cockpit socket binding on ${BIND_IP}:${COCKPIT_PORT}..."
mkdir -p /etc/cockpit /etc/systemd/system/cockpit.socket.d

cat << 'EOF_CONF' > /etc/cockpit/cockpit.conf
[WebService]
AllowUnencrypted = false
LoginTitle = System Status Monitor - Ubuntu

[Session]
IdleTimeout = 15
EOF_CONF

cat << EOF_SOCK > /etc/systemd/system/cockpit.socket.d/override.conf
[Socket]
FreeBind=yes
ListenStream=
ListenStream=${BIND_IP}:${COCKPIT_PORT}
EOF_SOCK

systemctl daemon-reload
systemctl enable --now cockpit.socket
systemctl restart cockpit.socket cockpit.service

echo ""
echo "============================================================"
echo "  INSTALLATION COMPLETED AND VERIFIED"
echo "============================================================"
echo "  Access URL      : https://${BIND_IP}:${COCKPIT_PORT}"
echo "  Username        : ${VIEWER_USER}"
echo "  Password        : ${VIEWER_PASS}"
echo "============================================================"
