# AutoPlugin2 v2.22.0-beta.1 — Vita Plugin Center

**Beta preview.** This release contains the redesigned Vita Plugin Center and the expanded plugin catalogue. It has not yet been validated on physical PS Vita / PlayStation TV hardware.

## Vita Plugin Center

- Compact three-line plugin cards: number, category-coloured puzzle icon, prominent name, smaller version, category, author, short description and component installation states.
- Larger text and stronger visual hierarchy while retaining a compact list.
- Coloured category tabs and category-specific puzzle-piece shapes.
- **L / R** switches categories, **□** selects or deselects a plugin, **START** opens batch actions, **SELECT** opens search.
- Batch install/reinstall and uninstall; statuses distinguish complete, partial and missing components.
- AutoBoot and BootSound are grouped under **BOOT**. QuickMenu, reVita, PSVshell, VitaCheat, VitaShade, VitaFlux, VitaGrafix, vita-memio, PSP2XMB and related overlays are grouped under **OVERLAY MENU**.

## Catalogue additions

CPU Tweaks 2.0.1, coldboot 1.0.0, VitaSaver 1.0, VitaShade 0.5.1, vita-memio 1.6.0, VitaCompanion 1.13, VitaStream 2.5, PSP2XMB 0.3.4, PadUnlock 1.0.2, Start Screen Music 1.1.5, UnityTweaks 1.0, VitaFlux Night Light 0.0.5 and Bluetooth Turbo 0.2.0. Bluetooth Turbo's AAC, aptX and LDAC codec modules are separate optional entries and require the base plugin first.

The hub now checks for missing plugin files, downloads the required binaries or archives, validates the extracted components and only then proceeds with installation. New guides describe dependencies, installation paths and known conflicts.

## Compatibility and cautions

- **PSP2XMB 0.3.4:** the author's release test documents PS Vita 2000 / firmware 3.65 Ensō. PS Vita 1000 OLED compatibility is not established by that test.
- **VitaStream 2.5:** the release fixes the USB handoff issue; its documented hardware validation does not establish a test on every firmware/model.
- **Bluetooth Turbo 0.2.0:** firmware 3.60–3.74 is declared by the author, but the documented hardware test is on one PS Vita 1000 at 3.60. AAC, aptX and LDAC are optional encoder add-ons; aptX HD and LDAC Adaptive are experimental.
- **VitaFlux:** requires QuickMenuReborn 2.5 and must not be combined with VitaBright or other colour-matrix filters. On OLED Vita 1000 use Dim rather than Night Backlight.
- **vita-memio:** do not combine it with Vita Turbo Storage.
- **VitaCompanion and FTP Everywhere:** both use TCP port 1337; the installer blocks their simultaneous installation.
- **CPU Tweaks:** ships with a cautious enable = once INI profile. Verify stability before making it permanent.

A catalogue entry is not a guarantee that a plugin works with every plugin combination, storage setup, firmware or hardware revision. Back up ur0:tai/config.txt and plugin data before experimenting.

## Installation

Install the VPK with VitaShell. Back up the current taiHEN configuration first. The installer does not automatically remove old plugin files or migrate user settings.

## Validation

The release workflow verifies the VPK archive structure, required application files and SHA-256 checksum. This confirms package integrity only; it does not replace testing boot, controls, installation and removal on a real PS Vita or PS TV.

The upstream AutoPlugin2 application updater remains disabled for this fork to prevent the original app package overwriting the fork. The plugin catalogue continues to use this repository.
