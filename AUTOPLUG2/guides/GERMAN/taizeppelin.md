# Tai Zeppelin 3.0

## Was es macht

Ein Menü, das sich vor den anderen Plugins öffnet, und ein Protokoll der geladenen Plugins bei jedem Start.

## Benutzung

Beim Start der Vita Quadrat (Grafik) oder R + Quadrat (Text) halten, um es zu öffnen. Im Menü kannst du ohne Plugins starten, ein Plugin auslassen, es in config.txt abschalten, wählen, was für diesen Start auf ux0: liegt, die Protokolle lesen, neu starten oder ausschalten.

Stoppt ein Plugin den Start, öffnet sich das Menü beim nächsten Mal von selbst und startet nach 20 Sekunden ohne dieses Plugin. In der App stehen die Protokolle auf der Seite für config.txt.

## 3.0

- Das Menü hat Abschnitte: Start, Diagnose, Plugins, config.txt und boot_config.txt, Dateien, Speicher und SD, Optionen.
- Zu jedem Problem sagt es, was nicht stimmt, warum und was die Reparatur tut: fehlende Datei, nötiges Plugin aus, falsche Reihenfolge, Konflikt, andere Firmware, neues Plugin seit dem letzten guten Start.
- Es weiß, was AutoPlugin weiß: Namen, Beschreibungen, Konflikte mit Grund, Reihenfolge. AutoPlugin schreibt es bei jedem Öffnen.
- Es öffnet sich selbst nach einem Start, den ein Plugin stoppte, der auf einem stehenden Bild blieb, zweimal nicht fertig wurde oder neue Fehler hatte.
- Ohne Antwort repariert es config.txt, wo es sicher ist, und ein Plugin, das zwei Starts stoppte, geht aus. Immer mit Kopie. In den Optionen abschaltbar.
- Dreieck auf einem Plugin verschiebt es mit hoch und runter. Ebenso in AutoPlugin in der Plugin-Verwaltung.
- Quadrat öffnet config.txt, Dreieck boot_config.txt, Zeile für Zeile änderbar. In boot_config.txt sind Systemzeilen gesperrt.
- Nach jedem guten Start bleibt eine Kopie von config.txt: Eine Zeile holt sie zurück, eine andere nimmt die letzte Änderung zurück.
- Das störende Plugin finden: bei jedem Start die Hälfte der Plugins, bis es einen Namen hat.
- Dateimanager vor den Plugins: kopieren, verschieben, umbenennen, löschen, neuer Ordner, Text lesen. Links und rechts springen eine Seite.
- Speicher und SD macht, was EmergencyMount tat: die Speicher als USB-Laufwerk am PC. Außerdem prüft es eine SD, die die Vita formatieren will, und kann sie bei jedem Start als ux0: halten.

Entwickelt und getestet auf einer PS Vita 1000 (OLED), 3.65 Enso. Noch in Entwicklung: Die Neuheiten müssen noch auf der Konsole erprobt werden. Startet die Vita nicht, beim Einschalten L halten.

## Achtung

Auf einer PS Vita 1000 mit 3.65 Enso getestet. Es sieht nur Plugins aus config.txt, die nach ihm kommen, nicht die aus boot_config.txt. Auch L überspringt es. Auf PlayStation TV gibt es kein Menü: es lässt nur das Plugin aus, das den letzten Start gestoppt hat.

Wenn die Vita nicht startet, schalte sie mit gedrücktem L ein: Die Plugins der config.txt werden übersprungen.

## Dateien

| Dateien | Abschnitt |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
