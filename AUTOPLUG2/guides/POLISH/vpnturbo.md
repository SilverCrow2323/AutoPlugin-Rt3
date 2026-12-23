# Vita Turbo VPN v0.1.0

## Do czego służy

Kieruje cały ruch Vity, także gier, przez twój serwer VPN. To nie darmowy VPN: potrzebny jest profil WireGuard (.conf) z routera, serwera lub usługi VPN.

## Jak używać

1. Zainstaluj wtyczkę ze wszystkimi plikami.
2. Skopiuj .conf do ux0:data/vita-turbo-vpn/profiles/
3. W AutoPlugin, strona VPN, wybierz profil.
4. Uruchom Vitę ponownie.
5. Włącz VPN Enabled w Ustawienia > Sieć > VPN Settings.

## Kłódka

| Kolor | Znaczenie |
| --- | --- |
| Biała | VPN działa |
| Czerwona | Ruch wstrzymany: ponowne łączenie lub Lockdown |
| Brak | VPN wyłączony lub wstrzymany |

## Uwaga

Eksperymentalne: autor sprawdził tylko firmware 3.60. Po każdym restarcie jest wyłączony. Bez gry ad hoc, gdy działa. Plik .conf zawiera klucz prywatny: nikomu go nie dawaj.

Jeśli Vita się nie uruchamia, włącz ją, trzymając L: wtyczki z config.txt zostaną pominięte.
