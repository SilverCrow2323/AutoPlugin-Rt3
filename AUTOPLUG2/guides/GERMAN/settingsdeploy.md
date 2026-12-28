# SettingsDeploy 1.1

## Wofür es da ist

Bringt das Menü von VitaDeploy (von SKGleba) in die Einstellungen der Vita, als letzten Eintrag: **VitaDeploy**.

## Benutzung

- **Install HENkaku** öffnet den Browser auf jailbreak.psp2.dev
- **File Manager**, **Install a Different OS**, **App Downloader**: VitaDeploy öffnet sich und erledigt es
- **Miscellaneous**: SD2Vita auf grw0:, Formatieren, interne Speicherkarte, Akku, Lautstärkegrenze, Demomodus

## 1.1

- Die Einträge meldeten, VitaDeploy fehle, obwohl es installiert war: Die Einstellungen dürfen nicht in den Ordner einer App sehen. Jetzt sieht der Kernel nach.
- Die Kernelteile von VitaDeploy, von SKGleba, sind dabei: SD2Vita auf grw0:, Akku, Lautstärkegrenze und Formatieren gehen ohne die App. Andere Firmware, App Downloader und interne Karte öffnen sie weiterhin.
- File Manager öffnet VitaShell. Klappt etwas nicht, steht in der Meldung die Nummer der Konsole.

Entwickelt und getestet auf einer PS Vita 1000 (OLED), 3.65 Ensō. Noch in Entwicklung: Die Neuheiten müssen noch auf der Konsole erprobt werden. Startet die Vita nicht, beim Einschalten L halten.

## Achtung

Die Kernelteile von VitaDeploy, von SKGleba, sind dabei: SD2Vita auf grw0:, Akku, Lautstärkegrenze und Formatieren gehen ohne die App. Andere Firmware, App Downloader und interne Karte öffnen sie weiterhin. Einträge mit **!** können Speicher löschen oder die Firmware ändern: Sie gehen erst, wenn *I Know What I Am Doing* an ist. Getestet und funktioniert auf PS Vita 1000 (OLED), 3.65 Ensō. Fehlt der Eintrag: die zwei Zeilen in config.txt prüfen und die Vita neu starten.

## Dateien

| Datei | Abschnitt |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
