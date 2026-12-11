# Security Policy

- **Repository:** `cockpit-readonly-monitor`
- **Security Operations:** `security@isora.com.co`
- **General Contact:** `contact@isora.com.co`
- **Revision:** `1.0.0`
- **Status:** Active

---

## 1. Supported Versions

| Version | Supported |
| :--- | :---: |
| `1.0.x` | :white_check_mark: |
| `< 1.0.0` | :x: |

---

## 2. Reporting a Vulnerability

**Do not report security vulnerabilities through public GitHub issues, discussions, or pull requests.**

Please send vulnerability reports directly to **`security@isora.com.co`** with:
- A clear description of the issue and affected component or file (`setup-cockpit.sh`, Polkit rules, systemd override, etc.).
- Steps to reproduce or proof-of-concept details.
- Target OS distribution and Cockpit/PCP package versions.

---

## 3. Response Timeline

Response targets are voluntary, non-binding goals provided without a commercial SLA:
- **Initial acknowledgment:** within 72 hours.
- **Triage and severity assessment:** within 7 business days.
- **Fix or mitigation guidance:** prioritized based on severity and operational impact.

---

## 4. Operational Security Guidelines

- **Private Network Exposure Only:** Always bind Cockpit to a private management, VPN, or WireGuard/Tailscale IPv4 address. Never expose the Cockpit port directly to the public internet.
- **Credential Handling:** The generated `cockpit` viewer password is printed once at installation time. Store it in an encrypted secrets manager and rotate it periodically via `passwd cockpit`.
- **Self-Signed TLS Certificate:** Cockpit generates a self-signed certificate by default (`/etc/cockpit/ws-certs.d/`). In production management networks, replace it with an internal CA-signed certificate.
- **Host Firewall:** Pair the systemd socket binding with host firewall rules (`ufw` or `nftables`) allowing access to the Cockpit port only from trusted administrator subnets.
