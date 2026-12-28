# SettingsDeploy 1.1

## A cosa serve

Mette il menu di VitaDeploy (di SKGleba) nelle Impostazioni della Vita, come ultima voce: **VitaDeploy**.

## Come si usa

- **Installa HENkaku** apre il browser su jailbreak.psp2.dev
- **Gestore file**, **Installa un altro firmware**, **Scarica app**: VitaDeploy si apre e fa il lavoro
- **Varie**: SD2Vita su grw0:, formattazione, memory card interna, batteria, limite del volume, modalità demo

## 1.1

- Le voci dicevano che VitaDeploy mancava anche se era installato: le Impostazioni non possono guardare nella cartella di un'app. Ora guarda il kernel.
- Le parti kernel di VitaDeploy, di SKGleba, arrivano con il plugin: SD2Vita su grw0:, batteria, limite del volume e formattazione vanno senza l'app. Altro firmware, Scarica app e memory card interna la aprono ancora.
- Gestore file apre VitaShell. Quando qualcosa non va, il messaggio ha il numero dato dalla console.

Fatto e testato su PS Vita 1000 (OLED), 3.65 Ensō. È ancora in fase di sviluppo: le novità di questa versione vanno ancora provate sulla console. Se la Vita non parte, accendila tenendo premuto L.

## Attenzione

Le parti kernel di VitaDeploy, di SKGleba, arrivano con il plugin: SD2Vita su grw0:, batteria, limite del volume e formattazione vanno senza l'app. Altro firmware, Scarica app e memory card interna la aprono ancora. Le voci con **!** possono cancellare memorie o cambiare firmware: funzionano solo dopo aver acceso *So cosa sto facendo*, che si spegne dopo ognuna. Testato e funzionante su PS Vita 1000 (OLED), 3.65 Ensō. Se la voce non compare: controlla le due righe in config.txt e riavvia la Vita.

## File

| File | Sezione |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
