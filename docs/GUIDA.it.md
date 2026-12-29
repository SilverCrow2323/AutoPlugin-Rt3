<p align="center"><img src="logo/autoplugin-rt.png" alt="AutoPlugin Rt:3" width="560"></p>

# Guida

[Home](../README.md) · [English guide](GUIDE.md) · [Lista dei plugin](PLUGINS.md)

- [Installazione](#installazione)
- [Primo avvio](#primo-avvio)
- [Il menu](#il-menu)
- [Tasti](#tasti)
- [Plugin](#plugin)
- [Plugin PSP](#plugin-psp)
- [App, giochi e memoria](#app-giochi-e-memoria)
- [Config e avvio](#config-e-avvio)
- [RtLiveArea](#rtlivearea)
- [SettingsDeploy](#settingsdeploy)
- [Esplora Risorse](#esplora-risorse)
- [Tai Zeppelin](#tai-zeppelin)
- [Opzioni dei plugin](#opzioni-dei-plugin)
- [Impostazioni](#impostazioni)
- [Se qualcosa va storto](#se-qualcosa-va-storto)
- [File e cartelle](#file-e-cartelle)

## Installazione

1. Copia `ur0:tai/config.txt` su un PC. Se esiste, copia anche `ur0:tai/boot_config.txt`.
2. Scarica il VPK Standard o Full dalle [Release](https://github.com/SilverCrow2323/AutoPlugin-Rt3/releases).
3. Copialo sulla console e installalo con VitaShell.

**Standard** (circa 8 MB) scarica i file di un plugin quando lo installi. **Full** (circa 20 MB) li ha già dentro. Sono la stessa app: una sostituisce l'altra. Con la Standard puoi scaricare tutto in una volta da *Impostazioni > Scarica tutti i file*.

La bolla si chiama *AutoPlugin Rt:3*, Title ID `RTAP00001`. AutoPlugin2 originale non viene toccato.

## Primo avvio

Dopo l'animazione c'è un avviso, poi l'app controlla i file di configurazione. Questi errori li corregge da sola, dopo un backup, e ti dice cosa ha cambiato:

- righe scritte male o fuori da ogni sezione
- lo stesso plugin scritto due volte in una sezione
- plugin nella sezione sbagliata
- `henkaku.suprx` mancante
- righe troppo lunghe, byte nascosti e note dopo un plugin, che taiHEN legge male
- ordine di caricamento, solo dove lo chiede l'autore del plugin

Chiede sempre prima per i file mancanti, i nomi di sezione insoliti, un plugin caricato da tutti e due i file e ogni modifica a `boot_config.txt`. La correzione automatica si spegne nelle Impostazioni.

## Il menu

| Voce | Cosa contiene |
| --- | --- |
| **Plugin** | Catalogo, installer, aggiornamenti; plugin installati, errori e conflitti, profili; file di configurazione e recupero (editor, copie, Tai Zeppelin, boot_config.txt) |
| **App** | Catalogo app, PKGj; gestore di giochi e app |
| **Giochi** | I tuoi giochi con i loro plugin, e tutti i plugin fatti per un gioco |
| **PSP** | Plugin per Adrenaline, 661.PBP |
| **Console** | SD2Vita, StorageMgr, YAMT, salvataggi, cura della console; schermo e velocità, avvio e LiveArea, Quick Menu, VPN; velocità delle memorie, rapporto dell'ultimo avvio, log dei plugin, guide |
| **Impostazioni** | Lingua e testo, stile, suoni; aggiornamenti; avanzate; guide, novità, rapporto errori, crediti |
| **Rt:Newsletter** | Le novità dell'app e dei suoi plugin. Triangolo nella pagina principale |

## Tasti

| Tasto | Uso |
| --- | --- |
| X / O | Apre o conferma / torna indietro (invertiti dove li inverte la console) |
| Triangolo | Apre la scheda: dettagli, conflitti, note |
| Quadrato | La seconda azione della riga: segna, applica, salva. È scritta in basso |
| L / R | Cambia scheda |
| Start | Le opzioni della pagina: cerca, ordina, vista, memoria |
| Select | Il pannello rapido, da ogni pagina |
| Levette | Sinistra: scorre piano. Destra: veloce |
| Touch | Trascina per scorrere, tocca per scegliere, tocca ancora per aprire |

In *Impostazioni > Comandi* i tasti si possono scambiare. Nessuno si può spegnere; touch e levette sì.

## Pannello rapido

**Select** lo apre sopra qualsiasi pagina. Contiene i sei posti del menu, l'avvio di VitaShell, PKGj e delle app che aggiungi, le tue note, la newsletter, lo stato della console e le modifiche fatte in questa sessione. Da qui si chiude anche l'app.

La barra in basso mostra sempre i tasti validi nella pagina. Se qualcosa nel config è cambiato, la console si riavvia quando chiudi l'app.

## Plugin

Scegli un plugin e premi X. Se è per un solo gioco, l'app chiede quale. `config.txt` viene scritto solo quando tutti i file sono stati scaricati e copiati.

**Cartelle.** Nella vista *Categorie + cartelle* i plugin sullo stesso argomento stanno in una pagina sola, con un nome che dice di cosa si occupano: Screenshot, Barra di stato, Schermata di blocco, Overclock e frequenze, Audio e volume. Quando una cartella contiene solo versioni dello stesso plugin ha il suo nome, come rePatch. Dentro, un **riquadro** raccoglie quelli tra cui sceglierne uno solo; fuori dal riquadro ne metti quanti ne vuoi. Se due litigano lo stesso, l'app toglie il primo dalla scelta e te lo dice.

**Plugin installati.** Ogni riga di `config.txt`, accesa o spenta, anche dei plugin che l'app non conosce.

**Conflitti.** Ogni scheda dice con quali plugin non va d'accordo. Se ne attivi uno che litiga con un altro già acceso, l'app ti avvisa prima. Quelli già presenti nei tuoi file sono in *Plugin > Errori e conflitti*.

**Note.** Nella scheda di un plugin, Triangolo scrive una nota. Sono tutte in *Impostazioni > Le mie note* e restano in `ux0:data/AUTOPLUGRT/notes`: il rapporto errori non le contiene.

**Solo ciò che funziona qui.** I plugin e le app per un altro modello o firmware sono nascosti. In *Impostazioni > Questa console* si spegne il filtro e si corregge il modello, se è stato riconosciuto male.

**Luci.** Verde: installato. Giallo: installato ma spento (la sua riga in config.txt ha un #). Arancione: manca qualcosa, reinstallalo. Solo un anello: non installato.

**Vista della lista.** Premi Start nella lista. Ce ne sono quattro: categorie con cartelle, schede, elenco e dettagli, per stato. Lo stesso menu le ordina come nel catalogo, dalla A alla Z o per autore.

**Dettagli (Triangolo).** Una finestra con nome, versione, autore, descrizione, README e il codice QR della pagina del progetto. Le caselle sono le parti del plugin e la sua app: sinistra e destra per scegliere, X per spuntare, Quadrato per installare o applicare.

**BootMenu.** Avvia Linux, e da solo non fa nulla. AutoPlugin prende i file che mancano dall'app LinuxOnVita: `payload.bin` va in `ux0:linux/`, `zImage` e device tree in `linux/` sulla memory card Sony, perché il loader li legge solo da lì. A ogni avvio conta fino a cinque e poi fa partire Linux: premi un tasto per fermarlo, o tieni Triangolo dopo il logo PS per saltare il menu. Gli autori di LinuxOnVita segnalano blocchi in avvio con StorageMgr e YAMT al ritorno da Linux: tieni una copia della microSD, e L premuto all'accensione per uscirne.

**Tornare alla versione precedente.** In *Impostazioni*, dopo un aggiornamento di AutoPlugin. Succede anche da solo se una versione nuova non arriva alla pagina iniziale per due volte.

**Segnalare un problema.** In *Impostazioni > Rapporto errori*: scegli il tipo, scrivi due righe e inquadra il codice QR col telefono. Si apre GitHub con la segnalazione già scritta: controllala e premi Submit. Serve un account GitHub.

**Rapporto errori.** In *Impostazioni*. Scrive `ux0:data/AUTOPLUGRT/report.txt` con versioni, plugin, file di configurazione e ultimi errori. Leggilo prima di mandarlo: contiene l'elenco dei tuoi plugin e gli ID dei tuoi giochi.

**SD2Vita.** In *Console*: le memorie della console, il driver acceso e quelli tra cui scegliere. Quadrato apre il file di StorageMgr. Prima di mettere la microSD come `ux0:` copiaci tutto `ux0:` della memory card.

**I plugin per un solo gioco** non sono in questa lista. Stanno in *Plugin per i giochi*: tutti insieme nella scheda *Catalogo*, oppure per titolo.

**Aggiornamenti.** Da *Plugin*, e all'avvio, l'app legge la lista di questo repository e propone di aggiornare i plugin che hai installato. Dopo un aggiornamento di AutoPlugin lo fa da sola. Se la versione nuova ha altri file o sta in un'altra sezione, le righe vecchie escono da `config.txt` ed entrano le nuove; il plugin resta acceso o spento com'era, negli stessi giochi, e le sue impostazioni non vengono toccate. Per un plugin copiato a mano, diverso da quello del catalogo, chiede una volta sola.

**AutoPlugin si aggiorna da sola.** All'avvio cerca su GitHub una versione più nuova. Se c'è la scarica, controlla ogni file, la installa e si riavvia. Il tasto indietro durante il download rimanda al giorno dopo. Se la console si spegne a metà, alla riapertura riprende da dove era.

**Anche le app.** Una volta al giorno le app installate da *App* vengono portate all'ultima versione. Per quelle che avevi già, l'app chiede una volta sola. Restano a mano Adrenaline (nella sua cartella c'è il firmware PSP) e le app che chiedono conferma prima di installarsi. Tutto si spegne in *Impostazioni > Aggiornamenti*, dove c'è anche *Aggiorna tutto adesso*.

## Plugin PSP

Vanno in `pspemu/seplugins` per Adrenaline. L'app modifica singole righe di `vsh.txt`, `game.txt` e `pops.txt` e lascia le altre come sono. Chiudi e riapri Adrenaline per applicare.

Adrenaline 8 legge i plugin da `plugins.txt`: per quelli aggiunti da qui usa *Recovery Menu > Advanced > Import classic plugins*.

**Le tre Adrenaline.** In *PSP*: Adrenaline 8, Adrenaline 7 e AdrenalineRA a confronto, ciascuna con il suo installer. Ne può stare una sola alla volta.

## App, giochi e memoria

Il **gestore di giochi e app** elenca giochi, app e titoli PSP/PSM con il loro peso. Per ognuno puoi salvare o ripristinare i salvataggi, spegnere un aggiornamento o una mod senza cancellarli, copiarlo o spostarlo su un'altra memoria e disinstallarlo. Degli homebrew puoi anche creare il VPK.

Sinistra e destra passano da tutte le memorie a una sola, per esempio da `ux0:` a `uma0:`. Quadrato segna più titoli; Start li sposta tutti insieme, dopo aver controllato lo spazio.

I salvataggi vengono copiati in `ux0:data/AUTOPLUGRT/saves` e valgono sulla stessa Vita.

La **pulizia della memoria** mostra le cartelle di titoli non installati. Guarda bene prima di cancellare: un salvataggio può essere di un gioco che usi da cartuccia, e una cartella dati può essere di un'app che la lista non conosce. Con Start colleghi una cartella alla sua app.

## Config e avvio

Tutto in **Plugin > File di configurazione e recupero**.

- **Accendi e spegni le righe**: ogni plugin di config.txt con il suo interruttore.
- **Profili**: copie intere di config.txt con un nome, fino a 20, in `ur0:data/AUTOPLUGRT/profiles`. Ripristinandone uno il file di adesso resta come ultimo salvato, e ti dice quali plugin non sono più sulla Vita.
- **Editor diretto**: modifica, sposta, aggiungi o togli righe. **Visualizza l'ultimo config salvato** mostra il file prima dell'ultima modifica.
- **Controllo dei config** e **Conflitti**.
- **Ripristina il config.txt precedente**: torna al file prima dell'ultima modifica.
- **boot_config.txt**: plugin caricati prima, con Ensō. Le righe di sistema sono bloccate. Un errore qui non si salta tenendo premuto L: aggiungi un plugin alla volta.

## RtLiveArea

Un plugin che cambia la schermata principale (solo firmware 3.65). *Stile LiveArea* sceglie tra *Android*, *VitaFlix*, *PSVBBN*, *OSDPS2* e *Custom LiveArea*, una tua app che si apre al posto della schermata principale. Ha le opzioni solo la pagina dello stile in uso. È tutto nelle Impostazioni della Vita, *Tema e sfondo > Schermata principale*. I primi quattro hanno animazione e suono d'avvio. **La 1.2 funziona su una console vera; quello che è venuto dopo ha superato solo le prove su PC.**

| Tasti | Cosa fanno |
| --- | --- |
| SELECT + sinistra / destra | Cambia stile |
| SELECT + giù, o un dito dall'alto | Pannello rapido |
| In un gioco: tieni PS, poi SELECT | Pannello rapido sopra il gioco |
| SELECT + su | Vita Discover, le notizie |
| L, tenuto tornando indietro | Con *Custom LiveArea*: la schermata principale della Vita |

Le fonti delle notizie sono in *Schermata principale > Vita Discover*: 14 pronte, e sei posti per le tue, da scrivere con la tastiera della Vita.

Notizie e descrizioni dei giochi: *Schermata principale > Scaricamenti*, sempre nelle Impostazioni. In automatico le prende AutoPlugin Rt in sottofondo mentre è aperto; *Scarica ora* apre AutoPlugin Rt, che le scarica subito.

![Stili](images/styles.png)

![Android](images/launcher.png)

## SettingsDeploy

**SettingsDeploy**: il menu di VitaDeploy come ultima voce delle Impostazioni della Vita. Altro firmware, Scarica app e memory card interna richiedono l'app VitaDeploy, che è tra le app; il resto funziona senza. Quelle con ! possono cancellare una memoria o cambiare firmware, e chiedono prima di accendere un interruttore.

Testato e funzionante su PS Vita 1000 (OLED), 3.65 Ensō. Se la voce non compare, controlla le sue due righe in `config.txt` (`*NPXS10015`, `*NPXS10016`) e riavvia la Vita. È fatto per i firmware 3.60 e 3.65.

## Esplora Risorse

**Esplora Risorse**, beta: un gestore di file come ultima voce delle Impostazioni della Vita. Apri, copia, sposta, rinomina, elimina, nuova cartella, dettagli, testi. Le partizioni di sistema si possono solo leggere, e le cartelle che servono alla console non si eliminano. Non c'è un cestino. Non è mai stato provato su una console: tieni una copia di quello che conta.

## Tai Zeppelin

Un plugin fatto per quest'app. Funziona su PS Vita 1000, 3.65 Ensō. Tieni una copia di `config.txt` sul PC prima di installarlo. È in *Plugin > File di configurazione e recupero > Tai Zeppelin*.

- All'avvio della Vita tieni premuto Quadrato per il menu grafico o R + Quadrato per quello testuale. In Opzioni, o in AutoPlugin, scegli altri tasti o spegni uno dei due.
- File manager prima che partano i plugin: copia, sposta, rinomina, cancella, nuova cartella, leggi un testo. Sinistra e destra saltano una pagina in ogni elenco.
- Memoria e SD fa quello che faceva EmergencyMount: le memorie come chiavetta USB sul PC. In più controlla la SD che la Vita vuole formattare e può tenerla come ux0: a ogni avvio.
- Il rapporto di ogni avvio, TAI ZEPPELIN FRONTBERICHT, ha data e ora, elenco numerato, orario al secondo e percorso di ogni plugin, e il motivo sotto quelli che non sono andati.
- Cerca i plugin che non dovrebbero stare insieme. henkaku non si può più spegnere per sbaglio.

Fatto e testato su PS Vita 1000 (OLED), 3.65 Ensō. È ancora in fase di sviluppo: le novità di questa versione vanno ancora provate sulla console. Se la Vita non parte, accendila tenendo premuto L.

![Tai Zeppelin](images/zeppelin.png)

Mentre la Vita si avvia tieni premuto **Quadrato** per la versione testuale, **R + Quadrato** per quella grafica. Puoi:

- proseguire con i soli driver delle memorie, o senza plugin (finché non spegni la Vita)
- spegnere in `config.txt` tutti i plugin con problemi in una volta: quello che ha fermato l'ultimo avvio e quelli con un errore
- saltare singoli plugin per questo avvio, o spegnerli in `config.txt`
- scegliere cosa montare su `ux0:` per questo avvio: scheda Sony, memoria interna, SD2Vita, USB
- leggere i log degli ultimi 5 avvii
- riavviare o spegnere, anche per entrare in Safe Mode con R + PS + accensione

Se un plugin blocca l'avvio, la volta dopo il menu si apre da solo e dopo 20 secondi prosegue senza quel plugin. L'app poi ti chiede se spegnerlo del tutto.

Vede solo i plugin di `config.txt` che vengono dopo di lui, non quelli di `boot_config.txt`. Anche L lo salta. Su PlayStation TV c'è il log ma non il menu.

## Opzioni dei plugin

Sono in *Console*. Animazione e suono di avvio, Quick Menu e QuickLauncher, pannello rapido, Sharpscale, VitaBrightEX, CPU Tweaks e onda della LiveArea. Le tue animazioni vanno in `ux0:data/vbam/anims` (`.rcf`), i suoni in `ux0:data/vbam/sounds` (`.wav`, fino a 1 MB).

## Impostazioni

Lingua, font, dimensione del testo, stile, onda animata, animazione iniziale, vista della lista, correzione automatica, ricerca aggiornamenti, avviso iniziale, *Scarica tutti i file* e *Svuota i download*.

## Se qualcosa va storto

| Problema | Cosa fare |
| --- | --- |
| La Vita si blocca o si riavvia all'accensione | Accendila tenendo premuto **L**, apri l'app e ripristina il `config.txt` precedente da *Plugin > File di configurazione e recupero* |
| Non sai quale plugin è | Con Tai Zeppelin installato, guarda *Plugin > File di configurazione e recupero > Tai Zeppelin* |
| L non basta | La causa può essere in `boot_config.txt`. Apri Tai Zeppelin e usa *File* o *Memoria e SD* > USB, oppure la Safe Mode |
| Safe Mode | A console spenta tieni premuti **R + PS + accensione** per 5 secondi. Non formattare la memoria se non ne hai una copia |
| L'installazione si ferma al 99% con `0x80870005` | Corretto nella 3.0.0-beta.3. Usa l'ultimo VPK |
| Un plugin non si scarica | Controlla il Wi-Fi. Alcuni file sono solo su Brewology e i link possono smettere di funzionare. Se un download fallisce, il config non viene toccato |

Per segnalare un problema apri una [issue](https://github.com/SilverCrow2323/AutoPlugin-Rt3/issues) con modello, firmware, una foto dell'errore e il tuo `config.txt`.

## File e cartelle

| Percorso | Contenuto |
| --- | --- |
| `ux0:data/AUTOPLUGRT/` | Impostazioni, backup, salvataggi, download |
| `ux0:data/AUTOPLUGRT/guides/` | Le tue guide; sostituiscono quelle dell'app |
| `ux0:data/AUTOPLUGRT/links.txt` | Le cartelle dati che hai collegato a un'app |
| `ur0:tai/zeppelin/` | Log degli avvii, e `config.bak` quando il menu ha modificato `config.txt` |
| `ur0:tai/` | Plugin e file di configurazione |
