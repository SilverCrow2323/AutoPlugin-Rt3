# I file che incontrerai
VPK, PKG, skprx, rePatch: a cosa serve ognuno.

| File | Cos'è |
| --- | --- |
| .vpk | Un'app homebrew. Si installa da qui o da VitaShell |
| .pkg | Il formato dei giochi e degli aggiornamenti Sony |
| .skprx | Un plugin kernel |
| .suprx | Un plugin per la home, un'app o un gioco |
| .rco | Immagini e pagine che un plugin mostra. Senza, spesso il plugin non fa vedere niente |
| boot_config.txt | Moduli caricati prima di tutto. Un errore qui non si salta con L |

## Cartelle che cambiano un gioco

- `ux0:rePatch/CODICE` sostituisce file di un gioco senza toccarlo. Serve rePatch.
- `ux0:patch/CODICE` è l'aggiornamento di Sony.
- `ux0:addcont/CODICE` contiene i contenuti extra.

:::box info Codici
Ogni gioco ha un codice di nove caratteri, come PCSB00245. È il nome della sua cartella in ux0:app.
:::
