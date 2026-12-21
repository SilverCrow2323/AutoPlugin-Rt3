# Vita Plugin Hub — guide locali

Le guide mostrate con **△ [Guide]** sono file Lua locali inclusi nell'applicazione.
Non vengono scaricate al volo: il tasto Triangolo compare soltanto quando esiste
una guida valida per il plugin selezionato.

## Posizione e nome

Salvare le guide in questa cartella:

`AUTOPLUG2/resources/plugin_guides/`

Il nome viene derivato dal percorso principale del plugin, in minuscolo e senza
estensione. Esempi:

| Plugin | File guida |
| --- | --- |
| `repatch.skprx` | `repatch.lua` |
| `0syscall6.skprx` | `0syscall6.lua` |
| `QuickMenuReborn.suprx` | `quickmenureborn.lua` |

Le guide devono restituire una tabella Lua con `return { ... }`. Consultare
`template.lua` per uno scheletro pronto da copiare.

## Formato supportato

- `title`: intestazione della finestra, mostrata come `[Guide] Nome`.
- `subtitle`: introduzione breve.
- `sections`: sequenza di blocchi.
- Ogni blocco può avere `heading`, `text`, `table`, `chart`, `image`,
  `caption`.

Le tabelle usano `columns` e `rows`. I grafici usano `title` e `values`,
con `label` e `value` per ogni barra. Le immagini possono stare nella stessa
cartella della guida oppure in un percorso relativo a `resources/`.

Esempio di sezione:

```lua
{
    heading = "Destinazioni",
    text = "Spiegazione del percorso di installazione.",
    table = {
        columns = {"Sezione", "File"},
        rows = {
            {"KERNEL", "plugin.skprx"},
            {"main", "plugin.suprx"}
        }
    },
    chart = {
        title = "Esempio di valori",
        values = {
            {label = "A", value = 3},
            {label = "B", value = 7}
        }
    },
    image = "screenshot-esempio.png",
    caption = "Didascalia dello screenshot."
}
```

## Regole editoriali

Le guide devono essere specifiche del plugin e verificabili. Indicare firmware
supportati, prerequisiti, destinazioni, conflitti, procedura di installazione,
configurazione e disinstallazione. Evidenziare rischi e incompatibilità; non
presentare una preferenza personale come requisito universale. Usare immagini
proprie o riutilizzabili e mantenere gli screenshot leggibili sul display Vita.

Non aggiungere una guida generica solo per far comparire il triangolo: il comando
deve indicare la presenza di contenuto reale e utile.
