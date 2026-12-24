# How config.txt works
Sections, lines, order: what taiHEN reads at each start.

The file is `ur0:tai/config.txt`. If `ux0:tai/config.txt` exists, taiHEN reads that one and ignores the other.

A line that begins with `*` opens a section. The plugins below it load only there.

| Section | When its plugins load |
| --- | --- |
| *KERNEL | At start, for the whole system. For .skprx files |
| *main | In the home screen and the Quick Menu |
| *ALL | In every game and app |
| *NPXS10015 | In the Settings app |
| *NPXS10016 | In the Settings part that shows the system version |
| *PCSB00000 | Only in the game with that code |

## Rules

- A line with `#` in front is off. It stays there, ready to come back.
- The same section can appear more than once: its lines add up.
- Order counts. In *KERNEL the storage drivers come first.
- No notes after a plugin on its own line: taiHEN would take them as part of the name.
- After a change to *KERNEL, the Vita has to restart.

:::box info .skprx or .suprx
A .skprx is a kernel plugin and goes under *KERNEL. A .suprx goes under all the others.
:::
