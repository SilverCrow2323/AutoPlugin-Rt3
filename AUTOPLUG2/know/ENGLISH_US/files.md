# Files you will meet
VPK, PKG, skprx, rePatch: what each one is for.

| File | What it is |
| --- | --- |
| .vpk | A homebrew app. It installs from here or from VitaShell |
| .pkg | The format of Sony's own games and updates |
| .skprx | A kernel plugin |
| .suprx | A plugin for the home screen, an app or a game |
| .rco | Pictures and pages that a plugin shows. Without it the plugin often shows nothing |
| boot_config.txt | Modules loaded before everything else. An error here is not skipped with L |

## Folders that change a game

- `ux0:rePatch/CODE` replaces files of a game without touching it. It needs rePatch.
- `ux0:patch/CODE` is Sony's own update.
- `ux0:addcont/CODE` holds the extra content.

:::box info Codes
Each game has a code of nine characters, such as PCSB00245. It is the name of its folder in ux0:app.
:::
