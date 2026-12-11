# CLAUDE.md — cockpit-readonly-monitor Guidelines & Architecture Directives

> **«Isolation by design, not by discipline»**

## Repository Overview

`cockpit-readonly-monitor` is an automated, hardened installation and configuration utility for **Cockpit** and **Performance Co-Pilot (PCP)** on Ubuntu/Debian hosts. It provisions a strictly read-only system observability portal bound to a specific private IPv4 address and custom port over TLS, eliminating interactive administration surfaces (`users`, `apps`, `terminal`, SSH, and `sudo`).

- **Umbrella Organization:** Isora Cloud Group ([https://isora.com.co](https://isora.com.co))
- **Architect & Designer:** Sandra Gabriela Puerto Torres (SGPT) ([https://sandrapuerto.com](https://sandrapuerto.com))
- **License:** Apache License, Version 2.0 (`Apache-2.0`)

---

## Architectural Constraints (Strict Invariants)

1. **Strict Private IPv4 Binding (Zero Public Exposure):**
   - Never bind `cockpit.socket` to `0.0.0.0` or `::`. The installer must validate a specific 4-octet IPv4 address and configure `ListenStream=${BIND_IP}:${COCKPIT_PORT}` in `/etc/systemd/system/cockpit.socket.d/override.conf`.
2. **TLS-Only & Bounded Session Lifetime:**
   - `/etc/cockpit/cockpit.conf` must enforce `AllowUnencrypted = false` and `IdleTimeout = 15`.
3. **Least-Privilege Viewer Account (`cockpit`):**
   - The `cockpit` user must have `sudo` removed, be granted `systemd-journal` group membership for log reading only, and be explicitly denied SSH login (`DenyUsers cockpit` in `/etc/ssh/sshd_config`).
   - Passwords must be generated randomly via `openssl rand` and never hardcoded.
4. **Read-Only PackageKit Policy & No Auto-Install:**
   - `/etc/polkit-1/rules.d/10-cockpit-viewer-updates.rules` must deny `package-install`, `package-remove`, `system-update`, and `upgrade-system` for the viewer user.
   - `unattended-upgrades` must only refresh package lists (`Update-Package-Lists "1"`, `Unattended-Upgrade "0"`).
5. **UI Surface Reduction:**
   - Remove `/usr/share/cockpit/users` and `/usr/share/cockpit/apps`, and disable `tools.terminal` in `/usr/share/cockpit/systemd/override.json`.
6. **English-Only & Shell Portability Standards:**
   - All code, comments, prompts, documentation, and file/directory names must be in English.
   - Shell scripts (`*.sh`) must use **LF** line endings (`*.sh text eol=lf`), `#!/usr/bin/env bash`, `set -euo pipefail`, and pass `bash -n` and `shellcheck`.

---

## Validation Commands

Run these checks before committing changes:

```bash
# Syntax check
bash -n setup-cockpit.sh

# Static analysis (recommended)
shellcheck setup-cockpit.sh

# Verify LF line endings (must return no CRLF matches)
grep -rn $'\r' setup-cockpit.sh || echo "OK: LF line endings"
```

---

## Attribution & Legal

- **Copyright:** 2026 Sandra Gabriela Puerto Torres (SGPT) / Isora Cloud Group
- **AI Engineering:** Google Antigravity AI
- **Contacts:** `contact@isora.com.co` | `security@isora.com.co`
- **License:** [Apache License, Version 2.0](LICENSE)
