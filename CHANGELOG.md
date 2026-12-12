# Changelog

All notable changes to `cockpit-readonly-monitor` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.0.2] - 2026-12-11

### Fixed
- Added `python3-pcp` to `setup-cockpit.sh` so modern `cockpit-bridge` (>= 326/360, where `cockpit-pcp` was merged into `cockpit-bridge` with `Suggests: python3-pcp`) can read PCP metrics and `pmlogger` archives.

---

## [1.0.1] - 2026-12-11

### Fixed
- Added missing `cockpit-pcp` package to `setup-cockpit.sh` so Cockpit historical metrics integrate with `pmcd` and `pmlogger` under `--no-install-recommends`.

---

## [1.0.0] - 2026-12-11

### Added
- Initial hardened release of `setup-cockpit.sh` for Ubuntu/Debian hosts.
- Interactive private IPv4 and custom port validation with `systemd` socket override (`FreeBind=yes`).
- TLS-only enforcement (`AllowUnencrypted = false`) and 15-minute `IdleTimeout` in `/etc/cockpit/cockpit.conf`.
- Dedicated unprivileged `cockpit` viewer account with `systemd-journal` read access, `sudo` removal, and SSH `DenyUsers` enforcement.
- Polkit rule (`10-cockpit-viewer-updates.rules`) restricting PackageKit to read-only update inspection.
- Performance Co-Pilot (`pmcd` and `pmlogger`) integration for historical metrics retention.
- `unattended-upgrades` configuration for package list refreshes without automatic package installation.
- Removal of interactive Cockpit UI modules (`users`, `apps`, and `terminal`).
- Full ICG governance documentation (`README.md`, `docs/USER_MANUAL.md`, `CLAUDE.md`, `.cursorrules`, `SECURITY.md`, `LICENSE`).
