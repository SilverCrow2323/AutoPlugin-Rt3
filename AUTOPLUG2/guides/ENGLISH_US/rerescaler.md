# reRescaler

> This explanation is by SPDW Factory, not by the author: the original README cannot be found.

## What it is for

This plugin replaces the original rescaler for PSVITA with a new one allowing games running at non-native resolution to get graphics improvements thanks to filtering with shaders. (Hold START 2secs Locks/Unlocks mode/bilinear mode changing, Hold L 4secs Changes current rescaling mode, Hold R 4secs Enables/Disables bilinear filtering)

Many games draw at less than 960x544 and the console enlarges the picture. This one enlarges it in another way, with filters that make it sharper or softer. Hold L for 4 seconds to change filter, R for 4 seconds for smoothing.

## How to use it

- It works for every game and app, from the next time each one starts
- It needs: ioPlus. AutoPlugin installs it too

## Watch out

If the Vita does not start, turn it on holding L: the plugins of config.txt are skipped.

## Files

| File | Section |
| --- | --- |
| ur0:tai/reRescaler.suprx | *ALL |
