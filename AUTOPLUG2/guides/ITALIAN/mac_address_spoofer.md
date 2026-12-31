# Mac address spoofer

> Questa spiegazione è di SPDW Factory, non dell'autore: il README originale non è reperibile.

## A cosa serve

Plugin kernel per falsificare l'indirizzo MAC della Vita. Non combinarlo con randomize-mac e considera le conseguenze su rete e router.

L'indirizzo MAC è il numero con cui la rete riconosce la console. Cambiandolo, il router la vede come un altro apparecchio: se hai filtri o un IP fisso legato al MAC, vanno rifatti.

## Come si usa

- Installalo e riavvia la console: da lì in poi lavora da solo

## Attenzione

Non usarlo insieme a: randomize-mac.

Se la Vita non si avvia, accendila tenendo premuto L: i plugin di config.txt vengono saltati.

## File

| File | Sezione |
| --- | --- |
| ur0:tai/mac_address_spoofer.skprx | *KERNEL |
