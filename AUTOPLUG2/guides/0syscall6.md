# 0syscall6

**Autore:** SKGleba · **Versione nel catalogo:** v1.3 · **Tipo:** modulo kernel.

![0syscall6](../screenshots/REFOOD_SYSCALL.png)

## Funzione

0syscall6 applica una patch a syscall 6 del secure kernel. Rimuove alcuni controlli di versione firmware e SDK sui SELF e i controlli della lista RVK. Può permettere l'avvio di alcuni giochi o applicazioni compilati per firmware più recenti, purché le chiavi richieste siano già disponibili.

Non aggiorna il firmware, non installa HENkaku/Ensō e non aggiunge chiavi mancanti.

## Destinazione

| Sezione taiHEN | File | Destinazione |
| --- | --- | --- |
| `*KERNEL` | `0syscall6.skprx` | `ur0:tai/0syscall6.skprx` |

Dopo l'installazione dal portale riavvia la console per caricare il modulo.

## 0syscall6 e reF00D

0syscall6 è la soluzione che sostituisce la funzione precedentemente coperta da reF00D. AutoPlugin2 rimuove la voce di reF00D quando installa 0syscall6: non aggiungere manualmente entrambe le soluzioni nella configurazione taiHEN.

## Varianti speciali

Il progetto upstream distingue build standard, HFW e psp2renga. La voce standard presente nel catalogo non è intercambiabile con tutte le varianti:

- chi usa HFW deve verificare la variante HFW;
- chi usa psp2renga deve seguire le note della variante renga e le relative dipendenze;
- non sostituire il file standard con un binario di variante senza verificare prima il proprio ambiente.

La build renga può richiedere psp2renga e un file `kprx_auth_sm.bin`; la build HFW è separata per gli ambienti HFW.

## Limiti e diagnosi

Se un titolo continua a non avviarsi, il problema può dipendere da chiavi non presenti o da altri requisiti non coperti da syscall 6. Verifica prima il messaggio d'errore del titolo e la compatibilità indicata dall'autore.

Se la console non completa l'avvio dopo una modifica alla configurazione, usa il tasto L durante l'avvio per saltare temporaneamente i plugin e correggere `config.txt`.

## Fonte

Documentazione dell'autore: https://github.com/SKGleba/0syscall6
