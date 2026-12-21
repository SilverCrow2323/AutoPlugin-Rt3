# vita-memio 1.6.0

**Funzione:** ottimizza le letture e scritture su microSD SD2Vita e memory card Sony, con read-ahead adattivo, caching e overlay in gioco.

**Il pacchetto contiene tre file da sostituire insieme in `ur0:tai/`:**
- `vitamemio_kernel.skprx` — modulo kernel, registrato sotto `*KERNEL`
- `vitamemio_hud.skprx` — HUD, caricato automaticamente dal modulo principale
- `vitamemio.suprx` — impostazioni in Settings, registrato sotto `*NPXS10015`

Dopo l'installazione riavvia e attiva le schede utilizzate in **Impostazioni → Dispositivi → vita-memio**. Per l'overlay in gioco usa **SELECT + DESTRA**.

**Aggiornamento:** disattiva Driver nelle impostazioni, riavvia, sostituisci sempre tutti e tre i file, elimina `ur0:data/vita-memio/` e `ux0:data/vita-memio/` per ripartire con i dati predefiniti, poi riavvia e riattiva lo storage.

**Conflitto:** non usare insieme a Vita Turbo Storage. Prima di installare, fai un backup delle schede. L'autore segnala un test su PS Vita PCH-1000 con firmware 3.65; la versione 1.6.0 è indicata come più sicura nei riavvii e introduce la gestione della memoria kernel Full/Medium/Low.
