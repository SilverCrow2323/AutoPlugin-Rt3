# Tai Zeppelin 2.0

## A cosa serve

Un menu che si apre prima degli altri plugin e un log di ciò che si carica a ogni avvio.

## Come si usa

Tieni premuto Quadrato (grafica) oppure R + Quadrato (testo) mentre la Vita si avvia per aprirlo. Dal menu puoi avviare senza plugin, saltare un plugin, spegnerlo in config.txt, scegliere cosa montare su ux0: per quell'avvio, leggere gli ultimi log, riavviare o spegnere.

Se un plugin blocca l'avvio, la volta dopo il menu si apre da solo e dopo 20 secondi prosegue senza quel plugin. Nell'app i log sono in Config e avvio > Tai Zeppelin.

## 2.0

- All'avvio della Vita tieni premuto Quadrato per il menu grafico o R + Quadrato per quello testuale. In Opzioni, o in AutoPlugin, scegli altri tasti o spegni uno dei due.
- File manager prima che partano i plugin: copia, sposta, rinomina, cancella, nuova cartella, leggi un testo. Sinistra e destra saltano una pagina in ogni elenco.
- Memoria e SD fa quello che faceva EmergencyMount: le memorie come chiavetta USB sul PC. In più controlla la SD che la Vita vuole formattare e può tenerla come ux0: a ogni avvio.
- Il rapporto di ogni avvio, TAI ZEPPELIN FRONTBERICHT, ha data e ora, elenco numerato, orario al secondo e percorso di ogni plugin, e il motivo sotto quelli che non sono andati.
- Cerca i plugin che non dovrebbero stare insieme. henkaku non si può più spegnere per sbaglio.

Fatto e testato su PS Vita 1000 (OLED), 3.65 Ensō. È ancora in fase di sviluppo: le novità di questa versione vanno ancora provate sulla console. Se la Vita non parte, accendila tenendo premuto L.

## Attenzione

Provato su PS Vita 1000, 3.65 Ensō. Vede solo i plugin di config.txt che vengono dopo di lui, non quelli di boot_config.txt. Anche L lo salta. Su PlayStation TV non c'è il menu: salta soltanto il plugin che ha fermato l'ultimo avvio.

Se la Vita non si avvia, accendila tenendo premuto L: i plugin di config.txt vengono saltati.

## File

| File | Sezione |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
