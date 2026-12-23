# Build Boot 1.0

## A cosa serve

Tieni premuto **X** mentre la Vita si avvia. Un menu chiede da cosa partire; ci sono solo le memorie presenti nella console.

| Menu | |
| --- | --- |
| Lancia SD2Vita | La SD2Vita diventa ux0:, la memory card Sony uma0: |
| Lancia Memory Card Sony | La memory card diventa ux0:, la SD2Vita uma0: |
| Lancia Storage Interno | La memoria interna diventa ux0: |
| Riavvia in Recovery | PS Vita Recovery Menu se c'è, altrimenti come aprire quella di Sony |
| Riavvia in Zeppelin | Apre Tai Zeppelin 1.2 |
| Riavvia, Spegni |  |

## Come si usa

**X** vale solo per questo avvio, **Quadrato** da ora in poi, **Cerchio** avvia come sempre. Senza risposta prosegue dopo 30 secondi.

## Attenzione

Non monta niente da solo: scrive le impostazioni di StorageMgr, che in config.txt deve venire dopo, o di YAMT (un riavvio in più). Le bolle delle app che stanno sull'altra memoria si vedono ma non si aprono. Una scheda di gioco nello slot sembra una SD2Vita. Niente menu su PlayStation TV. Non ancora provato su console: tieni una copia di config.txt, e **L** premuto se la Vita non parte.

## File

| File | Sezione |
| --- | --- |
| ur0:tai/buildboot.skprx | *KERNEL |
