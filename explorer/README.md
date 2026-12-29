<h1 align="center"><img src="../docs/logo/rtexplorer.png" alt="Esplora Risorse" width="640"></h1>

The last entry of the PS Vita's Settings, with its name in each of the console's languages: *Esplora Risorse*, *File Explorer*, *Datei-Explorer*... It opens [File Manager](https://github.com/WolffsRoom/FileManager) by WolffsRoom, or VitaShell. If File Manager is not installed, AutoPlugin Rt:3 downloads it. **Version 1.1 beta, not tried on a console yet.**

## How it works

One small plugin for the Settings app, with hooks on its imports, as HENkaku, VitaDeploy and SettingsDeploy have. The pages that 1.0 drew by itself inside Settings are gone: they stopped it on the first console that tried them.

Log: `ur0:data/rtexplorer/log.txt`.

## Build

```sh
export VITASDK=/path/to/vitasdk
cmake -S . -B build && cmake --build build
python3 tests/test_explorer.py
python3 tests/run_arm.py build      # unicorn
```

GPL-3.0. The rest of the repository keeps its own licences.

---

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="../docs/logo/spdw-factory-rtexplorer-dark.png"><img src="../docs/logo/spdw-factory-rtexplorer-light.png" alt="SPDW Factory" width="220"></picture></p>
