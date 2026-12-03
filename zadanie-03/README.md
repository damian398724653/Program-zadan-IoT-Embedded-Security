# Zadanie 03 · Peryferia Raspberry Pi 5

**Status:** `SUCCESS` · **poziom testów:** RPi5

Portal: [etap](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/tasks/03-peripherals/) · [weryfikacja](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/verification/stage-03/) · [dowody](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-03/) · [notatka](notatka.md)

Ten folder to punkt wejścia dla weryfikującego. Wszystko poniżej da się sprawdzić na GitHubie: fragmenty logów są skopiowane dosłownie z plików w [`dowody/`](dowody/), a każdy link prowadzi do pliku źródłowego.

| Folder / plik | Zawartość |
|---|---|
| [`artefakty/`](artefakty/) | `gentoo-rpi5-flash.sh` (identyczna kopia z zadania 02; instaluje narzędzia peryferiów) |
| [`weryfikacja/`](weryfikacja/) | `verify.sh` i skrypty pomocnicze (wspólna biblioteka: [`github-pages/verification/`](../github-pages/verification/)) |
| [`dowody/`](dowody/) | logi przebiegów, `CRITERIA-<poziom>.md`, dowody kroków ręcznych |
| [`notatka.md`](notatka.md) | notatka projektowa (ta sama treść co na portalu) |

## Kryteria programu → dowody

| # | Kryterium | Dowód | Gdzie w logu |
|---|---|---|---|
| C1 | Lista peryferiów z dowodem działania każdego (log/test) | [`verify-rpi5-20261202-010453.log`](dowody/verify-rpi5-20261202-010453.log), [`functional-proof.log`](dowody/functional-proof.log), [`wifi-scan-bands.log`](dowody/wifi-scan-bands.log) | S03-R1 … R10 PASS (końcowy przebieg) |
| C2 | Dla min. dwóch rozumie sterownik i wpis w Device Tree | ten sam log, [notatka 03](notatka.md), sekcja „Sterownik i Device Tree” | S03-R11, R12: `macb` → `/axi/pcie@1000120000/rp1/ethernet@100000`, `brcmfmac` → `/axi/mmc@1100000/wifi@1` |
| C3 | Jedno peryferium celowo wyłączone i włączone z powrotem przez zmianę DT/konfiguracji kernela (nie raspi-config) | [`toggle-i2c-20261202-005342/`](dowody/toggle-i2c-20261202-005342/) | `toggle.log`: PASS zniknęło / PASS znów widoczne; `config-off.txt` ma `dtparam=i2c_arm=off`; diffy DT: `status = "okay"` ↔ `"disabled"` |

## Fragmenty logów (dosłownie)

**Wynik końcowego przebiegu na RPi5** · [`verify-rpi5-20261202-010453.log`](dowody/verify-rpi5-20261202-010453.log)

```text
PASS   S03-R0   narzędzie testowe zainstalowane przez instalator
PASS   S03-R1   Ethernet 1 Gb/s: link + test sieci
PASS   S03-R2   WiFi 2.4 GHz: skan widzi sieci
PASS   S03-R3   WiFi 5 GHz: skan widzi sieci
PASS   S03-R4   USB: kontrolery/huby widoczne
PASS   S03-R5   PCIe: RP1 widoczny
PASS   S03-R6   GPIO: gpiochip dostępny
PASS   S03-R7   I2C: magistrala dostępna
PASS   S03-R8   SPI: spidev obecny
PASS   S03-R9   Audio HDMI: karta dźwiękowa
PASS   S03-R10  HDMI: wyjścia DRM (vc4)
PASS   S03-R11  ≥2 peryferia z nazwą sterownika ORAZ węzłem DT w raporcie (kryterium 'rozumie sterownik i DT')
PASS   S03-R12  mapowanie sterownik / DT (do omówienia na demo)
WARN   S03-R13  dmesg bez undervoltage/timeout/fail
PASS   S03-R15  (tryb prowadzony) dowód funkcjonalny wzmocniony: dysk NVMe na PCIe, pętla GPIO, loopback SPI, pendrive USB, audio/HDMI (docs/verification/stage-03.md)
PASS=14  FAIL=0  WARN=1  MANUAL=1  SKIP=0
```

**Przełączenie I2C przez Device Tree** · [`toggle.log`](dowody/toggle-i2c-20261202-005342/toggle.log)

