# ARK-4's ef2xmc plugin

> This explanation is by SPDW Factory, not by the author: the original README cannot be found.

## What it is for

Enabling PSP Go's ef0 (Internal Memory) and redirecting it to PS Vita's xmc0:pspemu/, while leaving the original mapping of ms0 to ux0:pspemu/ intact, allowing both devices to be accessed at the same time.

Like ef2uma, but the second memory is xmc0, the Sony card when ux0 is on SD2Vita.

## How to use it

- It works only for the app that needs it, already chosen by AutoPlugin

## Watch out

If the Vita does not start, turn it on holding L: the plugins of config.txt are skipped.

## Files

| File | Section |
| --- | --- |
| ur0:tai/ef2xmc.suprx | *NPUZ01234 |
| ur0:tai/ef2xmc.suprx | *SCPS10084 |
