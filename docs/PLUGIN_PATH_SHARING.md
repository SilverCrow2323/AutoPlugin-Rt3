# Shared plugin destinations

Some catalogue records intentionally refer to the same installed filename. This is not a blanket exception for future collisions: every cross-record shared destination must be listed in `scripts/release/shared_plugin_paths.json`, and the application test suite compares the live catalogue against that allowlist.

| Destination | Records | Intended relationship |
|---|---|---|
| `quickmenureborn.suprx` | QuickMenuReborn and its Quick Menu add-ons | One host plugin serves the add-ons. The add-on records carry their own `config` payload and must not install a second copy of the host module. |
| `vitabright.skprx` | VitaBright / VitaBrightEX | Alternative builds. The standard record excludes the EX directory; the EX record uses its own `dir` source. |
| `vitacompanion.suprx`, `vitacompanion_kernel.skprx` | VitaCompanion / VitaCompanion NoSleep | Alternative builds. The standard record excludes the NoSleep directory; the NoSleep record uses its own `dir` source. |

The JSON file is the machine-readable allowlist. Tests also assert the `not_in` / `dir` metadata for the two alternative-build pairs and that Quick Menu add-ons retain their config payloads.

Do not add a path to the allowlist merely to silence a test. First establish whether the records are add-ons, mutually exclusive variants, or an accidental collision; then document and test the install/uninstall behavior.
