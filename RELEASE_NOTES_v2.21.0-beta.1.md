# AutoPlugin2 v2.21.0-beta.1 — Vita Plugin Center

**Preview release.** This package is built from the `feature/brewology-plugin-integration` work promoted to `master`. It has not yet been validated on physical PS Vita / PlayStation TV hardware.

## What's included

- Replaced the separate Vita plugin installer entry with **Vita Plugin Center**.
- Plugin catalogue cards with numbering, icon, name, version, category, author, install status, companion-app badge and guide badge.
- Multi-selection for sequential install/reinstall and uninstall operations.
- Detailed plugin sheets with descriptions, taiHEN destinations, companion files, README and available screenshots.
- Animated guide overlay (`[Guide] Plugin name`) with Markdown text, tables, code blocks and local images.
- Initial guides for Quick Menu Plus, QuickMenuReborn, PSVshellPlus, VitaBright, VitaGrafix, 0syscall6, rePatch and NoPowerLimits.
- Companion-app confirmation: install plugin + app, plugin only, or cancel.
- Safer QuickMenuReborn add-on path handling so add-ons do not erase the host menu folder.
- Brewology-based plugin catalogue updates and expanded categories.

## Installation

Install the VPK with VitaShell. Back up `ur0:tai/config.txt` and existing plugin data before testing. The package does not automatically migrate or remove existing plugin configurations.

## Validation

The release workflow verifies the VPK ZIP structure and required application files and publishes a SHA-256 checksum. This is a package-integrity check, not a substitute for testing boot, controls, plugin installation and uninstallation on real hardware.

## Known limitations

- Guide coverage is currently limited to the eight included manuals; more can be added under `AUTOPLUG2/guides/`.
- External README retrieval and screenshots depend on network availability.
- The original AutoPlugin2 updater service is disabled for this fork so it cannot overwrite the fork with an upstream ONElua package. Plugin catalogue updates continue to use this repository.