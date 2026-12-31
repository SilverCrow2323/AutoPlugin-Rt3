# ARK-4's ef2uma plugin

> Questa spiegazione è di SPDW Factory, non dell'autore: il README originale non è reperibile.

## A cosa serve

Enabling PSP Go's ef0 (Internal Memory) and redirecting it to PS Vita's uma0:pspemu/, while leaving the original mapping of ms0 to ux0:pspemu/ intact, allowing both devices to be accessed at the same time.

Con Adrenaline e ARK-4 puoi tenere i giochi PSP su due memorie insieme: ux0 resta com'è e uma0 compare come memoria interna di una PSP Go.

## Come si usa

- Vale solo per l'app a cui serve, già scelta da AutoPlugin

## Attenzione

Se la Vita non si avvia, accendila tenendo premuto L: i plugin di config.txt vengono saltati.

## File

| File | Sezione |
| --- | --- |
| ur0:tai/ef2uma.suprx | *NPUZ01234 |
| ur0:tai/ef2uma.suprx | *SCPS10084 |
