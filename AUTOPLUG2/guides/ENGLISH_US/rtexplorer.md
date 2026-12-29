# Esplora Risorse (File Explorer) 1.0 beta

## What it is for

Opens the Vita's folders from Settings, with pages in Sony's style. It is the last entry of Settings, **File Explorer**.

## How to use it

Choose *All the Memories*, or go straight to `ux0:data` or `ur0:tai`. *Show System Partitions* adds Sony's own: they can only be read.

| Button | What it does |
| --- | --- |
| X | Open |
| □ | Select: the next taps select too |
| △ | Menu: copy, cut, paste, delete, rename, details, new folder, sort |
| O | Back; with something selected, deselects |
| L / R | First and last |

## What it does not do

It opens folders and texts. For pictures, music, videos, archives and VPK use the File Manager app or VitaShell. FTP is not there. The files of games stay encrypted.

## Careful

There is no bin. `ur0:tai`, `ux0:app` and the other folders the console needs cannot be deleted, moved or renamed; what is inside them can, after a question. Nothing is written over: a second copy becomes *name (2)*. **Beta: it has passed tests on a PC only, never a console. Keep a copy of what matters.** If something goes wrong, the report is in `ur0:data/rtexplorer/log.txt`.

## Files

| File | Where |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
