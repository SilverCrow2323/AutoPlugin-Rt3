# Tai Zeppelin 3.0

## Do czego służy

Menu, które otwiera się przed innymi wtyczkami, i dziennik tego, co się wczytuje przy każdym starcie.

## Jak używać

Przytrzymaj Kwadrat (grafika) lub R + Kwadrat (tekst) podczas startu Vity, aby otworzyć. W menu możesz wystartować bez wtyczek, pominąć jedną, wyłączyć ją w config.txt, wybrać, co ma być na ux0: przy tym starcie, przeczytać dzienniki, uruchomić ponownie lub wyłączyć.

Jeśli wtyczka zatrzyma start, następnym razem menu otworzy się samo i po 20 sekundach ruszy bez niej. W aplikacji dzienniki są na stronie config.txt.

## 3.0

- Menu ma działy: Start, Diagnoza, Wtyczki, config.txt i boot_config.txt, Pliki, Pamięć i SD, Opcje.
- Przy każdym problemie mówi, co jest nie tak, dlaczego i co robi naprawa: brak pliku, wyłączona potrzebna wtyczka, zła kolejność, konflikt, inny firmware, wtyczka nowa od ostatniego dobrego startu.
- Wie to, co AutoPlugin: nazwy, opisy, konflikty z powodem, kolejność. AutoPlugin zapisuje to przy każdym otwarciu.
- Otwiera się samo po starcie zatrzymanym przez wtyczkę, z nieruchomym ekranem, dwa razy niedokończonym lub z nowymi błędami.
- Gdy nikt nie odpowie, naprawia config.txt tam, gdzie to bezpieczne, a wtyczka, która zatrzymała dwa starty, zostaje wyłączona. Zawsze z kopią. Wyłączysz to w Opcjach.
- Trójkąt na wtyczce przesuwa ją w górę i w dół. Tak samo w AutoPlugin, w menedżerze wtyczek.
- Kwadrat otwiera config.txt, Trójkąt boot_config.txt, do edycji wiersz po wierszu. W boot_config.txt wiersze systemu są zablokowane.
- Po każdym dobrym starcie zostaje kopia config.txt: jedna pozycja ją przywraca, inna cofa ostatnią zmianę.
- Szukanie winnej wtyczki: połowa wtyczek przy każdym starcie, aż będzie znana.
- Menedżer plików przed wtyczkami: kopiuj, przenieś, zmień nazwę, usuń, nowy folder, czytaj tekst. Lewo i prawo przeskakują stronę.
- Pamięć i SD robi to, co EmergencyMount: pamięci jako dysk USB na PC. Sprawdza też kartę SD, którą Vita chce formatować, i może trzymać ją jako ux0: przy każdym starcie.

Zrobione i przetestowane na PS Vita 1000 (OLED), 3.65 Enso. Wciąż w rozwoju: nowości trzeba jeszcze wypróbować na konsoli. Jeśli Vita się nie uruchamia, włącz ją trzymając L.

## Uwaga

Sprawdzono na PS Vita 1000, 3.65 Enso. Widzi tylko wtyczki z config.txt, które są po nim, a nie te z boot_config.txt. L też go pomija. Na PlayStation TV nie ma menu: pomija tylko wtyczkę, która zatrzymała ostatni start.

Jeśli Vita się nie uruchamia, włącz ją, trzymając L: wtyczki z config.txt zostaną pominięte.

## Pliki

| Pliki | Sekcja |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
