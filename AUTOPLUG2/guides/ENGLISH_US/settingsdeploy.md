# SettingsDeploy 1.1

## What it does

Puts the menu of VitaDeploy (by SKGleba) in the Vita's Settings, as the last entry: **VitaDeploy**.

## How to use it

- **Install HENkaku** opens the browser at jailbreak.psp2.dev
- **File Manager**, **Install a Different OS**, **App Downloader**: VitaDeploy opens and does the work
- **Miscellaneous**: SD2Vita on grw0:, formatting, internal memory card, battery, volume limit, demo mode

## 1.1

- The entries said that VitaDeploy was missing even when it was installed: Settings is not allowed to look into the folder of an app. Now the kernel looks.
- The kernel parts of VitaDeploy, by SKGleba, come with the plugin: SD2Vita on grw0:, battery, volume limit and formatting work without the app. Another firmware, App Downloader and internal memory card still open it.
- File Manager opens VitaShell. When something does not work the message has the number that the console gave.

Made and tested on a PS Vita 1000 (OLED), 3.65 Ensō. Still in development: what is new here has yet to be tried on the console. If the Vita does not start, hold L while turning it on.

## Watch out

The kernel parts of VitaDeploy, by SKGleba, come with the plugin: SD2Vita on grw0:, battery, volume limit and formatting work without the app. Another firmware, App Downloader and internal memory card still open it. Entries marked **!** can erase memories or change the firmware: they work only after you turn on *I Know What I Am Doing*, which goes off after each one. Tested and working on a PS Vita 1000 (OLED), 3.65 Ensō. If the entry is not there: check the two lines in config.txt and restart the Vita.

## Files

| Files | Section |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
