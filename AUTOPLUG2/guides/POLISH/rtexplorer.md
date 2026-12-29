# Esplora Risorse (Eksplorator plików) 1.0 beta

## Do czego służy

Otwiera foldery Vity z Ustawień, na stronach w stylu Sony. To ostatnia pozycja w Ustawieniach, **Eksplorator plików**. Jego menu jest po angielsku.

## Jak używać

Wybierz *All the Memories* albo przejdź od razu do `ux0:data` lub `ur0:tai`. *Show System Partitions* dodaje partycje Sony, tylko do odczytu.

| Przycisk | Działanie |
| --- | --- |
| X | Otwórz |
| □ | Zaznacz: potem dotknięcie też zaznacza |
| △ | Menu: kopiuj, wytnij, wklej, usuń, zmień nazwę, szczegóły, nowy folder, sortuj |
| O | Wstecz; gdy coś jest zaznaczone, odznacza |
| L / R | Pierwszy i ostatni |

## Czego nie robi

Otwiera foldery i teksty. Do obrazów, muzyki, filmów, archiwów i VPK użyj aplikacji File Manager lub VitaShell. Nie ma FTP. Pliki gier pozostają zaszyfrowane.

## Uwaga

Nie ma kosza. `ur0:tai`, `ux0:app` i innych folderów potrzebnych konsoli nie można usunąć, przenieść ani przemianować; ich zawartość można, po pytaniu. Nic nie jest nadpisywane: druga kopia nazywa się *nazwa (2)*. **Beta: sprawdzona tylko na PC, nigdy na konsoli. Zrób kopię tego, co ważne.** Gdy coś pójdzie źle, raport jest w `ur0:data/rtexplorer/log.txt`.

## Pliki

| Plik | Miejsce |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