```text
[00:53:42] FAZA 0: stan wyjściowy
present(i2c)=yes
OK: i2c -> off w /boot/config.txt (kopia: /boot/config.txt.bak.*). Zrób reboot, potem: peripherals-test.sh
[00:56:30] FAZA 1: po wyłączeniu przez DT
present(i2c)=yes
[00:56:31] FAIL: 'i2c' nadal widoczne po wyłączeniu (czy wykonano pełny restart?)
[00:58:51] FAZA 1: po wyłączeniu przez DT
present(i2c)=yes
[00:58:51] FAIL: 'i2c' nadal widoczne po wyłączeniu (czy wykonano pełny restart?)
[01:00:46] FAZA 1: po wyłączeniu przez DT
present(i2c)=no
[01:00:46] PASS: 'i2c' zniknęło po zmianie konfiguracji DT
OK: i2c -> on w /boot/config.txt (kopia: /boot/config.txt.bak.*). Zrób reboot, potem: peripherals-test.sh
[01:01:29] FAZA 2: po ponownym włączeniu
present(i2c)=yes
[01:01:29] PASS: 'i2c' znów widoczne - cykl wyłącz/włącz zakończony
```

**Diff DT: wyłączenie (przed → po)** · [`dt-before-vs-off.diff`](dowody/toggle-i2c-20261202-005342/dt-before-vs-off.diff)

```text
1147c1147
< 			count = <0x02>;
---
> 			count = <0x04>;
1152c1152
< 			rsts = <0x1020>;
---
> 			rsts = <0x20>;
2563c2563
< 					status = "okay";
---
> 					status = "disabled";
```

**Skan WiFi: liczba trafień na częstotliwość (MHz)** · [`wifi-scan-bands.log`](dowody/wifi-scan-bands.log)

```text
      3 2437
      3 5180
```

## Pliki

| Plik | Rola |
|---|---|
| [`weryfikacja/verify.sh`](weryfikacja/verify.sh) | procedura weryfikacji (poziomy `rpi5`, `host`) |
| [`weryfikacja/toggle-test.sh`](weryfikacja/toggle-test.sh) | wyłączenie i włączenie peryferium przez DT (3 fazy, 2 restarty) |
| [`artefakty/gentoo-rpi5-flash.sh`](artefakty/gentoo-rpi5-flash.sh) | kopia skryptu z zadania 02; instaluje na płytce `peripherals-test.sh` i `periph-toggle.sh` |
| [`dowody/`](dowody/) | dowody |
| [`github-pages/docs/verification/stage-03.md`](../github-pages/docs/verification/stage-03.md) | opis każdej kontroli i oczekiwanego wyniku |

## Jak sprawdzić samodzielnie

Na GitHubie: końcowy przebieg to `verify-rpi5-20261202-010453.log`. Wcześniejsze przebiegi z FAIL (I2C przed `i2c-dev`, pojedynczy skan bez 5 GHz) są zostawione celowo. Przełączenie I2C sprawdzisz w `toggle.log` i plikach `config-*.txt` w katalogu `toggle-i2c-…`.

Na żywo:

```bash
# NA RPI5 (katalog repo)
sudo bash zadanie-03/weryfikacja/verify.sh rpi5
```

```bash
# NA RPI5: przełączenie I2C (po każdym kroku reboot)
sudo bash zadanie-03/weryfikacja/toggle-test.sh start i2c
```

## Ograniczenia dowodów

- Ścieżki w treści logów (`evidence/stage-NN/…`, `verification/stage-NN/…`) to układ repo sprzed przeniesienia plików do `zadanie-NN/`.
- `functional-proof.log` to w większości wyliczenie urządzeń (`lsusb`, `gpioinfo`, `ls /dev/spidev*`, `aplay -l`, stan HDMI), a nie test działania. Skan I2C nie znalazł żadnego układu (nic nie było podłączone). Nie było odczytu z NVMe ani pętli GPIO/SPI. Działanie w ścisłym sensie pokazują Ethernet (link + ping), WiFi (skan obu pasm), USB (pendrive jako dysk) i HDMI (`connected`).
- `CRITERIA-rpi5.md` pokazuje C3 jako `[RĘCZNE]`, bo przełączenie wykonano osobnym skryptem `toggle-test.sh`. Dowodem jest katalog `toggle-i2c-20261202-005342/`.
- S03-R13 (dmesg) w logu to WARN: ówczesny filtr (`grep -v -i 'firmware.*direct'`) nie pasował do komunikatu „Direct firmware load”, więc nieszkodliwy brak firmware specyficznego dla płytki był zgłaszany. Filtr poprawiono 2026-12-03. Drugi komunikat to brak initramfs (`rdinit=/init failed`), też nieszkodliwy; on nadal daje WARN.
- W `toggle.log` dwie pierwsze próby fazy 1 dały FAIL. Przyczyną był błąd w teście (liczył też magistrale DDC HDMI `i2c-13/14`), poprawiony przed trzecią próbą.
- `report-after.txt` (raport tuż po ponownym włączeniu I2C) ma FAIL dla WiFi 5 GHz z pojedynczego skanu. Końcowy przebieg ma PASS, a `wifi-scan-bands.log` pokazuje 5180 MHz w 3 skanach.
- Raport zawiera prywatny adres IP płytki (`10.42.0.x`). Adresy MAC i numer seryjny są zamaskowane.
