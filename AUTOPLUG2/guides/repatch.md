# rePatch

**Autore nel catalogo:** dots-tb · **Versione nel catalogo:** v3.0 · **Tipo:** modulo kernel.

![rePatch](../screenshots/REPATCH.png)

## Funzione

rePatch permette di sostituire o integrare file dei giochi tramite una cartella dedicata sulla memoria `ux0:`. È utilizzato per patch di traduzione, modifiche e contenuti sostitutivi.

Il plugin non contiene le patch dei singoli giochi: i file vanno ottenuti separatamente e devono corrispondere al titolo corretto.

## Installazione del modulo

| Elemento | Destinazione |
| --- | --- |
| Plugin | `ur0:tai/repatch.skprx` |
| Sezione taiHEN | `*KERNEL` |
| Contenuti delle patch | `ux0:rePatch/` |

Installa il modulo dal portale e riavvia la console. Il portale installa il componente kernel; non scarica automaticamente le patch dei giochi.

## Struttura dei contenuti

Crea `ux0:rePatch/` e una sottocartella con il Title ID esatto del gioco. Inserisci lì i file della patch rispettando la struttura interna fornita dal suo autore.

| Percorso di esempio | Significato |
| --- | --- |
| `ux0:rePatch/` | Cartella principale |
| `ux0:rePatch/PCSG00351/` | Patch del titolo con Title ID `PCSG00351` |
| `ux0:rePatch/PCSG00351/data/` | File sostitutivi, se previsti dal pacchetto |

## Procedura consigliata

1. Controlla il Title ID del gioco.
2. Leggi le istruzioni della patch specifica.
3. Estrai i file mantenendo la struttura interna delle cartelle.
4. Non rinominare file o directory senza indicazione dell'autore.
5. Avvia il gioco e verifica il risultato.

## Varianti nel catalogo

Nel catalogo sono presenti rePatch standard, rePatch 2.71 e rePatch reLoaded. Non registrare insieme `repatch.skprx`, `repatch_4.skprx` e `repatch_ex.skprx` senza aver verificato quale variante serve al tuo ambiente. La procedura di installazione del catalogo rimuove le altre varianti registrate prima di inserire quella scelta.

## Risoluzione dei problemi

Se la patch non viene applicata, controlla che rePatch sia attivo sotto `*KERNEL`, che la console sia stata riavviata e che il Title ID sia esatto. Controlla anche che la patch sia stata estratta nella cartella prevista, senza un livello di directory aggiuntivo creato accidentalmente dall'archivio.

Se la console non completa l'avvio dopo una modifica alla configurazione, usa il tasto L durante l'avvio per saltare temporaneamente i plugin e correggere `config.txt`.

## Disinstallazione

Il comando Disinstalla del portale rimuove la voce taiHEN del plugin, ma lascia i file binari e i dati utente sulla memoria. La cartella `ux0:rePatch/` può contenere patch di gioco e non viene eliminata automaticamente: rimuovi soltanto le sottocartelle dei titoli che non vuoi più mantenere, dopo averne fatto una copia se necessario.

## Fonte

Documentazione del progetto: https://github.com/dots-tb/rePatch-reDux0
