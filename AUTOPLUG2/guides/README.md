# Guide del Vita Plugin Hub

Le guide integrate sono file Markdown versionati insieme all'applicazione.

## Dove salvarle

- Guide distribuite con AutoPlugin2: AUTOPLUG2/guides/
- Guide personalizzate o aggiornamenti locali: ux0:data/AUTOPLUGIN2/guides/
- Immagini delle guide personalizzate: ux0:data/AUTOPLUGIN2/guides/images/

Il file locale con lo stesso nome ha precedenza su quello integrato. Per esempio, quickmenuplus.md nella cartella dati sostituisce la guida inclusa.

## Formattazione supportata

Titoli Markdown, paragrafi, elenchi, testo in grassetto/corsivo, blocchi di codice e tabelle con righe delimitate da |. Le immagini locali si inseriscono con la sintassi Markdown standard; nei file inclusi è possibile riutilizzare gli screenshot del progetto con un percorso relativo come ../screenshots/QUICKMENU.png.

Le immagini esterne via URL non vengono scaricate automaticamente dal lettore: per affidabilità conviene salvarle localmente nella cartella images e referenziarle con un percorso relativo.

## Aggiungere una guida a un plugin

È possibile aggiungere al record del plugin in plugins/plugins.lua il campo guide = "nomefile.md". Se il campo manca, il lettore cerca automaticamente un file Markdown con il nome del plugin (senza estensione) più .md, per esempio 0syscall6.md. Il triangolo viene mostrato solo quando il file esiste, prima nella cartella dati utente e poi nella cartella guides inclusa.

Le guide devono distinguere tra file del plugin, dipendenze necessarie, configurazioni e applicazioni complementari opzionali. Non descrivere una dipendenza tecnica come app installabile.

## Grafici a barre

Per un grafico semplice usare il blocco `:::bar-chart`; ogni riga contiene
`etichetta | valore numerico` e il blocco termina con `:::`.

```text
:::bar-chart Esempio di confronto
Profilo A | 3
Profilo B | 7
Profilo C | 5
:::
```

I grafici sono adatti a confronti quantitativi semplici. Per configurazioni,
percorsi e compatibilità preferire tabelle, che restano più precise.

## Comandi dal portale

- Nella scheda del plugin, **△** apre la guida in un riquadro sovrapposto; il comando appare soltanto se la guida esiste.
- **X** avvia installazione o reinstallazione. Se è disponibile una companion app, il portale chiede prima se installare anche quella.
- **□** apre la conferma di disinstallazione del plugin.
- Nella lista, **SELECT** aggiunge o rimuove una voce dalla selezione; **START** apre le azioni batch.

La scelta **solo plugin** salta la companion app opzionale. I file e le dipendenze tecniche richieste dal plugin vengono comunque installati: non sono contenuti facoltativi.
