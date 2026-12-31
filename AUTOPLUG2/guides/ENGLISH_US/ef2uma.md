# ARK-4's ef2uma plugin

> This explanation is by SPDW Factory, not by the author: the original README cannot be found.

## What it is for

Enabling PSP Go's ef0 (Internal Memory) and redirecting it to PS Vita's uma0:pspemu/, while leaving the original mapping of ms0 to ux0:pspemu/ intact, allowing both devices to be accessed at the same time.

With Adrenaline and ARK-4 you can keep PSP games on two memories at once: ux0 stays as it is, and uma0 appears as the internal memory of a PSP Go.

## How to use it

- It works only for the app that needs it, already chosen by AutoPlugin

## Watch out

If the Vita does not start, turn it on holding L: the plugins of config.txt are skipped.

## Files

| File | Section |
| --- | --- |
| ur0:tai/ef2uma.suprx | *NPUZ01234 |
| ur0:tai/ef2uma.suprx | *SCPS10084 |
