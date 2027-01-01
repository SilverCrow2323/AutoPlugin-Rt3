# Storage transfers and UMAO! save backups

## Copy and move installed titles

Open **Apps → Installed apps and games** (the app manager). The list can be filtered by title type and storage device. Open a title to see its storage actions:

- **Copy** writes a second copy to another available memory. The original remains in place.
- **Move** uses the Vita's title-move API for installed Vita titles. It is offered only when the system exposes a supported source/destination pair.
- A copy is reported as successful only after the destination tree has the same directories, filenames, file sizes and file bytes as the source.
- The manager refuses to overwrite an existing destination and checks free space before copying.
- UMAO! link bubbles are deliberately excluded from copy/move: their small launch stub must remain on `ux0:` while the actual title stays on `uma0:`. Use UMAO!'s own full-copy/install path when you want a complete `ux0:` installation.
- Save data remains in the Vita user-save area on `ux0:`; moving the app does not silently move or delete the saves.

Loose titles and PSP files can be copied where supported, but are not offered the installed-title move operation. Some memory combinations or title types may not be movable through the system API.

## Automatic backups for UMAO! bubbles

UMAO! registers each Vita title it creates (link bubble or full ux0 install) in `ux0:data/AUTOPLUGRT/umao-saves/`. AutoPlugin Rt:3 reads that registry at startup, resolves custom `INSTALL_DIR_SAVEDATA` values from the title SFO when available, and snapshots matching folders under `ux0:user/00/savedata/` in the same store used by the existing Save Manager:

```
ux0:data/AUTOPLUGRT/saves/<TITLE_ID>/<YYYYMMDD-HHMMSS>/<TITLE_ID>/
```

A snapshot is created only when the save differs from the newest snapshot. Existing snapshots are never overwritten, and a copy is verified before it is treated as complete. If there is not enough free space or verification fails, the live save is left untouched and the error is recorded in `ux0:data/AUTOPLUGRT/saves/backup.log`.

The automatic check runs when AutoPlugin Rt:3 is opened again after a play session; it does not run as a background daemon while the game is playing. Manual backup and restore remain available from **Console → Save backups**.

The automatic pass covers:
- Vita/homebrew saves in `ux0:user/00/savedata/`, including full installs registered by UMAO! and custom `INSTALL_DIR_SAVEDATA` values.
- PSP saves in Adrenaline's `<memory>:/pspemu/PSP/SAVEDATA/`. It finds folders whose names begin with the registered PSP title ID, including games that use more than one save folder.
- PS1 Adrenaline memory cards in `<memory>:/pspemu/PSP/SAVEDATA/<DISC_ID>/` (for example `SCEVMC0.VMP`).

For Adrenaline, the scan checks `ux0:`, `uma0:`, `ur0:`, `imc0:` and `xmc0:`, because its Memory Stick location is configurable. Backups appear under `saves/PSP-<TITLE_ID>/` and `saves/PS1-<DISC_ID>/`. These Adrenaline snapshots can be copied back manually from the backup folder; the Save Manager does not yet provide a dedicated in-app restore action for them. PSP save states in `SAVESTATE` are not included; this backs up game save data and PS1 virtual memory cards.
