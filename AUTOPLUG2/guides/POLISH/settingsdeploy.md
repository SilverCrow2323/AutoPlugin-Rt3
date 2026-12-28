# SettingsDeploy 1.1

## Do czego służy

Dodaje menu VitaDeploy (autor SKGleba) do Ustawień Vity, jako ostatnią pozycję: **VitaDeploy**.

## Jak używać

- **Install HENkaku** otwiera przeglądarkę na jailbreak.psp2.dev
- **File Manager**, **Install a Different OS**, **App Downloader**: otwiera się VitaDeploy i robi resztę
- **Miscellaneous**: SD2Vita na grw0:, formatowanie, wewnętrzna karta, bateria, limit głośności, tryb demo

## 1.1

- Wpisy zgłaszały brak VitaDeploy, choć był zainstalowany: Ustawienia nie mogą zaglądać do folderu aplikacji. Teraz sprawdza to kernel.
- Części kernela VitaDeploy, autorstwa SKGleba, są w pakiecie: SD2Vita na grw0:, bateria, limit głośności i formatowanie działają bez aplikacji. Inny firmware, App Downloader i karta wewnętrzna nadal ją otwierają.
- File Manager otwiera VitaShell. Gdy coś nie działa, komunikat podaje numer z konsoli.

Zrobione i przetestowane na PS Vita 1000 (OLED), 3.65 Ensō. Wciąż w rozwoju: nowości trzeba jeszcze wypróbować na konsoli. Jeśli Vita się nie uruchamia, włącz ją trzymając L.

## Uwaga

Części kernela VitaDeploy, autorstwa SKGleba, są w pakiecie: SD2Vita na grw0:, bateria, limit głośności i formatowanie działają bez aplikacji. Inny firmware, App Downloader i karta wewnętrzna nadal ją otwierają. Pozycje z **!** mogą skasować pamięć lub zmienić firmware: działają dopiero po włączeniu *I Know What I Am Doing*. Sprawdzone i działa na PS Vita 1000 (OLED), 3.65 Ensō. Jeśli pozycji nie ma: sprawdź dwie linie w config.txt i uruchom Vitę ponownie.

## Pliki

| Plik | Sekcja |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
