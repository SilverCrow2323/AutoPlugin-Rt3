# CPU Tweaks 2.0.1

**Funzione:** abilita i prefetcher hardware Cortex-A9 e PL310 della PS Vita.

**Compatibilità:** firmware 3.60–3.74. Il progetto dichiara test su console retail 3.60; su 3.65 è prudente procedere in modalità singolo avvio.

## Installazione e primo avvio

- Il portale copia cpu_tweaks.skprx e cpu_tweaks.ini in ur0:tai/.
- Il file incluso parte con enable = once: applica la configurazione per un solo avvio e poi si disattiva automaticamente.
- Verificata la stabilità, si può modificare manualmente ur0:tai/cpu_tweaks.ini e impostare enable = on.
- Ogni modifica richiede un riavvio.

Non attivare il benchmark senza aver letto la documentazione upstream: il test può provocare un riavvio automatico dopo una pausa durante il boot.
