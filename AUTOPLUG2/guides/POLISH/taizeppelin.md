# Tai Zeppelin 2.0

## Do czego służy

Menu, które otwiera się przed innymi wtyczkami, i dziennik tego, co się wczytuje przy każdym starcie.

## Jak używać

Przytrzymaj Kwadrat (grafika) lub R + Kwadrat (tekst) podczas startu Vity, aby otworzyć. W menu możesz wystartować bez wtyczek, pominąć jedną, wyłączyć ją w config.txt, wybrać, co ma być na ux0: przy tym starcie, przeczytać dzienniki, uruchomić ponownie lub wyłączyć.

Jeśli wtyczka zatrzyma start, następnym razem menu otworzy się samo i po 20 sekundach ruszy bez niej. W aplikacji dzienniki są na stronie config.txt.

## 2.0

- Przy starcie przytrzymaj Kwadrat (menu graficzne) lub R + Kwadrat (tekstowe). W Opcjach lub w AutoPlugin wybierzesz inne przyciski albo wyłączysz jedno z nich.
- Menedżer plików przed wtyczkami: kopiuj, przenieś, zmień nazwę, usuń, nowy folder, czytaj tekst. Lewo i prawo przeskakują stronę.
- Pamięć i SD robi to, co EmergencyMount: pamięci jako dysk USB na PC. Sprawdza też kartę SD, którą Vita chce formatować, i może trzymać ją jako ux0: przy każdym starcie.
- Raport każdego startu, TAI ZEPPELIN FRONTBERICHT, ma datę i godzinę, numer, czas co do sekundy i ścieżkę każdej wtyczki, a pod nieudanymi powód.
- Szuka wtyczek, które nie powinny działać razem. henkaku nie da się już wyłączyć przez pomyłkę.

Zrobione i przetestowane na PS Vita 1000 (OLED), 3.65 Enso. Wciąż w rozwoju: nowości trzeba jeszcze wypróbować na konsoli. Jeśli Vita się nie uruchamia, włącz ją trzymając L.

## Uwaga

Sprawdzono na PS Vita 1000, 3.65 Enso. Widzi tylko wtyczki z config.txt, które są po nim, a nie te z boot_config.txt. L też go pomija. Na PlayStation TV nie ma menu: pomija tylko wtyczkę, która zatrzymała ostatni start.

Jeśli Vita się nie uruchamia, włącz ją, trzymając L: wtyczki z config.txt zostaną pominięte.

## Pliki

| Pliki | Sekcja |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
