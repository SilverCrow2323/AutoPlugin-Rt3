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
| **Plugin** | Catalogo, installer, aggiornamenti; plugin installati, errori e conflitti, macchina del tempo, profili; file di configurazione e recupero (editor, copie, Tai Zeppelin, boot_config.txt) |
| **App** | Catalogo app, PKGj; gestore di giochi e app |
| **Giochi** | I tuoi giochi con i loro plugin, e tutti i plugin fatti per un gioco |
| **PSP** | Plugin per Adrenaline, 661.PBP |
| **Console** | SD2Vita, StorageMgr, YAMT, salvataggi, cura della console; schermo e velocità, avvio e LiveArea, Quick Menu, VPN; velocità delle memorie, rapporto dell'ultimo avvio, log dei plugin, guide |
| **Impostazioni** | Lingua e testo, stile, suoni; aggiornamenti; avanzate; guide, novità, rapporto errori, crediti |
| **Rt:Newsletter** | Un riquadro per l'app, uno per ogni suo plugin, uno per il catalogo, dal più recente. Triangolo nella pagina principale. Catalogo e notizie si aggiornano da soli a ogni avvio, col Wi-Fi acceso |

## Tasti

| Tasto | Uso |
| --- | --- |
| X / O | Apre o conferma / torna indietro (invertiti dove li inverte la console) |
| Triangolo | Apre la scheda: dettagli, conflitti, note |
| Quadrato | La seconda azione della riga: segna, applica, salva. È scritta in basso. Nella home: cerca tutti gli aggiornamenti |
| L / R | Cambia scheda |
| Start | Nella pagina principale, la ricerca. In una lista, le sue opzioni: ordine, vista, memoria |
| Select | Il pannello rapido, da ogni pagina |
| Levette | Sinistra: scorre piano. Destra: veloce |
| Touch | Trascina per scorrere, tocca per scegliere, tocca ancora per aprire |

In *Impostazioni > Comandi* i tasti si possono scambiare. Nessuno si può spegnere; touch e levette sì.

## Pannello rapido

**Select** lo apre sopra qualsiasi pagina. Contiene i sei posti del menu, l'avvio di VitaShell, PKGj e delle app che aggiungi, le tue note, la newsletter, lo stato della console e le modifiche fatte in questa sessione. Da qui si chiude anche l'app.

La barra in basso mostra sempre i tasti validi nella pagina. Se qualcosa nel config è cambiato, la console si riavvia quando chiudi l'app.

## Plugin

**Cerca ovunque.** Start nella pagina principale: plugin, app, giochi, pagine, impostazioni e guide, per nome o per quello che fanno.

Scegli un plugin e premi X. Se è per un solo gioco, l'app chiede quale. `config.txt` viene scritto solo quando tutti i file sono stati scaricati e copiati.

**Prerequisiti.** La scheda mostra quello di cui un plugin o un'app non può fare a meno: verde c'è già, ambra viene scaricato insieme. Un plugin che ne ha perso uno è *incompleto*: lo rimette il controllo all'avvio, o *Plugin > Errori e conflitti*.

**Cartelle.** Nella vista *Categorie + cartelle* i plugin sullo stesso argomento stanno in una pagina sola, con un nome che dice di cosa si occupano: Screenshot, Barra di stato, Schermata di blocco, Overclock e frequenze, Audio e volume. Quando una cartella contiene solo versioni dello stesso plugin ha il suo nome, come rePatch. Dentro, un **riquadro** raccoglie quelli tra cui sceglierne uno solo; fuori dal riquadro ne metti quanti ne vuoi. Se due litigano lo stesso, l'app toglie il primo dalla scelta e te lo dice.

**Plugin installati.** Ogni riga di `config.txt`, accesa o spenta, anche dei plugin che l'app non conosce.

**Conflitti.** Ogni scheda dice con quali plugin non va d'accordo. Se ne attivi uno che litiga con un altro già acceso, l'app ti avvisa prima. Quelli già presenti nei tuoi file sono in *Plugin > Errori e conflitti*. Il cartello rosso è un conflitto; il triangolo giallo è un conflitto possibile, segnalato da qualcuno o mai provato, con il motivo: puoi dire che sulla tua console funzionano. L'elenco completo è in [Conflitti](CONFLICTS.md).

**Note.** Nella scheda di un plugin, Triangolo scrive una nota. Sono tutte in *Impostazioni > Le mie note* e restano in `ux0:data/AUTOPLUGRT/notes`: il rapporto errori non le contiene.

**Solo ciò che funziona qui.** I plugin e le app per un altro modello o firmware sono nascosti. In *Impostazioni > Questa console* si spegne il filtro e si corregge il modello, se è stato riconosciuto male.

