# VitaStream 2.5

**Funzione:** espone la PS Vita al PC come dispositivo video USB UVC e consente lo streaming audio lossless.

**Installazione:** il portale copia `vitastream.skprx` in `ur0:tai/` e lo registra sotto `*KERNEL`. Mantieni un solo plugin video USB/UDCD attivo.

**Conflitti:** VitaStream non va caricato insieme a VitaCam, VitC o alle varianti UDCD UVC. Il portale blocca l'installazione quando rileva le voci note in conflitto.

**v2.5:** corregge il riavvio della Vita durante il passaggio USB a VitaShell, usando l'handoff UDCD prima che VitaShell fermi il bus. È particolarmente utile per il trasferimento USB, ma non equivale a una certificazione su tutti i modelli e firmware.

La validazione runtime documentata dall'autore copre una Vita OLED con firmware 3.60; gli altri modelli/firmware non vanno considerati testati solo perché supportati dalla matrice offline.
