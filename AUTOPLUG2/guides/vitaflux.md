# VitaFlux Night Light 0.0.5

**Funzione:** filtro caldo per lo schermo PS Vita, con interruttore e slider nel Quick Menu, modalità 24/7 o pianificazione oraria nelle Impostazioni.

**Requisito obbligatorio:** QuickMenuReborn v2.5 già installato e funzionante.

Il portale distribuisce i tre componenti:
- `vitaflux.skprx` in `ur0:tai/`, sotto `*KERNEL`;
- `vitaflux_settings.suprx` in `ur0:tai/`, sotto `*NPXS10015`;
- `vitaflux.suprx` nella cartella QuickMenuReborn (`ux0:QuickMenuReborn/` se esiste, altrimenti `ur0:QuickMenuReborn/`). Non inserirlo in `config.txt`.

Non combinare VitaFlux con VitaBright o altri plugin che modificano la matrice colore del display. Su PS Vita 1000 OLED la funzione Night Backlight non può agire sulla retroilluminazione (che non esiste); usa la regolazione Dim.

La pagina dello sviluppatore segnala test su Vita 2000 e test da parte di utenti su Vita 1000, firmware 3.60 e 3.65. Non è previsto il supporto PS TV.
