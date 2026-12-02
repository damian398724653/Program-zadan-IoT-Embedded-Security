# Engineering Note 03 — Peryferia: sterowniki, device tree i testy

- **Powiązany etap:** Obsługa peryferiów
- **Platforma:** Raspberry Pi 5 (Gentoo), RP1

## Kontekst i cel

Wykazać, że każde peryferium RPi5 (Ethernet, WiFi 2,4/5 GHz, USB, PCIe, GPIO, I2C, SPI, audio, HDMI) działa, rozumieć powiązanie sterownik ↔ Device Tree oraz bezpiecznie wyłączać i włączać wybrane peryferium konfiguracją, a nie narzędziem interaktywnym.

## Decyzje projektowe

- Jeden skrypt testowy (`peripherals-test.sh`) daje powtarzalną listę „obecność + podstawowa sprawność", a test funkcjonalny (pętla GPIO, loopback SPI, pendrive, NVMe) potwierdza działanie tam, gdzie nic nie jest podłączone.
- Przełączanie robi `periph-toggle.sh` przez `config.txt`/overlay: zmiana jest jawna, odwracalna (kopia `config.txt.bak.<czas>`) i widoczna w repozytorium; `raspi-config` nie jest dowodem.

## Rozważone alternatywy

- `rmmod`/`modprobe` — szybkie, ale sprzęt zostaje opisany w DT i może się ponownie związać; odrzucone jako dowód „wyłączenia".
- Edycja i kompilacja własnego DTS — pełna kontrola, ale zbędna, gdy wystarczą gotowe overlaye z firmware.

## Mini threat model — 3 zdania

1. **Zasoby i wpływ:** Włączone, a nieużywane interfejsy (WiFi, Bluetooth, SPI/I2C, USB) powiększają powierzchnię ataku i zużycie energii.
2. **Aktor zagrożenia i ścieżka ataku:** Atakujący w zasięgu radiowym lub z fizycznym dostępem do złączy może użyć nieużywanego interfejsu jako wejścia do systemu.
3. **Zabezpieczenia i ryzyko resztkowe:** Wyłączenie niepotrzebnych peryferiów w DT/`config.txt` przed startem kernela usuwa je z systemu, a ryzyko resztkowe to możliwość ponownego włączenia przez kogoś z dostępem do `/boot`.

## Weryfikacja i dowody

Logi `verify.sh rpi5` oraz dowody funkcjonalne i fazy przełączania: `evidence/stage-03/`. Procedura: [Weryfikacja etapu 03](../verification/stage-03.md).

## Demo (30 min)

1. `verify.sh rpi5` — 10 peryferiów z dowodem (5 min).
2. Na żywo dwa testy funkcjonalne, np. NVMe na PCIe i pętla GPIO (7 min).
3. Sterownik i DT dla dwóch peryferiów, ręcznie (5 min).
4. `toggle-test.sh` — wyłączenie przez DT i powrót; fazy nagrane wcześniej (5 min).
5. Pytania (8 min).

## Pytania „dlaczego tak"

**1. Skąd kernel wie, który sterownik użyć dla peryferium?**

Z Device Tree: węzeł ma właściwość `compatible`, a sterownik deklaruje obsługiwane napisy w `of_match_table`. Gdy się zgadzają, kernel wywołuje `probe()` sterownika i wiąże go z urządzeniem.

**2. Czym wyłączenie przez `config.txt`/overlay różni się od `rmmod`?**

`rmmod` zdejmuje tylko moduł z działającego kernela, a sprzęt nadal jest opisany w DT i może być ponownie związany. Overlay w `config.txt` jest nakładany przez firmware zanim kernel wystartuje, więc urządzenie w ogóle nie pojawia się w drzewie i kernel nie ma czego obsługiwać — zmiana wymaga restartu.

**3. Do czego służy RP1 na RPi 5 i dlaczego większość peryferiów jest „za PCIe"?**

RP1 to osobny układ I/O (południowy mostek) połączony z SoC przez PCIe; zawiera m.in. GPIO, UART, SPI, I2C, USB i Ethernet. Dlatego te peryferia widać jako urządzenia za PCIe i obsługuje je sterownik RP1, a nie bezpośrednio kontrolery w SoC jak w starszych modelach.

## Wnioski

Przełączanie przez overlay wymaga restartu, a każda zmiana `config.txt` zmienia pomiary PCR1 (etap 05) — po legalnej zmianie trzeba wykonać re-seal.
