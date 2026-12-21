# Bluetooth Turbo 0.2.0

Migliora la riproduzione Bluetooth, riduce la coda audio, mostra batteria/codec delle cuffie e aggiunge una pagina dedicata in Impostazioni.

**Pacchetto base:** installa sempre insieme:
- `bluetoothturbo_kernel.skprx` sotto `*KERNEL`;
- `bluetoothturbo.suprx` sotto `*main`;
- `bluetoothturbo_settings.suprx` sotto `*NPXS10015`.

I tre file vengono installati come un'unica scheda nel portale. Dopo il riavvio, apri Impostazioni → Dispositivi → Bluetooth Turbo. Per mostrare batteria e microfono del dispositivo, rimuovi e abbina di nuovo le cuffie già associate prima dell'installazione.

**Codec opzionali:** AAC, aptX e LDAC sono voci separate nel catalogo. Installa prima il pacchetto base e poi solo i moduli che ti servono. aptX HD e LDAC Adaptive sono sperimentali e non sono testati su una gamma ampia di cuffie.

**Compatibilità:** firmware 3.60–3.74; l'autore ha effettuato test hardware su una PS Vita 1000 con 3.60. Le altre versioni firmware e i modelli non sono stati verificati su console dall'autore. La tua 1000 con 3.65 rientra nell'intervallo dichiarato, ma non è stata testata fisicamente in questa release.

Il plugin è MIT; i moduli codec sono port di encoder open-source con licenza Apache 2.0 e sono distribuiti senza garanzia né endorsement dei titolari dei codec.
