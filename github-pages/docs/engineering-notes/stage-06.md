# Notatka · etap 06 · Podpisane OTA

**Podsumowanie:** zaprojektowano aktualizacje SWUpdate z podpisanym manifestem, układem A/B + rescue, automatycznym rollbackiem po nieudanym starcie i licznikiem anti-rollback w TPM. Na razie potwierdzone są podpisy (OpenSSL CMS + SoftHSM), model logiki rozruchu i logika anti-rollback na poziomie HOST. Testu SWUpdate i U-Boota na VM/RPi5 jeszcze nie wykonano.

## Pojęcia

- **SWUpdate**: agent aktualizacji dla Linuksa embedded. Instaluje artefakt `.swu` opisany manifestem `sw-description`.
- **Podpis CMS (Cryptographic Message Syntax)**: podpis manifestu. Manifest zawiera skróty SHA-256 każdego obrazu, więc podpis chroni cały artefakt.
- **A/B + rescue**: dwa sloty systemu (aktualizacja trafia na nieaktywny) i minimalny system awaryjny.
- **bootcount / bootlimit**: licznik prób startu w środowisku U-Boota. Po przekroczeniu limitu U-Boot wraca do poprzedniego slotu.
- **Anti-rollback**: odmowa instalacji wersji starszej niż zapisany licznik. Licznik trzymany jest w **TPM NV** (monotoniczny licznik w pamięci nieulotnej TPM).

## Decyzje

- **SWUpdate z podpisem CMS**: klucz podpisujący w tokenie PKCS#11 (SoftHSM, docelowo HSM), nie na dysku. Urządzenie ufa tylko wbudowanemu kluczowi publicznemu.
- **Układ partycji** `boot, rootA, rootB, rescue, data`: partycja `data` nie jest nadpisywana przez aktualizację (provisioning, certyfikaty, store PKCS#11).
- **U-Boot liczy próby startu**, a `ota-confirm.service` zatwierdza start po healthchecku. Watchdog systemd resetuje zawieszony system, więc licznik rośnie także bez działającego userlandu.
- **Licznik anti-rollback w TPM NV**: sprawdzany przed instalacją, podnoszony dopiero po zatwierdzeniu startu. Uwaga: bez `/dev/tpmrm0` `ota-check-rollback` przyjmuje licznik 0 (fail-open). Przed wdrożeniem trzeba to zmienić na odmowę.

## Rozważone alternatywy

- **Mender zamiast SWUpdate**: gotowe A/B i serwer, ale cięższy ekosystem i mniejsza kontrola nad układem partycji.
- **Anti-rollback przez porównanie wersji w pliku lub `uboot.env`**: atakujący z dostępem do nośnika przywraca starą kopię, więc brak odporności sprzętowej.
- **Jeden slot + rescue**: mniej miejsca, ale brak bezpiecznego rollbacku.

## Mini threat model (3 zdania)

Mechanizm aktualizacji decyduje o kodzie wykonywanym przez całą flotę, więc jego przejęcie daje pełną kontrolę nad urządzeniami. Atakujący może podsunąć fałszywy albo starszy, podatny obraz przez sieć, nośnik lub przejęty serwer aktualizacji. Podpis CMS, skróty artefaktów, licznik w TPM i rollback ograniczają to ryzyko, ale do czasu testu na U-Boocie, watchdogu i fizycznym TPM są potwierdzone tylko na poziomie HOST.

## Pytania „dlaczego tak"

**Dlaczego podpis sprawdza urządzenie, a nie tylko pipeline?** Pipeline można ominąć (ręczne wgranie, atak na kanał dostarczania). Urządzenie jest ostatnim niezależnym punktem decyzji.

**Co się stanie, jeśli nowy slot nie wywoła `ota-confirm`?** U-Boot przy każdym starcie zwiększa `bootcount`. Po przekroczeniu `bootlimit` wraca do poprzedniego slotu, a bez oczekującej aktualizacji uruchamia rescue.

**Dlaczego licznik w TPM NV, a nie w pliku?** Plik i `uboot.env` można cofnąć, przywracając starą kopię nośnika. Licznik NV w TPM jest monotoniczny i nie da się go zmniejszyć.

**Uwagi wdrożeniowe:** do zrobienia: build obrazu, test na QEMU lub kopii karty, zerwanie zasilania w trakcie aktualizacji, licznik NV na fizycznym TPM, spójność polityki PCR z etapu 05 ze zmianą slotu.
