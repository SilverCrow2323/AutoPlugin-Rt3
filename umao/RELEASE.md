<p align="center"><img src="https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/umao/docs/logo/umao.png" alt="UMAO!" width="560"></p>

**The games on `uma0:` finally start, without swapping memories.** PS Vita games, homebrew, PSP and PS1, all from one app.

- Download `UMAO.vpk` from [GitHub Releases](https://github.com/SilverCrow2323/AutoPlugin-Rt3/releases/latest), install it with VitaShell and open it
- X starts a game. If it needs a bubble, the app makes it: a few MB on `ux0:`, the game stays on `uma0:`
- The first time, say yes to the plugin. When a game has started: START > Install the plugin for good
- PSP and PS1 need Adrenaline and AdrBubbleBooter

**1.2**: maintenance release. Hardens UMA0 direct-read probing and concurrent diagnostics, fixes memory cleanup on failed engine allocations, bounds path and UI formatting, and builds the VPK and both Vita binaries from pinned toolchain inputs. The bridge embedded in the VPK is checked against the freshly built bridge; AutoPlugin resources are synchronized from the same successful CI artifact.

The hardware note above refers to the earlier 1.1 validation on one PS Vita 1000, 3.65 Ensō. Version 1.2 has not yet been retested on a physical Vita; its current evidence is the pinned VitaSDK build, portable tests and virtual-drive stress test in CI. The earlier test started homebrew and encrypted games up to 4 GB, but did not cover every game. If one stops: START > Encrypted games, Method B. Do not delete the bubbles from the LiveArea if you care for the saves.

[Guide and sources](https://github.com/SilverCrow2323/AutoPlugin-Rt3/tree/master/umao)
