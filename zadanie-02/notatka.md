# Notatka · etap 02 · Gentoo na Raspberry Pi 5

Gentoo ARM64 działa na RPi 5. 332 z 341 pakietów przyszło z binhosta jako gotowe binaria, więc na płytce praktycznie nic się nie kompilowało.

## Dlaczego binhost, a nie kompilacja na RPi

- RPi 5 ma 2 GB RAM i kartę SD: kompilacja trwałaby godzinami i zużywała nośnik.
- Na hoście pakiet buduje się raz, tym samym toolchainem i z tą samą konfiguracją, więc wynik jest powtarzalny.
- Pakiety z binhosta są podpisane kluczem GPG Gentoo, a Portage odrzuca pakiety bez poprawnego podpisu.

## Decyzje

- **System przygotowany na PC** (chroot z qemu-user) i nagrany na kartę microSD. Binhost włącza `FEATURES=getbinpkg`.
- **SSH tylko kluczem, na zwykłe konto z grupy `wheel`**. Root jest zablokowany, administracja przez `sudo`.
- **Minimum usług**: sieć, SSH i synchronizacja czasu (chronyd). RPi 5 nie ma RTC z baterią, więc bez NTP po starcie jest data 1970-01-01.

## Rozważone alternatywy

- **crossdev**: buduje na PC kompilator skrośny x86-64 → ARM64. Daje pełną kontrolę nad flagami, ale toolchain trzeba utrzymywać. Użyłbym go dla pakietów, których nie ma w binhoście; tu binhost wystarczył.
- **Kompilacja natywna na RPi**: najprostsza, ale bardzo wolna i zużywa kartę.

## Mini threat model (3 zdania)

SSH to główne wejście na płytkę, dlatego przyjmuje tylko klucze i jedno konto bez uprawnień roota. Pomyłka w wyborze urządzenia przy nagrywaniu karty skasowałaby dysk hosta, więc instalator wymaga jawnego potwierdzenia. Hasła WiFi i klucze nie trafiają do repo ani do logów.
