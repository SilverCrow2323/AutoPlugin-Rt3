# VitaGrafix

VitaGrafix applica patch grafiche specifiche per i giochi supportati. Le opzioni disponibili dipendono dal titolo e dalla relativa patchlist.

![VitaGrafix](../screenshots/VITAGRAFIX.png)

## Componenti

| Componente | Destinazione |
| --- | --- |
| VitaGrafix.suprx | *ALL — ur0:tai/ |
| ioplus.skprx | *KERNEL — ur0:tai/ |
| Dati patch | ux0:data/VitaGrafix/ |

ioplus è una dipendenza tecnica del plugin, non l'applicazione complementare. La companion app è VitaGrafix Configurator: l'overlay permette di installarla insieme al plugin oppure scegliere △ per mantenere soltanto il plugin e le dipendenze necessarie.

## Attenzione

Non applicare una patch di un titolo a un altro gioco o regione. Prima di cambiare risoluzione o frame rate, controlla le note della patchlist e verifica la compatibilità della versione del gioco. Le patch non garantiscono un aumento delle prestazioni: un'impostazione troppo ambiziosa può peggiorare fluidità e stabilità.
