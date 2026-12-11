<div align="center">

# cockpit-readonly-monitor · Hardened System Observability Portal
### Automated Read-Only Cockpit + PCP Installer for Ubuntu/Debian (`v1.0.0`)

[![Umbrella Organization](https://img.shields.io/badge/Umbrella%20Org-Isora%20Cloud%20Group-0ea5e9?style=for-the-badge&logo=cloud&logoColor=white)](https://isora.com.co)
[![Architect & Designer](https://img.shields.io/badge/Architect%20%26%20Designer-Sandra%20Gabriela%20Puerto%20Torres%20(SGPT)-f59e0b?style=for-the-badge&logo=shield&logoColor=white)](https://www.linkedin.com/in/sandra-puerto/)
[![Implementation](https://img.shields.io/badge/Implementation-Google%20Antigravity%20AI-6366f1?style=for-the-badge&logo=google&logoColor=white)](#6-attribution--license)
[![Security](https://img.shields.io/badge/Security-Hardened%20Baseline-10b981?style=for-the-badge)](SECURITY.md)
[![License](https://img.shields.io/badge/License-Apache--2.0-blue.svg?style=for-the-badge)](LICENSE)

> **«Isolation by design, not by discipline»**
>
> 📖 **[User Manual & Step-by-Step Deployment](docs/USER_MANUAL.md)** · 🔒 **[Security Policy](SECURITY.md)** · 📋 **[Changelog](CHANGELOG.md)**

</div>

---

## 1. Overview

`cockpit-readonly-monitor` provisions a **read-only**, **TLS-only** web observability dashboard on Ubuntu and Debian servers using **Cockpit** and **Performance Co-Pilot (PCP)**. It is designed for operators and monitoring teams who need real-time and historical host telemetry (CPU, memory, disk, network, systemd services, journal logs, and pending package updates) without exposing interactive shell, SSH, or administrative modification capabilities.

---

## 2. Security & Architectural Invariants

- **Zero Public Binding:** `setup-cockpit.sh` detects local IPv4 interfaces and requires an explicit private IPv4 address and custom port, configuring `systemd` socket overrides (`FreeBind=yes`) rather than binding to `0.0.0.0`.
- **TLS-Only & Idle Timeout:** `/etc/cockpit/cockpit.conf` enforces `AllowUnencrypted = false` and `IdleTimeout = 15` minutes.
- **Unprivileged Viewer Identity:** Creates a dedicated `cockpit` user with a 20-character random password (`openssl rand`), removes `sudo` membership, grants `systemd-journal` read access, and blocks SSH login via `DenyUsers cockpit` in `/etc/ssh/sshd_config`.
- **Read-Only PackageKit & APT Lists:** Configures Polkit (`10-cockpit-viewer-updates.rules`) to permit update inspection while blocking install, remove, system-update, and upgrade actions. `unattended-upgrades` refreshes package lists without auto-installing updates.
- **UI Attack Surface Reduction:** Removes `/usr/share/cockpit/users` and `/usr/share/cockpit/apps`, and disables `tools.terminal` via `/usr/share/cockpit/systemd/override.json`.

> [!WARNING]
> **Network Boundary Requirement:** Always bind Cockpit to a private management, VPN, or WireGuard/Tailscale IPv4 address. Do not bind to a public interface or expose the Cockpit port directly to the internet.

---

## 3. Hardening Controls Matrix

| Control Area | Applied Configuration | Target Path / Service |
| :--- | :--- | :--- |
| **Socket Binding** | Private IPv4 + custom port (`FreeBind=yes`) | `/etc/systemd/system/cockpit.socket.d/override.conf` |
| **Transport & Session** | `AllowUnencrypted = false`, `IdleTimeout = 15` | `/etc/cockpit/cockpit.conf` |
| **Viewer Account** | `cockpit` user, no `sudo`, `systemd-journal` group | `/etc/passwd`, `/etc/group` |
| **SSH Restriction** | `DenyUsers cockpit` | `/etc/ssh/sshd_config` |
| **PackageKit Policy** | Denies install, remove, system-update, upgrade | `/etc/polkit-1/rules.d/10-cockpit-viewer-updates.rules` |
| **APT Updates** | `Update-Package-Lists "1"`, `Unattended-Upgrade "0"` | `/etc/apt/apt.conf.d/20auto-upgrades` |
| **Historical Metrics** | Enables `pmcd` and `pmlogger` | `pcp` (`systemd`) |
| **UI Modules** | Removes `users`, `apps`, and `terminal` | `/usr/share/cockpit/` |

---

## 4. Architecture Diagram

```mermaid
flowchart TD
    Admin["Operator Browser (HTTPS)"] -->|"Private IPv4 : Custom Port"| Socket["systemd cockpit.socket"]
    Socket -->|"TLS Only (AllowUnencrypted=false)"| Cockpit["cockpit-ws / cockpit-bridge"]
    Cockpit -->|"Authenticates as 'cockpit' (No sudo, No SSH)"| Modules["Allowed Read-Only Modules"]
    Modules -->|"pmcd / pmlogger"| PCP["PCP Historical Metrics"]
    Modules -->|"systemd-journal group"| Journal["Systemd Journal Logs"]
    Modules -->|"Polkit Read-Only Rule"| PK["PackageKit (List Updates Only)"]
```

---

## 5. Quick Start

1. Transfer `setup-cockpit.sh` to the target Ubuntu/Debian host and set executable permissions:

```bash
chmod +x setup-cockpit.sh
```

2. Run the installer with `sudo` and follow the interactive prompts for the private IPv4 address and port (default `9090`):

```bash
sudo bash setup-cockpit.sh
```

3. Record the generated `https://<BIND_IP>:<COCKPIT_PORT>` URL, username (`cockpit`), and 20-character password printed at the end of execution.

For full verification, firewall pairing, and troubleshooting steps, see the [User Manual](docs/USER_MANUAL.md).

---

## 6. Attribution & License

- **Umbrella Organization:** [Isora Cloud Group](https://isora.com.co)
- **Architect & Designer:** [Sandra Gabriela Puerto Torres (SGPT)](https://sandrapuerto.com)
- **AI Engineering:** Google Antigravity AI
- **License:** [Apache License, Version 2.0](LICENSE)
