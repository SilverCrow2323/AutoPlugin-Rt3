# Tai Zeppelin 3.0

## What it does

A menu that opens before the other plugins, and a log of what loads at every start.

## How to use it

Hold Square (graphics) or R + Square (text) while the Vita starts to open it. From the menu you can start without plugins, leave out one plugin, turn it off in config.txt, choose what goes on ux0: for that start, read the last logs, restart or turn off.

If a plugin stops the start, the next time the menu opens by itself and after 20 seconds goes on without that plugin. In the app the logs are in Config & boot > Tai Zeppelin.

## 3.0

- The menu has sections: Start, Diagnosis, Plugins, config.txt and boot_config.txt, Files, Memory and SD, Options.
- For every problem it says what is wrong, why it happened and what the repair does: missing file, plugin that is needed and is off, wrong order, conflict, other firmware, plugin new since the last good start.
- It knows what AutoPlugin knows: names, descriptions, conflicts with their reason, order. AutoPlugin writes it at every opening.
- It opens by itself after a start that a plugin stopped, that stayed on a still screen, that never finished twice, or that had new errors.
- If nobody answers it repairs config.txt where it is safe, and a plugin that stopped two starts goes off. Always with a copy. Options turns this off.
- Triangle on a plugin moves it: up and down take it along. The same in AutoPlugin, in the plugin manager.
- Square opens config.txt, Triangle boot_config.txt, and they can be edited line by line. In boot_config.txt the lines of the system are locked.
- After every good start a copy of config.txt is kept: one row puts it back, another undoes the last change.
- Find the plugin that gives trouble: half of the plugins at every start, until it has a name.
- File manager before the plugins load: copy, move, rename, delete, new folder, read a text. Left and right skip a page in every list.
- Memory and SD does what EmergencyMount did: the memories as a USB drive on the PC. It also checks an SD card that the Vita wants to format, and can keep it as ux0: at every start.

Made and tested on a PS Vita 1000 (OLED), 3.65 Enso. Still in development: what is new here has yet to be tried on the console. If the Vita does not start, hold L while turning it on.

## Watch out

Tried on a PS Vita 1000, 3.65 Enso. It sees only the plugins of config.txt that come after it, not those of boot_config.txt. L skips it too. On PlayStation TV there is no menu: it only leaves out the plugin that stopped the last start.

If the Vita does not start, turn it on holding L: the plugins in config.txt are skipped.

## Files

| Files | Section |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
