# Tai Zeppelin 2.0

## What it does

A menu that opens before the other plugins, and a log of what loads at every start.

## How to use it

Hold Square (graphics) or R + Square (text) while the Vita starts to open it. From the menu you can start without plugins, leave out one plugin, turn it off in config.txt, choose what goes on ux0: for that start, read the last logs, restart or turn off.

If a plugin stops the start, the next time the menu opens by itself and after 20 seconds goes on without that plugin. In the app the logs are in Config & boot > Tai Zeppelin.

## 2.0

- Hold Square for the graphic menu or R + Square for the text one while the Vita starts. In Options, or in AutoPlugin, choose other buttons or turn one of the two off.
- File manager before the plugins load: copy, move, rename, delete, new folder, read a text. Left and right skip a page in every list.
- Memory and SD does what EmergencyMount did: the memories as a USB drive on the PC. It also checks an SD card that the Vita wants to format, and can keep it as ux0: at every start.
- The report of every start, TAI ZEPPELIN FRONTBERICHT, has day and hour, a number, the hour to the second and the path of each plugin, and the reason under those that failed.
- It looks for plugins that should not be together. henkaku can no longer be turned off by mistake.

Made and tested on a PS Vita 1000 (OLED), 3.65 Enso. Still in development: what is new here has yet to be tried on the console. If the Vita does not start, hold L while turning it on.

## Watch out

Tried on a PS Vita 1000, 3.65 Enso. It sees only the plugins of config.txt that come after it, not those of boot_config.txt. L skips it too. On PlayStation TV there is no menu: it only leaves out the plugin that stopped the last start.

If the Vita does not start, turn it on holding L: the plugins in config.txt are skipped.

## Files

| Files | Section |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
