# Build Boot 1.0

## What it does

Hold **X** while the Vita starts. A menu asks what to start from; only the memories that are in the console are listed.

| Menu | |
| --- | --- |
| Start from SD2Vita | SD2Vita becomes ux0:, the Sony card uma0: |
| Start from the Sony memory card | The card becomes ux0:, SD2Vita uma0: |
| Start from the internal memory | The internal memory becomes ux0: |
| Restart in Recovery | PS Vita Recovery Menu if installed, else how to open Sony's |
| Restart in Zeppelin | Opens Tai Zeppelin 1.2 |
| Restart, Turn off |  |

## How to use it

**X** chooses for this start only, **Square** from now on, **Circle** starts as usual. Without an answer it goes on after 30 seconds.

## Watch out

It mounts nothing itself: it writes the settings of StorageMgr, which has to come after it in config.txt, or of YAMT (one more restart). Bubbles of apps that are on the other memory stay in sight but do not open. A game card in the slot looks like an SD2Vita. No menu on PlayStation TV. Not yet tried on a console: keep a copy of config.txt, and hold **L** if the Vita does not start.

## Files

| Files | Section |
| --- | --- |
| ur0:tai/buildboot.skprx | *KERNEL |
