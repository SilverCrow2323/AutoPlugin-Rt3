# Memories and their names
ux0, ur0, uma0 and the others: where things are.

| Name | What it is |
| --- | --- |
| ux0: | The main memory: games, apps, saves, photos |
| ur0: | The internal memory of the console. Plugins live here, in ur0:tai |
| uma0: | An extra memory, often the USB one |
| imc0: | The 1 GB inside the Vita 2000 |
| xmc0: | The internal memory of the PS TV, or the Sony card when ux0 is something else |
| gro0: | The game card |
| vs0: os0: | The system. Do not touch them |

## microSD in the game slot

An SD2Vita adapter needs a driver: **YAMT** or **StorageMgr**, never both. The driver has to be among the first in *KERNEL.

:::box info Why plugins go in ur0
If ux0 is a microSD, it appears only after its driver has started. What is in ur0 is there from the first moment.
:::

Copy ux0 to the new card before you change it, hidden files too.
