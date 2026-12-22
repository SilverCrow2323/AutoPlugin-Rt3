# Tai Zeppelin v1.1 beta

## A cosa serve

Un menu che si apre prima degli altri plugin e un log di ciò che si carica a ogni avvio.

## Come si usa

Tieni premuti Quadrato (testo) oppure R + Quadrato (grafica) mentre la Vita si avvia. Dal menu puoi avviare senza plugin, saltare un plugin, spegnerlo in config.txt, scegliere cosa montare su ux0: per quell'avvio, leggere gli ultimi log, riavviare o spegnere.

Se un plugin blocca l'avvio, la volta dopo il menu si apre da solo e dopo 20 secondi prosegue senza quel plugin. Nell'app i log sono in Config e avvio > Tai Zeppelin.

## Attenzione

Non è ancora stato provato su una Vita vera. Vede solo i plugin di config.txt che vengono dopo di lui, non quelli di boot_config.txt. Anche L lo salta. Su PlayStation TV non c'è il menu: salta soltanto il plugin che ha fermato l'ultimo avvio.

Se la Vita non si avvia, accendila tenendo premuto L: i plugin di config.txt vengono saltati.

## File

| File | Sezione |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
