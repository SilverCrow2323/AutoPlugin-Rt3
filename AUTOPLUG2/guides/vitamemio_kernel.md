# vita-memio 1.6.0

**Funzione:** ottimizza le operazioni di lettura e scrittura su microSD SD2Vita e memory card Sony, con read-ahead adattivo e overlay in gioco.

Il pacchetto contiene:
- vitamemio_kernel.skprx — modulo kernel principale
- vitamemio_hud.skprx — componente HUD copiato in ur0:tai/, non registrato come voce taiHEN autonoma
- vitamemio.suprx — componente impostazioni in NPXS10015

**Conflitto noto:** non utilizzare insieme a Vita Turbo Storage. Evita installazioni sovrapposte di plugin di accelerazione storage e verifica con attenzione il funzionamento del tuo schema YAMT/SD2Vita prima di considerare la configurazione definitiva.
