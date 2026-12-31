# Mac address spoofer

> This explanation is by SPDW Factory, not by the author: the original README cannot be found.

## What it is for

Kernel plugin for spoofing the Vita's MAC address. Do not combine with randomize-mac; keep network and router implications in mind.

The MAC address is the number a network knows the console by. If it changes, the router sees another device: filters or a fixed IP tied to the MAC have to be set again.

## How to use it

- Install it and restart the console: from then on it works by itself

## Watch out

Do not use it together with: randomize-mac.

If the Vita does not start, turn it on holding L: the plugins of config.txt are skipped.

## Files

| File | Section |
| --- | --- |
| ur0:tai/mac_address_spoofer.skprx | *KERNEL |
