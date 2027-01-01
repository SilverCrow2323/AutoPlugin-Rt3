<p align="center"><img src="docs/manual/cover-it.png" alt="AutoPlugin Rt:3, il manuale" width="100%"></p>

<p align="center">
<a href="https://github.com/SilverCrow2323/AutoPlugin-Rt3/releases"><img src="https://img.shields.io/github/v/release/SilverCrow2323/AutoPlugin-Rt3?include_prereleases&style=for-the-badge&label=scarica&labelColor=0b1222&color=12e0b4" alt="Scarica"></a>
<img src="https://img.shields.io/badge/HENkaku-Ens%C5%8D-8c7bff?style=for-the-badge&labelColor=0b1222" alt="HENkaku o Ensō">
<img src="https://img.shields.io/badge/lingue-11-3da9ff?style=for-the-badge&labelColor=0b1222" alt="11 lingue">
<a href="docs/LICENSING.md"><img src="https://img.shields.io/badge/licenza-mista%20%26%20in%20verifica-ffb23c?style=for-the-badge&labelColor=0b1222" alt="Stato licenze"></a>
</p>

<h3 align="center">Il toolkit per modificare, potenziare, provare e capire la PS Vita</h3>
<p align="center"><a href="README.md">English</a> · <b>Italiano</b></p>

---

## Editoriale

La PS Vita ha centinaia di plugin, e quasi tutti vivono in un file di testo di poche righe: `config.txt`. Una riga sbagliata, un file che manca, due plugin che fanno lo stesso lavoro, e la console si ferma al logo.

**AutoPlugin Rt:3** mette ordine lì dentro. Installa i plugin dalla console, ti dice a cosa servono, ti avverte prima che due si pestino i piedi, tiene una copia di tutto e, se la Vita non parte, sa dirti **quale** plugin l'ha fermata e **perché**.

Questo non è un elenco di funzioni: è un manuale. Sette sezioni, una per la home e una per ogni reparto del menu. Leggilo dall'inizio, oppure salta dove ti serve.

<p align="center"><img src="docs/images/intro.gif" alt="L'animazione di avvio" width="480"></p>

> [!WARNING]
> La base hardware documentata è una **PS Vita 1000 (OLED), firmware 3.65 Ensō**, con SD2Vita. Il progetto include controlli automatici host e build VitaSDK, ma queste ultime modifiche **non sono ancora state riverificate su una console fisica**. Altri modelli e firmware non sono confermati. Prima di iniziare copia sul PC `ur0:tai/config.txt`, e `boot_config.txt` se c'è.

> [!NOTE]
> Il manuale segue la versione **3.7.0**.

## Indice

