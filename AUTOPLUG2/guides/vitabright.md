# VitaBright

**Autore:** devnoname120 · **Versione nel catalogo:** v2.0 · **Tipo:** modulo kernel.

![VitaBright](../screenshots/VITABRIGHT.png)

## Funzione

VitaBright estende l'intervallo di luminosità della PS Vita: consente di scendere sotto il minimo standard e salire oltre il massimo. Il progetto dichiara compatibilità con modelli OLED (PCH-1000) e LCD (PCH-2000).

## Installazione

| Elemento | Destinazione |
| --- | --- |
| Plugin | `ur0:tai/vitabright.skprx` |
| Sezione taiHEN | `*KERNEL` |
| Tabella LUT | `ur0:tai/vitabright_lut.txt` |

Il portale copia il modulo in `ur0:tai`, registra la voce sotto `*KERNEL` e copia la tabella LUT presente nel pacchetto. Riavvia la console perché il modulo kernel venga caricato.

## Uso quotidiano

Dopo il riavvio apri le impostazioni di luminosità della console e regola il cursore. Non è necessario avviare un'app separata per utilizzare le funzioni di base di VitaBright.

## Personalizzazione OLED e companion app

Sulla PS Vita 1000 OLED puoi personalizzare la gamma modificando `vitabright_lut.txt`. Il VitaBright LUT Editor è un'applicazione complementare opzionale: durante l'installazione il portale chiede separatamente se installarla.

- Pulsante di conferma: installa plugin e LUT Editor.
- Triangolo: installa soltanto il plugin, senza LUT Editor.
- Pulsante di annullamento: annulla l'intera installazione.

Il file `vitabright_lut_orig.txt`, se presente nel pacchetto, è solo informativo: il plugin legge `vitabright_lut.txt`.

## Trasferimento della LUT

Se trasferisci `vitabright_lut.txt` con FileZilla, imposta il tipo di trasferimento su **Binary** invece di Auto. La conversione del testo durante il trasferimento può impedire al plugin di leggere correttamente la tabella.

## Differenze tra OLED e LCD

La personalizzazione della tabella gamma è documentata per il pannello OLED della Vita 1000. Per la Vita 2000 LCD, la personalizzazione dei livelli non è esposta dal plugin pronto all'uso e richiederebbe una ricompilazione.

Evita di usare insieme VitaBright e VitaFlux: AutoPlugin2 segnala un conflitto tra i due moduli.

## Fonte

Documentazione del progetto: https://github.com/devnoname120/vitabright
