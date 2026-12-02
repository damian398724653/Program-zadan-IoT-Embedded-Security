# Notatka · etap 02 · Gentoo na Raspberry Pi 5

## Decyzje

- **Instalacja z PC przez chroot + binhost Gentoo ARM64**: system powstaje na PC, a płytka dostaje gotowe pakiety (332 z 341 z binhosta).
- **Konto nie-root w `wheel`, root zablokowany, SSH tylko kluczem** (`PermitRootLogin no`, `PasswordAuthentication no`).
- **OpenRC + dhcpcd + chronyd**: minimum usług potrzebnych do sieci i poprawnego czasu.

## Alternatywy

- **crossdev**: własny cross-toolchain na PC i pełna kontrola nad flagami, ale trzeba go utrzymywać. Ma sens przy własnych patchach albo pakietach, których nie ma w binhoście.
- **Kompilacja na płytce**: najprostsza, ale przy 2 GB RAM i karcie SD trwa godzinami i zużywa kartę.

## Mini threat model (3 zdania)

Pomyłka przy wyborze urządzenia blokowego może skasować dysk hosta, dlatego instalator każe go jawnie potwierdzić. Hasła WiFi i klucze nie mogą trafić do repo ani logów. SSH wystawione do sieci to główna powierzchnia ataku, stąd tylko klucze i tylko jedno konto (`AllowUsers`).

## Pytania „dlaczego tak"

**Dlaczego binhost/crossdev, a nie kompilacja na RPi?** 2 GB RAM i karta SD: kompilacja całego systemu trwałaby godzinami, zużywała nośnik i nie byłaby powtarzalna. Na PC buduje się raz, z tymi samymi flagami i toolchainem, a płytka tylko instaluje.

**Co z zaufaniem do binarek?** Pakiety i repozytorium binhosta są podpisane (GPG). Pakiet bez poprawnego podpisu nie powinien zostać zainstalowany.

**Co daje blokada roota i haseł po SSH?** Nie da się zgadywać hasła ani wejść od razu jako root. Administracja idzie przez `sudo`, co zostawia ślad. Nie chroni to przed kradzieżą klucza SSH z PC ani przed dostępem fizycznym.