| | Sezione | Dentro ci trovi |
| :---: | --- | --- |
| | [**Prima di partire**](#prima-di-partire) | Quale file scaricare, installazione, primo avvio, tasti |
| **01** | [**Home**](#s-home) | Le sei porte, il pannello rapido, gli stili |
| **02** | [**Plugin**](#s-plugins) | Catalogo, conflitti, ordine, config, Tai Zeppelin |
| **03** | [**App**](#s-apps) | Catalogo app, PKGj, gestione di giochi e app |
| **04** | [**Giochi**](#s-games) | I plugin fatti per ogni gioco |
| **05** | [**PSP**](#s-psp) | Adrenaline, bolle, plugin PSP |
| **06** | [**Console**](#s-console) | SD2Vita, salvataggi, velocità, log, lezioni |
| **07** | [**Impostazioni**](#s-settings) | Lingua, stile, aggiornamenti, diagnosi |
| | [**Pronto soccorso**](#pronto-soccorso) | La Vita non parte: cosa fare, in ordine |
| | [**Biblioteca**](#biblioteca) | Tutte le altre pagine: liste, conflitti, guide, sviluppo |

---

## Prima di partire

### Quale file scarico?

| | Standard | Full |
| --- | --- | --- |
| Peso | circa 8 MB | circa 20 MB |
| File dei plugin | scaricati quando installi | già dentro |
| Senza Wi-Fi | solo quello già scaricato | quasi tutto |
| Per chi | ha la Wi-Fi sotto mano | gira spesso senza rete |

È la stessa app: una sostituisce l'altra. Con la Standard, *Impostazioni > Scarica tutti i file* prende tutto in una volta.

### Installazione

```mermaid
flowchart LR
  A["📋 Copia config.txt<br>sul PC"] --> B["⬇️ Scarica il VPK<br>da Releases"] --> C["📦 Installalo<br>con VitaShell"] --> D["🚀 Apri<br>AutoPlugin Rt:3"] --> E["🔎 Controlla i file<br>e li ripara, con backup"]
```

Serve una console con **HENkaku** o **Ensō** e la voce *Abilita homebrew non sicuri* accesa. L'app ha un suo Title ID, `RTAP00001`: si installa accanto ad [AutoPlugin2](https://github.com/ONElua/AutoPlugin2) senza toccarlo.

### I tasti, uguali ovunque

| Tasto | Cosa fa |
| :---: | --- |
| ✕ / ○ | Apri o conferma / torna indietro |
| △ | La scheda: dettagli, conflitti, note |
| □ | La seconda azione della riga. È scritta in basso |
| L / R | Cambia scheda |
| START | Nella home, la ricerca. In una lista, le sue opzioni: ordine, vista |
| SELECT | Il **pannello rapido**, da qualunque pagina |
| Tocco | Trascina per scorrere, tocca per scegliere, ritocca per aprire |

> [!TIP]
> Non serve ricordarli: la barra in basso mostra sempre quelli che funzionano nella pagina dove sei.

---

<a id="s-home"></a>
<p align="center"><img src="docs/manual/title-home-it.png" alt="Home" height="130"></p>
<p align="center"><img src="docs/manual/open-home-it.png" alt="La home: 1 il reparto scelto, 2 gli altri cinque, 3 lo spazio, 4 lo stato della config, 5 la newsletter" width="100%"></p>

La home è una plancia. Sei porte, una per reparto, e intorno i numeri che contano: plugin attivi, spenti, errori, conflitti, spazio libero, modifiche fatte in questa sessione.

| Da qui | |
| --- | --- |
| ✕ | Entra nel reparto |
| □ | Cerca **tutti** gli aggiornamenti: app, plugin, AutoPlugin |
| △ | **Rt:Newsletter**: cosa c'è di nuovo, in undici lingue. Un riquadro per ogni app e plugin, uno per il catalogo |
| L | Cambia stile della home |
| START | **Cerca ovunque** |

### Il pannello rapido

<img src="docs/manual/quick-it.png" alt="Il pannello rapido" width="52%" align="right">

**SELECT**, da qualunque pagina. In alto ricerca e macchina del tempo; poi le sei porte, l'avvio veloce delle tue app, le note, gli errori, gli aggiornamenti e la lista di ciò che hai cambiato da quando hai aperto l'app.

Se nella configurazione è cambiato qualcosa, uscendo dall'app la console si riavvia da sola, dopo un ultimo controllo.

<br clear="right">

### Cerca ovunque

<img src="docs/manual/find-it.png" alt="La ricerca" width="52%" align="right">

**START** nella home. Una ricerca sola per plugin, app, giochi, pagine, impostazioni e guide, **per nome o per quello che fanno**: prova *batteria*, *controller*, *screenshot*. Le parole vanno in qualsiasi ordine, e gli accenti non contano.

<br clear="right">

### Nove stili, nove temi

<img src="docs/manual/styles-it.png" alt="Orbit, Tiles, Terminale e Strip" width="100%">

*Nexus*, *Orbita*, *Riquadri*, *Terminale*, *Nastro* e gli altri: cambia la disposizione, non cosa trovi. Il tema decide i colori. Se la pagina va a scatti, abbassa la qualità in *Impostazioni > Effetti della pagina iniziale*.

---

<a id="s-plugins"></a>
<p align="center"><img src="docs/manual/title-plugins-it.png" alt="Plugin" height="130"></p>
<p align="center"><img src="docs/manual/open-plugins-it.png" alt="Il catalogo: 1 le schede, 2 gli essenziali, 3 le cartelle, 4 la luce verde, 5 lo stato, 6 la descrizione" width="100%"></p>

### In breve: cos'è un plugin

Un plugin è un pezzo di programma che si aggancia al sistema o a un gioco mentre gira. Ce ne sono di due tipi:

| | `.skprx` | `.suprx` |
| --- | --- | --- |
| Dove lavora | nel **kernel**, il cuore del sistema | dentro un'app, un gioco o la LiveArea |
| In quale sezione va | solo `*KERNEL` | `*main`, `*ALL`, oppure l'ID di un gioco |
| Se sbaglia | la Vita può non avviarsi | di solito si chiude solo quell'app |

A caricarli è **taiHEN**, che legge `config.txt` dall'alto in basso:

```text
*KERNEL                      <- sezione: plugin del kernel
ur0:tai/taizeppelin.skprx    <- il primo a partire
ur0:tai/nonpdrm.skprx
#ur0:tai/sharpscale.skprx    <- col # davanti è spento, il file resta

*main                        <- la LiveArea
ur0:tai/henkaku.suprx

*PCSB00245                   <- un gioco solo
ur0:tai/VitaGrafix.suprx
```

### Il catalogo

<img src="docs/manual/chart-it.png" alt="Il catalogo in numeri: 277 plugin per la Vita, 36 per Adrenaline, 91 app, 294 coppie che non vanno insieme" width="100%">

I plugin stanno in **cartelle per argomento**. Dentro, un **riquadro** tiene insieme quelli tra cui se ne può scegliere uno solo; fuori dal riquadro prendi tutto quello che vuoi.

| Luce | Significato |
| :---: | --- |
| 🟢 | installato |
| 🟡 | installato ma spento: la sua riga ha un `#` |
| 🟠 | manca un pezzo: reinstallalo |
| ⚪ | non installato |

Con **△** si apre la scheda: versione, autore, descrizione, README, QR della pagina del progetto, conflitti e le tue note. `config.txt` viene scritto **solo dopo** che ogni file è stato scaricato e copiato.

I **prerequisiti** sono nella scheda, sotto i pezzi del plugin: 🟩 c'è già, 🟧 arriva insieme. ioPlus, kuio, QuickMenuReborn e gli altri si installano da soli, anche per le app. Hanno anche una categoria loro, **Librerie**: prima di toglierne una, l'app dice a chi serve.

➡️ [Lista completa dei plugin](docs/PLUGINS.md)

### Conflitti: prima, non dopo

<img src="docs/manual/group-it.png" alt="Un gruppo di plugin tra cui scegliere" width="46%" align="right">

Due plugin che fanno lo stesso lavoro sono la causa più comune dei blocchi. L'app ne conosce quasi trecento coppie:

- 🔴 **certo**: lo dice l'autore, o si è visto sulla console
- ⚠️ **possibile**: segnalato da qualcuno, o mai provato. Leggi il motivo e decidi tu

Se accendi un plugin che litiga con uno già attivo, l'avviso arriva **prima**.

➡️ [Tutti i conflitti, con il motivo](docs/CONFLICTS.md)

<br clear="right">

### Plugin installati, e il loro ordine

<table><tr>
<td width="50%"><img src="docs/manual/manager-it.png" alt="Plugin installati"></td>
<td width="50%"><img src="docs/manual/order-it.png" alt="Spostare un plugin"></td>
</tr><tr>
<td><b>Accendi, spegni, togli.</b> Ogni riga di <code>config.txt</code>, anche dei plugin che il catalogo non conosce, con sotto a cosa serve.</td>
<td><b>△ Sposta.</b> Su e giù portano con sé il plugin, L e R lo mandano in cima o in fondo. Se il suo autore lo vuole altrove, l'app te lo dice.</td>
</tr></table>

> [!TIP]
> L'ordine conta soprattutto in `*KERNEL`: **Tai Zeppelin** per primo, poi i driver delle memorie, poi il resto. Dove l'autore di un plugin chiede un posto preciso, ci pensa l'app.

### Macchina del tempo

<img src="docs/manual/time-it.png" alt="La macchina del tempo" width="52%" align="right">

Ogni modifica di `config.txt` resta in un elenco, **chiunque l'abbia fatta**: AutoPlugin, un'altra app, tu dal PC. Di ognuna vedi cosa è entrato e cosa è uscito. Aprine una per sapere cosa cambierebbe, e tornaci.

Tiene le ultime 40. Con Tai Zeppelin, quelle con l'*avvio riuscito* hanno un segno verde. Tornare indietro cambia solo `config.txt`: file e app restano dove sono.

<br clear="right">

### File di configurazione e recupero

<img src="docs/manual/config-it.png" alt="File di configurazione e recupero" width="46%" align="right">

- **Controllo automatico** a ogni avvio: righe scritte male, doppioni, sezioni sbagliate, `henkaku.suprx` mancante, ordine. Ripara dopo un backup e ti dice cosa ha fatto
- **Profili**: fino a 20 copie complete di `config.txt`, con un nome
- **Editor diretto** di `config.txt` e `boot_config.txt`, riga per riga
- **Ripristina** il file di prima dell'ultima modifica

<br clear="right">

> [!CAUTION]
> `boot_config.txt` si legge **prima di tutto**: un errore lì non si salta tenendo premuto L. Le righe di sistema sono bloccate; aggiungi un plugin alla volta.

### Speciale: Tai Zeppelin

<p align="center"><a href="zeppelin/README.md"><img src="docs/logo/tai-zeppelin.png" alt="Tai Zeppelin" width="520"></a></p>

Il pronto soccorso che si apre **prima degli altri plugin**. Tieni premuto **Quadrato** mentre la Vita si avvia (grafica) o **R + Quadrato** (testo). Se un avvio è andato male, si apre da solo.

```mermaid
flowchart TD
  A(["⚡ Accensione"]) --> B["Ensō e boot_config.txt"] --> C["taiHEN legge config.txt"] --> Z{{"🛟 Tai Zeppelin"}}
  Z -->|"tutto bene"| K["Gli altri plugin di *KERNEL"] --> M["*main: la LiveArea"] --> OK(["✅ Si gioca"])
  Z -->|"l'ultimo avvio si è fermato"| D["Diagnosi: cosa, perché, come si corregge"]
  D --> R["Correggi · Salta · Solo memorie · Senza plugin"] --> K
  M -.->|"se qualcosa si blocca"| L[["Il log dice quale, al prossimo avvio"]]
  L -.-> Z
```

<table><tr>
<td width="50%"><img src="docs/manual/zeppelin-stuck-it.png" alt="La prima pagina dopo un avvio fallito"></td>
<td width="50%"><img src="docs/manual/zeppelin-issues-it.png" alt="I problemi, uno per uno"></td>
</tr></table>

| Se il plugin non parte perché... | Tai Zeppelin te lo dice così |
| --- | --- |
| il file non c'è | è stato cancellato, spostato o scritto male |
| è su una memoria non ancora pronta | i plugin vanno in `ur0:tai` |
| gliene serve un altro | quale, e se è spento o si carica troppo tardi |
| litiga con uno acceso | con chi, e il motivo |
| è nuovo | non c'era nell'ultima config partita bene |

Sa le stesse cose di AutoPlugin, perché è AutoPlugin a scriverle per lui. In più: file manager, memorie come chiavetta USB, controllo della SD, editor dei config, ritorno all'ultima config partita bene, **caccia al plugin** che dà problemi. ➡️ [Il manuale di Tai Zeppelin](zeppelin/README.md)

### Nati qui

| | | |
| :---: | --- | --- |
| <img src="docs/logo/icon-zeppelin.png" width="56" alt=""> | [**Tai Zeppelin**](zeppelin/README.md) | Recupero e log prima dei plugin |
| <img src="docs/logo/icon-settingsdeploy.png" width="56" alt=""> | [**SettingsDeploy**](settingsdeploy/README.md) | Gli strumenti di VitaDeploy di SKGleba dentro le Impostazioni della Vita. Beta |
| <img src="docs/logo/icon-rtexplorer.png" width="56" alt=""> | [**Esplora Risorse**](explorer/README.md) | Un file manager nelle Impostazioni della Vita. Beta |

---

<a id="s-apps"></a>
<p align="center"><img src="docs/manual/title-apps-it.png" alt="App" height="130"></p>
<p align="center"><img src="docs/manual/open-apps-it.png" alt="Il catalogo app: 1 i tipi, 2 una scheda per app, 3 già presente, 4 a cosa serve" width="100%"></p>

**Catalogo app.** Strumenti, installer di plugin e store, scaricati **dai loro autori**. Una volta al giorno quelle installate da qui vengono portate all'ultima versione; per quelle che avevi già, l'app chiede una volta sola.

<a href="umao/README.md"><img src="umao/docs/logo/icon-umao.png" alt="UMAO!" width="84" align="left"></a>

**[UMAO!](umao/README.md)** Fatta qui. I giochi su `uma0:` partono senza cambiare memoria: giochi PS Vita, homebrew, PSP e PS1, ognuno con la sua bolla. È tra gli strumenti.

<br clear="left">

**PKGj.** Scarica i database TSV e ne modifica la configurazione.

### Gestione giochi e app

<img src="docs/manual/appman-it.png" alt="Gestione giochi e app" width="46%" align="right">

Tutto quello che c'è su `ux0:`, `uma0:` e le altre memorie, bolle o no.

| Puoi | |
| --- | --- |
| **Salvataggi** | creare backup e ripristinarli |
| **Aggiornamenti e mod** | spegnerli senza cancellarli |
| **Copiare** | tenere una seconda copia su un'altra memoria |
| **Spostare** | trasferire un titolo su un'altra memoria, anche più titoli insieme |
| **VPK** | farne uno da un homebrew, con i suoi dati |

<br clear="right">

> [!IMPORTANT]
> I salvataggi copiati in `ux0:data/AUTOPLUGRT/saves` funzionano sulla stessa Vita. UMAO! crea automaticamente backup dei salvataggi Vita, PSP e PS1 quando AutoPlugin Rt:3 viene riaperto dopo una sessione di gioco, solo se sono cambiati. I backup Adrenaline sono raccolti sotto `PSP-<TITLE_ID>` e `PS1-<DISC_ID>`; il ripristino in-app per questi due tipi non è ancora disponibile. Le bolle-collegamento UMAO! restano su `ux0:` e sono escluse intenzionalmente dalle normali operazioni di copia e spostamento.

---

<a id="s-games"></a>
<p align="center"><img src="docs/manual/title-games-it.png" alt="Giochi" height="130"></p>
<p align="center"><img src="docs/manual/open-games-it.png" alt="Plugin per gioco: 1 catalogo o i tuoi giochi, 2 app ufficiali riportate in vita, 3 trovati sulla tua Vita, 4 stato, 5 solo i giochi che hai" width="100%"></p>

Risoluzione HD, 60 fotogrammi, traduzioni, server alternativi: molti plugin valgono per **un gioco solo**. Qui li trovi partendo dal gioco, non dal plugin.

- **Per i tuoi giochi**: quelli trovati sulla console, con i plugin adatti alla loro versione
- **App ufficiali riportate in vita**: programmi Sony spenti che la scena ha fatto ripartire
- **Catalogo**: tutti i giochi che hanno almeno un plugin

### UMA0! Toolset

<img src="docs/manual/uma0-it.png" alt="UMA0! Toolset" width="46%" align="right">

La prima riga di Giochi. Avvia da `uma0:` quello che c'è sopra, **senza scambiare le memorie**: giochi PS Vita, homebrew, PSP e PS1. È tutto [UMAO!](umao/README.md) dentro AutoPlugin: non serve installare altro.

- In alto dice **che memoria è uma0** e quanto è grande: memory card Sony, microSD su SD2Vita, memoria USB
- **X** avvia un gioco: la bolla e il plugin, se mancano, vengono preparati prima
- **Triangolo** apre la scheda: copia intera su ux0, controllo della copia e della licenza, plugin per quel gioco
- **START**: metodo A o B per i giochi cifrati, ricerca, ordine, diagnosi
- Se i plugin sono cambiati e manca il riavvio, lo dice prima di avviare

Eliminare una bolla cancella anche i salvataggi su ux0. PSP e PS1 richiedono Adrenaline e la bolla di avvio di RetroFlow.

> [!TIP]
> Un plugin per un gioco finisce sotto il **suo ID** (`*PCSB00245`), quindi non rallenta e non disturba il resto della console.

---

<a id="s-psp"></a>
<p align="center"><img src="docs/manual/title-psp-it.png" alt="PSP" height="130"></p>
<p align="center"><img src="docs/manual/open-psp-it.png" alt="Adrenaline in un colpo: 1 la ricetta, 2 spunta ciò che vuoi, 3 ciò che c'è si salta, 4 avvia" width="100%"></p>

**Adrenaline** fa girare PSP e PS1 sulla Vita. Prepararla a mano vuol dire app, firmware, una riga in `config.txt`, un plugin DRM e un modulo per le bolle. Qui è una lista di spunte.

| Quale? | Per chi | Note |
| --- | --- | --- |
| **Adrenaline 7** (TheFloW) | vuole la più provata | quella del suo autore originale |
| **Adrenaline 8** (isage) | vuole le novità | ancora in sviluppo |
| **Adrenaline 8 con ARK-5** | vuole il firmware ARK | avvia ARK-5 al posto del suo |

Ne può esistere una sola alla volta.

- **AdrBubbleBooter**: bolle nella LiveArea che aprono direttamente un gioco PSP o PS1
- **Plugin PSP**: vanno in `pspemu/seplugins`, con le righe giuste in `vsh.txt`, `game.txt` e `pops.txt`. Chiudi e riapri Adrenaline per applicarli
- **661.PBP**: il firmware dal server di Sony, se il download di Adrenaline non va

---

<a id="s-console"></a>
<p align="center"><img src="docs/manual/title-console-it.png" alt="Console" height="130"></p>
<p align="center"><img src="docs/manual/open-console-it.png" alt="SD2Vita: 1 la console, 2 le memorie, 3 il driver, 4 memoria più veloce, 5 cosa comporta" width="100%"></p>

L'officina. Tutto quello che riguarda la macchina, non i singoli plugin.

### Le memorie, una volta per tutte

| Nome | Cos'è | Cosa ci sta |
| :---: | --- | --- |
| `ux0:` | la memoria principale | giochi, app, salvataggi |
| `ur0:` | la memoria interna | sistema e plugin: `ur0:tai` |
| `uma0:` | una seconda memoria | SD2Vita, USB, o la scheda Sony se la microSD è `ux0:` |
| `imc0:` / `xmc0:` | memoria interna / scheda Sony | dipende dal driver |
| `gro0:` / `grw0:` | la cartuccia | il gioco, i suoi dati |

> [!IMPORTANT]
> **Un solo driver** per la microSD: StorageMgr **oppure** YAMT. Prima di farla diventare `ux0:`, copiaci sopra tutto `ux0:` della scheda Sony.

### Il resto dell'officina

| Voce | A cosa serve |
| --- | --- |
| **Salvataggi** | Quelli di tutti i giochi: copia, ripristina, elimina copie |
| **Cura della console** | Batteria, file inutili, cartelle rimaste da giochi tolti, blocchi di avvio |
| **Schermo e velocità** | Sharpscale, VitaBrightEX, CPU Tweaks, zona morta delle levette |
| **Avvio e LiveArea** | Animazione e suono di boot, avviso, app all'accensione, colore dell'onda |
| **Quick Menu, QuickLauncher** | Quale menu usare, i suoi tasti, quali app mostra |
| **File di impostazioni** | Le opzioni dei plugin, un campo per volta |
| **Velocità delle memorie** | Scrive 24 MB, li rilegge e li confronta |
| **Rapporto dell'ultimo avvio** | Cosa è successo a ogni plugin. Una riga rossa si apre e dice il **perché** |
| **Log dei plugin** | Il primo posto dove guardare quando uno non va |

### Le lezioni

<img src="docs/manual/know-it.png" alt="Guide e conoscenze" width="46%" align="right">

*Guide & know-how*: otto pagine da leggere sulla console, in ordine, con il segno di quelle già lette.

1. [Da dove si comincia](AUTOPLUG2/know/ITALIAN/start.md)
2. [Muoversi nell'app](AUTOPLUG2/know/ITALIAN/app.md)
3. [Come funziona config.txt](AUTOPLUG2/know/ITALIAN/config.md)
4. [Plugin che non vanno d'accordo](AUTOPLUG2/know/ITALIAN/together.md)
5. [Le memorie e i loro nomi](AUTOPLUG2/know/ITALIAN/memories.md)
6. [I file che incontrerai](AUTOPLUG2/know/ITALIAN/files.md)
7. [Tirarne fuori il massimo](AUTOPLUG2/know/ITALIAN/boost.md)
8. [La Vita non si avvia](AUTOPLUG2/know/ITALIAN/recovery.md)

<br clear="right">

---

<a id="s-settings"></a>
<p align="center"><img src="docs/manual/title-settings-it.png" alt="Impostazioni" height="110"></p>
<p align="center"><img src="docs/manual/open-settings-it.png" alt="Le impostazioni: 1 temi e home, 2 nove temi, 3 sinistra e destra, 4 suoni, 5 pannello rapido" width="100%"></p>

| Gruppo | Cosa trovi |
| --- | --- |
| **Lingua e testo** | 11 lingue, dimensione e tipo di carattere |
| **Stile e grafica** | Temi, stile ed effetti della home, sfondo, suoni, animazione di avvio |
| **Controlli** | Mappa dei tasti, tocco, levette |
| **Questa console** | Nasconde ciò che non va sul tuo modello e firmware |
| **Aggiornamenti** | Automatici all'avvio, a mano, ritorno alla versione precedente |
| **Aiuto** | Lezioni, newsletter, le tue note, resoconto errori, crediti |

### Come si aggiorna

```mermaid
flowchart LR
  A["Apri l'app"] --> B{"Versione nuova?"}
  B -->|no| F(["Avanti"])
  B -->|sì| C["Scarica solo<br>i file cambiati"] --> D["Li controlla<br>uno per uno"] --> E["Installa e riparte"] --> F
  D -->|"qualcosa non torna"| G["Usa il pacchetto intero"] --> E
```

Se una versione nuova non arriva alla home per due volte, l'app torna da sola a quella di prima.

> [!NOTE]
> **Resoconto errori** scrive `ux0:data/AUTOPLUGRT/report.txt` con versioni, plugin, file config e ultimi errori. Leggilo prima di mandarlo: contiene l'elenco dei tuoi plugin e gli ID dei tuoi giochi. **Segnala un problema** crea un QR che apre la segnalazione già scritta.

---

## Pronto soccorso

```mermaid
flowchart TD
  S(["La Vita non parte"]) --> Z{"Tai Zeppelin<br>si apre?"}
  Z -->|sì| Z1["Leggi cosa e perché,<br>poi Correggi o Salta"] --> OK(["✅"])
  Z -->|no| L{"Parte tenendo<br>premuto L?"}
  L -->|sì| L1["Plugin > File di configurazione e recupero ><br>Ripristina il config.txt precedente"] --> OK
  L -->|no| SM["Safe Mode: spenta,<br>R + PS + accensione per 5 secondi"]
```

| Problema | Cosa fare |
| --- | --- |
| Si blocca o si riavvia all'accensione | Tieni premuto **L**, apri l'app, ripristina il `config.txt` precedente |
| Non sai quale plugin è | Tai Zeppelin > *Diagnosi*, oppure *Avvio > Trova il plugin che dà problemi* |
| L non aiuta | La causa può essere in `boot_config.txt`: Tai Zeppelin, **Triangolo** |
| La Vita vuole formattare la SD | Tai Zeppelin > *Memoria e SD > Controlla la SD*, prima di dire sì |
| Un plugin non si scarica | Controlla la Wi-Fi. Se un download fallisce, nel config non viene scritto nulla |

> [!CAUTION]
> In Safe Mode non formattare la scheda se non ne hai una copia.

---

## Biblioteca

| Pagina | Contenuto |
| --- | --- |
| 📖 [Guida in italiano](docs/GUIDA.it.md) · [User guide](docs/GUIDE.md) | Ogni funzione, voce per voce |
| 🧩 [Lista dei plugin](docs/PLUGINS.md) | Tutto il catalogo con descrizioni e link agli autori |
| ⚔️ [Conflitti](docs/CONFLICTS.md) | Chi non va con chi, perché, e dove è scritto |
| 🗞️ [Changelog](CHANGELOG.md) | Cosa è cambiato, versione per versione |
| 🛟 [Tai Zeppelin](zeppelin/README.md) · [SettingsDeploy](settingsdeploy/README.md) · [Esplora Risorse](explorer/README.md) | I plugin nati qui |
| 🛠️ [Sviluppo](docs/DEVELOPMENT.md) | Com'è fatta l'app, come si costruisce e si prova |
| 🙏 [Crediti](docs/CREDITS.md) | Tutti gli autori |

<details>
<summary><b>Dove tiene le sue cose</b></summary>

| Percorso | Contenuto |
| --- | --- |
| `ur0:tai/` | Plugin e file config |
| `ur0:tai/zeppelin/` | Log degli avvii, copie dei config, correzioni fatte |
| `ux0:data/AUTOPLUGRT/` | Impostazioni, backup, salvataggi, download, note |
| `ur0:data/AUTOPLUGRT/profiles` | I profili di `config.txt` |
| `ux0:data/vbam/` | Le tue animazioni e i tuoi suoni di boot |

</details>

<details>
<summary><b>Piccolo dizionario</b></summary>

| Parola | Vuol dire |
| --- | --- |
| **HENkaku / Ensō** | Ciò che permette gli homebrew. Con Ensō resta attivo dopo ogni riavvio |
| **taiHEN** | Il programma che carica i plugin |
| **Bolla** | L'icona rotonda di un'app nella LiveArea |
| **VPK** | Il pacchetto con cui si installa un homebrew |
| **SD2Vita** | L'adattatore che mette una microSD nello slot dei giochi |
| **rePatch** | Un plugin che sostituisce i file di un gioco senza toccarlo |
| **Title ID** | Il codice di un gioco, come `PCSB00245` |

</details>

---

## Colophon

App originale di **TheHeroGAC**, **gdljjrod** e **DevDavisNunez** (ONElua Team). Rintromped by **sirpips [SPDW Factory Lab]**. Ogni plugin appartiene al suo autore. Una volta al giorno il progetto guarda AutoPlugin2 e ne riprende i plugin nuovi.

Licenze: consulta [la verifica di provenienza e licenza](docs/LICENSING.md). Il repository contiene componenti con licenze distinte; non viene dichiarata una licenza generale per il materiale AutoPlugin2 ereditato finché la sua provenienza non sarà chiarita. Plugin e applicazioni di terze parti mantengono i propri termini.

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/logo/spdw-factory-autoplugin-dark.png"><img src="docs/logo/spdw-factory-autoplugin-light.png" alt="SPDW Factory" width="260"></picture></p>
