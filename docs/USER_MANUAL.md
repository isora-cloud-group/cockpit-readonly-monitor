# User Manual & Step-by-Step Deployment — cockpit-readonly-monitor

Hardened Read-Only Cockpit + PCP Installer (`v1.0.0`)

- **Component:** `cockpit-readonly-monitor` (`setup-cockpit.sh`)
- **Version:** `1.0.0`
- **License:** `Apache-2.0`
- **Author & Architect:** Sandra Gabriela Puerto Torres (SGPT) / Isora Cloud Group
- **AI Engineering:** Google Antigravity AI
- **Contact & Support:** `contact@isora.com.co` | `security@isora.com.co`

---

## Table of Contents

1. [Prerequisites](#1-prerequisites)
2. [Step 1: Prepare the Installer](#2-step-1-prepare-the-installer)
3. [Step 2: Run the Hardened Installation](#3-step-2-run-the-hardened-installation)
4. [Step 3: Post-Installation Verification](#4-step-3-post-installation-verification)
5. [Step 4: Credential Rotation & Maintenance](#5-step-4-credential-rotation--maintenance)
6. [Troubleshooting](#6-troubleshooting)

---

## 1. Prerequisites

- **Operating System:** Ubuntu (22.04 LTS / 24.04 LTS) or Debian (11 / 12) with `apt` and `systemd`.
- **Privileges:** Root or `sudo` access on the target host.
- **Network:** A private IPv4 address (management VLAN, WireGuard, Tailscale, or internal bridge) on the host where Cockpit will listen.
- **Firewall:** Ensure your host firewall (`ufw` or `nftables`) permits inbound TCP traffic to the chosen Cockpit port only from trusted administrator IPs.

---

## 2. Step 1: Prepare the Installer

Copy `setup-cockpit.sh` to the target server (for example, into `/root/setup-cockpit.sh`) and verify its line endings and permissions:

```bash
chmod +x setup-cockpit.sh
bash -n setup-cockpit.sh
```

---

## 3. Step 2: Run the Hardened Installation

Execute the script as `root`:

```bash
sudo bash setup-cockpit.sh
```

During execution, the script will:
1. List all detected IPv4 interfaces on the host (without CIDR masks).
2. Prompt for the **private IPv4 address** (e.g., `10.255.254.3`). Any trailing `/XX` or spaces are automatically stripped.
3. Prompt for the **listening port** (press `Enter` for default `9090`, or specify `1–65535`).
4. Install `openssl`, `unattended-upgrades`, `cockpit-ws`, `cockpit-bridge`, `cockpit-system`, `cockpit-packagekit`, `cockpit-pcp`, `python3-pcp`, and `pcp`.
5. Enable `pmcd` and `pmlogger` for historical metrics.
6. Configure `unattended-upgrades` to refresh package lists without auto-installing updates.
7. Create/update the `cockpit` user with a random 20-character password, remove `sudo`, add `systemd-journal` membership, and append `DenyUsers cockpit` to `/etc/ssh/sshd_config`.
8. Deploy the read-only Polkit rule (`10-cockpit-viewer-updates.rules`) and remove the `users`, `apps`, and `terminal` Cockpit modules.
9. Bind `cockpit.socket` to `${BIND_IP}:${COCKPIT_PORT}` and restart Cockpit services.

At completion, save the printed credentials:
- **Access URL:** `https://<BIND_IP>:<COCKPIT_PORT>`
- **Username:** `cockpit`
- **Password:** `<20-char-generated-password>`

---

## 4. Step 3: Post-Installation Verification

Run the following checks on the target host to confirm the hardened posture:

```bash
# 1. Verify Cockpit listens ONLY on the configured private IP and port
ss -tlnp | grep cockpit

# 2. Verify PCP services are active
systemctl is-active pmcd pmlogger cockpit.socket

# 3. Verify 'cockpit' user has no sudo and cannot log in over SSH
groups cockpit
grep -E "^DenyUsers" /etc/ssh/sshd_config

# 4. Verify Polkit rule and Cockpit config exist
cat /etc/cockpit/cockpit.conf
ls -la /etc/polkit-1/rules.d/10-cockpit-viewer-updates.rules
```

Open `https://<BIND_IP>:<COCKPIT_PORT>` in a browser, accept the self-signed TLS certificate (or install an internal CA certificate under `/etc/cockpit/ws-certs.d/`), and log in as `cockpit`. Confirm that **Accounts**, **Applications**, and **Terminal** are absent from the sidebar and that software updates can be viewed but not installed.

---

## 5. Step 4: Credential Rotation & Maintenance

- **Rotate the viewer password:**
  ```bash
  sudo passwd cockpit
  ```
- **Replace the self-signed TLS certificate:**
  Place a combined `.cert` (certificate chain + private key) in `/etc/cockpit/ws-certs.d/` with `0600` permissions owned by `root:cockpit-ws` (or `root:root`), then restart Cockpit:
  ```bash
  sudo systemctl restart cockpit.socket cockpit.service
  ```
- **Re-applying after Cockpit package upgrades:**
  If an `apt upgrade` restores `/usr/share/cockpit/users`, `/usr/share/cockpit/apps`, or overwrites `/usr/share/cockpit/systemd/override.json`, re-run `sudo bash setup-cockpit.sh` (it is safe to re-run and will rotate the `cockpit` password).

---

## 6. Troubleshooting

| Symptom | Probable Cause | Solution |
| :--- | :--- | :--- |
| `Error: Run this script with sudo` | Script invoked as an unprivileged user. | Run `sudo bash setup-cockpit.sh`. |
| Cannot reach `https://<BIND_IP>:<PORT>` | Host firewall (`ufw`/`nftables`) blocks the port, or wrong private IP selected. | Allow the port from trusted admin IPs and verify `ss -tlnp` shows `<BIND_IP>:<PORT>`. |
| `cockpit.socket` fails on boot | Network interface not yet assigned `<BIND_IP>` when socket starts. | Verify `FreeBind=yes` is present in `/etc/systemd/system/cockpit.socket.d/override.conf`. |
| Historical graphs are empty | `pmcd` or `pmlogger` failed to start or just started. | Check `systemctl status pmcd pmlogger` and wait 1–2 minutes for initial PCP samples. |
| Terminal or Accounts reappeared | `cockpit-system` or `cockpit-ws` was upgraded via `apt`. | Re-run `sudo bash setup-cockpit.sh` or remove `/usr/share/cockpit/users` and `/usr/share/cockpit/apps`. |
