# Build Boot 1.0

## Wofür es da ist

**X** beim Start halten. Ein Menü fragt, wovon gestartet wird; nur vorhandene Speicher stehen darin.

| Menu | |
| --- | --- |
| SD2Vita | SD2Vita wird ux0:, die Sony-Karte uma0: |
| Sony-Speicherkarte | Die Karte wird ux0:, SD2Vita uma0: |
| Interner Speicher | Der interne Speicher wird ux0: |
| Recovery | PS Vita Recovery Menu, falls da, sonst wie man Sonys öffnet |
| Zeppelin | Öffnet Tai Zeppelin 1.2 |
| Neu starten, Ausschalten |  |

## Benutzung

**X** nur für diesen Start, **Quadrat** ab jetzt, **Kreis** normaler Start. Ohne Antwort geht es nach 30 Sekunden weiter.

## Achtung

Es bindet nichts selbst ein: Es schreibt die Einstellungen von StorageMgr, das in config.txt danach kommen muss, oder von YAMT (ein Neustart mehr). Blasen von Apps auf dem anderen Speicher öffnen sich nicht. Kein Menü auf PlayStation TV. Noch nicht auf einer Konsole getestet: config.txt sichern und **L** halten, wenn die Vita nicht startet.

## Dateien

| Datei | Abschnitt |
| --- | --- |
| ur0:tai/buildboot.skprx | *KERNEL |
