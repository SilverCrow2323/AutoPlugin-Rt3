# Vita Turbo VPN v0.1.0

## Wozu es dient

Leitet den ganzen Datenverkehr der Vita, auch von Spielen, über deinen VPN-Server. Kein kostenloses VPN: Du brauchst ein WireGuard-Profil (.conf) von deinem Router, Server oder VPN-Dienst.

## So geht es

1. Installiere das Plugin mit allen Dateien.
2. Kopiere die .conf nach ux0:data/vita-turbo-vpn/profiles/
3. Wähle das Profil in AutoPlugin auf der Seite VPN.
4. Starte die Vita neu.
5. Schalte VPN Enabled unter Einstellungen > Netzwerk > VPN Settings ein.

## Das Schloss

| Farbe | Bedeutung |
| --- | --- |
| Weiß | VPN an |
| Rot | Verkehr angehalten: Neuverbindung oder Lockdown |
| Keins | VPN aus oder pausiert |

## Achtung

Experimentell: vom Autor nur auf Firmware 3.60 getestet. Nach jedem Neustart aus. Kein Ad-hoc-Spiel, solange es an ist. Die .conf enthält deinen privaten Schlüssel: gib sie niemandem.

Wenn die Vita nicht startet, schalte sie mit gedrücktem L ein: Die Plugins der config.txt werden übersprungen.
