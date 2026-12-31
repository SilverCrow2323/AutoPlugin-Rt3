# Tai Zeppelin 3.0

## A cosa serve

Un menu che si apre prima degli altri plugin e un log di ciò che si carica a ogni avvio.

## Come si usa

Tieni premuto Quadrato (grafica) oppure R + Quadrato (testo) mentre la Vita si avvia per aprirlo. Dal menu puoi avviare senza plugin, saltare un plugin, spegnerlo in config.txt, scegliere cosa montare su ux0: per quell'avvio, leggere gli ultimi log, riavviare o spegnere.

Se un plugin blocca l'avvio, la volta dopo il menu si apre da solo e dopo 20 secondi prosegue senza quel plugin. Nell'app i log sono in Config e avvio > Tai Zeppelin.

## 3.0

- Il menu è diviso in sezioni: Avvio, Diagnosi, Plugin, config.txt e boot_config.txt, File, Memoria e SD, Opzioni.
- Per ogni problema dice cosa non va, perché è successo e cosa fa la correzione: file mancante, plugin necessario spento, ordine sbagliato, conflitto, altro firmware, plugin nuovo rispetto all'ultimo avvio riuscito.
- Sa quello che sa AutoPlugin: nomi, descrizioni, conflitti con il motivo, ordine. AutoPlugin glielo scrive a ogni apertura.
- Si apre da solo dopo un avvio fermato da un plugin, rimasto su uno schermo fermo, non finito per due volte, o con errori nuovi.
- Se nessuno risponde ripara config.txt dove è sicuro, e un plugin che ha fermato due avvii si spegne. Sempre con una copia. Si disattiva in Opzioni.
- Triangolo su un plugin lo sposta: su e giù lo portano con sé. Uguale in AutoPlugin, nella gestione plugin.
- Quadrato apre config.txt, Triangolo boot_config.txt, e si modificano riga per riga. In boot_config.txt le righe di sistema sono bloccate.
- Dopo ogni avvio riuscito resta una copia di config.txt: una voce la rimette, un'altra annulla l'ultima modifica.
- Trova il plugin che dà problemi: metà dei plugin a ogni avvio, finché ha un nome.
- File manager prima che partano i plugin: copia, sposta, rinomina, cancella, nuova cartella, leggi un testo. Sinistra e destra saltano una pagina in ogni elenco.
- Memoria e SD fa quello che faceva EmergencyMount: le memorie come chiavetta USB sul PC. In più controlla la SD che la Vita vuole formattare e può tenerla come ux0: a ogni avvio.

Fatto e testato su PS Vita 1000 (OLED), 3.65 Enso. È ancora in fase di sviluppo: le novità di questa versione vanno ancora provate sulla console. Se la Vita non parte, accendila tenendo premuto L.

## Attenzione

Provato su PS Vita 1000, 3.65 Enso. Vede solo i plugin di config.txt che vengono dopo di lui, non quelli di boot_config.txt. Anche L lo salta. Su PlayStation TV non c'è il menu: salta soltanto il plugin che ha fermato l'ultimo avvio.

Se la Vita non si avvia, accendila tenendo premuto L: i plugin di config.txt vengono saltati.

## File

| File | Sezione |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
