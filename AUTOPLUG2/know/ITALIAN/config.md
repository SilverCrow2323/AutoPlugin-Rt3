# Come funziona config.txt
Sezioni, righe, ordine: cosa legge taiHEN a ogni avvio.

Il file è `ur0:tai/config.txt`. Se esiste `ux0:tai/config.txt`, taiHEN legge quello e ignora l'altro.

Una riga che comincia con `*` apre una sezione. I plugin scritti sotto si caricano solo lì.

| Sezione | Quando si caricano i suoi plugin |
| --- | --- |
| *KERNEL | All'avvio, per tutto il sistema. Per i file .skprx |
| *main | Nella home e nel Quick Menu |
| *ALL | In ogni gioco e app |
| *NPXS10015 | Nell'app Impostazioni |
| *NPXS10016 | Nella parte di Impostazioni che mostra la versione |
| *PCSB00000 | Solo nel gioco con quel codice |

## Regole

- Una riga con `#` davanti è spenta. Resta lì, pronta a tornare.
- La stessa sezione può comparire più volte: le righe si sommano.
- L'ordine conta. In *KERNEL i driver delle memorie vanno per primi.
- Niente note dopo un plugin sulla stessa riga: taiHEN le prende come parte del nome.
- Dopo una modifica a *KERNEL la Vita va riavviata.

:::box info .skprx o .suprx
Un .skprx è un plugin kernel e va sotto *KERNEL. Un .suprx va sotto tutte le altre.
:::