**Luci.** Verde: installato. Giallo: installato ma spento (la sua riga in config.txt ha un #). Arancione: manca qualcosa, reinstallalo. Solo un anello: non installato.

**Opzioni del catalogo.** Premi Start nella lista. In una sola finestra, con sinistra e destra: *Vista catalogo* (categorie con cartelle, schede, elenco e dettagli, per stato), *Ordina per* (catalogo, nome, autore, data), *Mostra* (tutti, accesi, spenti, incompleti, non installati), il riquadro degli essenziali, i plugin in prova, quelli vecchi e il filtro della console. L'ultima voce rimette tutto come all'inizio.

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

**Pronta in un colpo solo.** In cima a *PSP*: Adrenaline standard, Adrenaline 8, oppure Adrenaline 8 con ARK-5. Spunti quello che vuoi e viene installato un passo dopo l'altro: l'app, il firmware 6.61, la riga in config.txt, NoPspEmuDrm, AdrBubbleBooter e, per ARK-5, i suoi file. *AdrBubbleBooter* da solo si mette e si toglie più sotto; tornano i file originali.

**Le tre Adrenaline.** In *PSP*: Adrenaline 8, Adrenaline 7 e AdrenalineRA a confronto, ciascuna con il suo installer. Ne può stare una sola alla volta.

## App, giochi e memoria

Il **gestore di giochi e app** elenca giochi, app e titoli PSP/PSM con il loro peso. Per ognuno puoi salvare o ripristinare i salvataggi, spegnere un aggiornamento o una mod senza cancellarli, copiarlo o spostarlo su un'altra memoria e disinstallarlo. Compare anche quello che sta su uma0 o su un'altra memoria senza bolla, giochi PSP compresi. Degli homebrew puoi creare il VPK, anche con la loro cartella dati: dopo averlo installato, apri qui la sua pagina e AutoPlugin rimette i dati al loro posto. Puoi impacchettare anche un gioco intero, come copia per questa console: licenza, aggiornamenti e DLC non sono dentro, e oltre i 4 GB non ci sta.

**UMA0! Toolset**, la prima riga di *Giochi*, avvia giochi Vita, homebrew, PSP e PS1 che stanno su `uma0:`, senza scambiare le memorie e senza l'app UMAO!. Dice che memoria è uma0, crea le bolle, installa e accende il suo plugin quando serve. Se hai cambiato dei plugin senza riavviare, lo dice prima di avviare un gioco.

Sinistra e destra passano da tutte le memorie a una sola, per esempio da `ux0:` a `uma0:`. Quadrato segna più titoli; Start li sposta tutti insieme, dopo aver controllato lo spazio.

I salvataggi vengono copiati in `ux0:data/AUTOPLUGRT/saves` e valgono sulla stessa Vita.

La **pulizia della memoria** mostra le cartelle di titoli non installati. Guarda bene prima di cancellare: un salvataggio può essere di un gioco che usi da cartuccia, e una cartella dati può essere di un'app che la lista non conosce. Con Start colleghi una cartella alla sua app.

## Config e avvio

Tutto in **Plugin > File di configurazione e recupero**.

- **Accendi e spegni le righe**: ogni plugin di config.txt con il suo interruttore.
- **Profili**: copie intere di config.txt con un nome, fino a 20, in `ur0:data/AUTOPLUGRT/profiles`. Ripristinandone uno il file di adesso resta come ultimo salvato, e ti dice quali plugin non sono più sulla Vita.
- **Editor diretto**: modifica, sposta, aggiungi o togli righe. **Visualizza l'ultimo config salvato** mostra il file prima dell'ultima modifica.
- **Controllo dei config** e **Conflitti**.
- **Macchina del tempo**, in *Plugin* e nel pannello rapido: le ultime 40 modifiche di `config.txt`, chiunque le abbia fatte, con cosa è entrato e cosa è uscito. Aprine una per tornarci. Sono in `ur0:data/AUTOPLUGRT/history`.
- **Ripristina il config.txt precedente**: torna al file prima dell'ultima modifica.
- **boot_config.txt**: plugin caricati prima, con Ensō. Le righe di sistema sono bloccate. Un errore qui non si salta tenendo premuto L: aggiungi un plugin alla volta.

## SettingsDeploy

**SettingsDeploy** 2.0 beta, col bollino DEV: una pagina nelle Impostazioni della Vita, subito sotto quelle di HENkaku. App e plugin consigliati li spunti lì e li installa AutoPlugin; ci sono anche SD2Vita, batteria, limite del volume e formattazione, che cancella davvero. Le pagine dei firmware non installano ancora.

È ancora in prova. È fatto per i firmware 3.60 e 3.65; se la voce non compare, controlla le sue due righe in `config.txt` (`*NPXS10015`, `*NPXS10016`) e riavvia la Vita.

## Esplora Risorse

**Esplora Risorse**, beta: un gestore di file come ultima voce delle Impostazioni della Vita. Apri, copia, sposta, rinomina, elimina, nuova cartella, dettagli, testi. Le partizioni di sistema si possono solo leggere, e le cartelle che servono alla console non si eliminano. Non c'è un cestino. Non è mai stato provato su una console: tieni una copia di quello che conta.

## Tai Zeppelin

Un plugin fatto per quest'app. Funziona su PS Vita 1000, 3.65 Ensō. Tieni una copia di `config.txt` sul PC prima di installarlo. È in *Plugin > File di configurazione e recupero > Tai Zeppelin*.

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

Fatto e testato su PS Vita 1000 (OLED), 3.65 Ensō. È ancora in fase di sviluppo: le novità di questa versione vanno ancora provate sulla console. Se la Vita non parte, accendila tenendo premuto L.

![Tai Zeppelin](images/zeppelin.png)

Mentre la Vita si avvia tieni premuto **Quadrato** per la versione grafica, **R + Quadrato** per quella testuale. Puoi:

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

Lingua, font, dimensione del testo, stile, onda animata, animazione iniziale (sei, una a caso a ogni avvio tra quelle che scegli), vista della lista, correzione automatica, ricerca aggiornamenti, avviso iniziale, *Scarica tutti i file* e *Svuota i download*.

## Se qualcosa va storto

| Problema | Cosa fare |
| --- | --- |
| La Vita si blocca o si riavvia all'accensione | Accendila tenendo premuto **L**, apri l'app, *Plugin > Macchina del tempo*, e torna a un punto che funzionava |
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
