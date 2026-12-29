# Esplora Risorse (Datei-Explorer) 1.0 Beta

## Wozu

Öffnet die Ordner der Vita aus den Einstellungen, mit Seiten im Stil von Sony. Es ist der letzte Eintrag der Einstellungen, **Datei-Explorer**.

## Bedienung

Wähle *Alle Speicher* oder gehe direkt zu `ux0:data` oder `ur0:tai`. *Systempartitionen anzeigen* fügt die von Sony hinzu, nur zum Lesen.

| Taste | Wirkung |
| --- | --- |
| X | Öffnen |
| □ | Auswählen: danach wählt auch Antippen aus |
| △ | Menü: kopieren, ausschneiden, einfügen, löschen, umbenennen, Details, neuer Ordner, sortieren |
| O | Zurück; bei einer Auswahl: abwählen |
| L / R | Erster und letzter Eintrag |

## Was es nicht kann

Es öffnet Ordner und Texte. Für Bilder, Musik, Videos, Archive und VPK nimm die App File Manager oder VitaShell. Kein FTP. Spieldateien bleiben verschlüsselt.

## Vorsicht

Es gibt keinen Papierkorb. `ur0:tai`, `ux0:app` und andere Ordner, die die Konsole braucht, lassen sich nicht löschen, verschieben oder umbenennen; ihr Inhalt schon, nach einer Frage. Nichts wird überschrieben: Eine zweite Kopie heißt *Name (2)*. **Beta: nur am PC getestet, nie auf einer Konsole. Sichere, was wichtig ist.** Wenn etwas schiefgeht, steht der Bericht in `ur0:data/rtexplorer/log.txt`.

## Dateien

| Datei | Ort |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
