# reRescaler

> Questa spiegazione è di SPDW Factory, non dell'autore: il README originale non è reperibile.

## A cosa serve

Questo plugin sostituisce l'originale rescaler per PSVITA con uno nuovo, permettendo ai giochi in esecuzione una risoluzione non nativa per ottenere miglioramenti grafici grazie al filtraggio degli shader. (Hold START 2secs Locks/Unlocks mode/bilinear mode changing, Hold L 4secs Changes current rescaling mode, Hold R 4secs Enables/Disables bilinear filtering)

Molti giochi disegnano a meno di 960x544 e la console ingrandisce l'immagine. Questo la ingrandisce in un altro modo, con filtri che la rendono più nitida o più morbida. Tieni premuto L per 4 secondi per cambiare filtro, R per 4 secondi per la sfumatura.

## Come si usa

- Vale per tutti i giochi e le app. Si attiva al prossimo avvio di ognuno
- Ha bisogno di: ioPlus. AutoPlugin lo installa insieme

## Attenzione

Se la Vita non si avvia, accendila tenendo premuto L: i plugin di config.txt vengono saltati.

## File

| File | Sezione |
| --- | --- |
| ur0:tai/reRescaler.suprx | *ALL |
