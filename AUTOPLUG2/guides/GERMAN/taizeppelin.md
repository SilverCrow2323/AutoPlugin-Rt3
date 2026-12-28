# Tai Zeppelin 2.0

## Was es macht

Ein Menü, das sich vor den anderen Plugins öffnet, und ein Protokoll der geladenen Plugins bei jedem Start.

## Benutzung

Beim Start der Vita Quadrat (Grafik) oder R + Quadrat (Text) halten, um es zu öffnen. Im Menü kannst du ohne Plugins starten, ein Plugin auslassen, es in config.txt abschalten, wählen, was für diesen Start auf ux0: liegt, die Protokolle lesen, neu starten oder ausschalten.

Stoppt ein Plugin den Start, öffnet sich das Menü beim nächsten Mal von selbst und startet nach 20 Sekunden ohne dieses Plugin. In der App stehen die Protokolle auf der Seite für config.txt.

## 2.0

- Beim Start Quadrat für das grafische Menü oder R + Quadrat für das Textmenü halten. In den Optionen oder in AutoPlugin andere Tasten wählen oder eines abschalten.
- Dateimanager vor den Plugins: kopieren, verschieben, umbenennen, löschen, neuer Ordner, Text lesen. Links und rechts springen eine Seite.
- Speicher und SD macht, was EmergencyMount tat: die Speicher als USB-Laufwerk am PC. Außerdem prüft es eine SD, die die Vita formatieren will, und kann sie bei jedem Start als ux0: halten.
- Der Bericht jedes Starts, TAI ZEPPELIN FRONTBERICHT, nennt Tag und Uhrzeit, Nummer, sekundengenaue Zeit und Pfad jedes Plugins, und den Grund unter den gescheiterten.
- Es sucht Plugins, die sich nicht vertragen. henkaku lässt sich nicht mehr versehentlich abschalten.

Entwickelt und getestet auf einer PS Vita 1000 (OLED), 3.65 Ensō. Noch in Entwicklung: Die Neuheiten müssen noch auf der Konsole erprobt werden. Startet die Vita nicht, beim Einschalten L halten.

## Achtung

Auf einer PS Vita 1000 mit 3.65 Ensō getestet. Es sieht nur Plugins aus config.txt, die nach ihm kommen, nicht die aus boot_config.txt. Auch L überspringt es. Auf PlayStation TV gibt es kein Menü: es lässt nur das Plugin aus, das den letzten Start gestoppt hat.

Wenn die Vita nicht startet, schalte sie mit gedrücktem L ein: Die Plugins der config.txt werden übersprungen.

## Dateien

| Dateien | Abschnitt |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
