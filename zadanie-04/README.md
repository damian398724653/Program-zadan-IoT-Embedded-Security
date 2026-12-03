# Zadanie 04 · Yocto + pomiar rozruchu do TPM + OP-TEE + PKCS#11

**Status:** `SUCCESS (bez logu powtarzalnego builda)` · **poziom testów:** RPi5 + fizyczny TPM Infineon SLB9672; OP-TEE w QEMU ARMv8

Portal: [etap](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/tasks/04-yocto-secure-boot/) · [weryfikacja](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/verification/stage-04/) · [dowody](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-04/) · [notatka](notatka.md)

Ten folder to punkt wejścia dla weryfikującego. Wszystko poniżej da się sprawdzić na GitHubie: fragmenty logów są skopiowane dosłownie z plików w [`dowody/`](dowody/), a każdy link prowadzi do pliku źródłowego.

| Folder / plik | Zawartość |
|---|---|
| [`artefakty/`](artefakty/) | `Yocto.sh` (warstwy, build, QEMU, flash) |
| [`weryfikacja/`](weryfikacja/) | `verify.sh` i skrypty pomocnicze (wspólna biblioteka: [`github-pages/verification/`](../github-pages/verification/)) |
| [`dowody/`](dowody/) | logi przebiegów, `CRITERIA-<poziom>.md`, dowody kroków ręcznych |
| [`notatka.md`](notatka.md) | notatka projektowa (ta sama treść co na portalu) |

## Kryteria programu → dowody

| # | Kryterium | Dowód | Gdzie w logu |
|---|---|---|---|
| C1 | Własna warstwa Yocto, czysty podział BSP / distro / aplikacje; obraz buduje się powtarzalnie i odpala też pod QEMU ARM64 | kod warstw w [`artefakty/Yocto.sh`](artefakty/Yocto.sh) (generuje `meta-rpi5-bsp`, `-distro`, `-apps`) | **brak logu** powtarzalnego builda i startu `qemu-tpm` (kontrole S04-H*, S04-V* nie były uruchomione) |
| C2 | Measured boot: kolejne etapy rozszerzają PCR-y; umie pokazać i objaśnić mapę PCR 0–7 | [`verify-rpi5-20250626-085521.log`](dowody/verify-rpi5-20250626-085521.log), [`pcr-snapshots.txt`](dowody/pcr-snapshots.txt) | S04-R6 … R9 PASS (mapa PCR z `pcr-map`), S04-R12 PASS (3 rozruchy, identyczne PCR) |
| C3 | tpm2-tools + tpm2-pkcs11: klucz w TPM, podpis przez PKCS#11 | [`verify-rpi5-20250626-084559.log`](dowody/verify-rpi5-20250626-084559.log), [`pkcs11-tpm.log`](dowody/pkcs11-tpm.log) | S04-R11 PASS; klucz `never extractable`, `Verified OK` |
| C4 | OP-TEE (RPi lub QEMU ARMv8): xtest przechodzi; PKCS#11 TA spięte z libp11/OpenSC | [`xtest.log`](dowody/xtest.log), [`pkcs11-optee.log`](dowody/pkcs11-optee.log) | `136 test cases of which 0 failed`; podpis kluczem z TEE przez OpenSC i libp11: `Verified OK` |
| C5 | Notatka: TPM vs TEE — co chroni przed czym, kiedy który | [notatka 04](notatka.md#tpm-vs-tee) | sekcja „TPM vs TEE” |

## Fragmenty logów (dosłownie)

**Wynik kontroli na RPi5** · [`verify-rpi5-20250626-085521.log`](dowody/verify-rpi5-20250626-085521.log)

```text
PASS   S04-R1   węzły TPM: /dev/tpm0 i /dev/tpmrm0 (resource manager)
PASS   S04-R2   producent/wersja TPM (RPi5: Infineon 'IFX')
PASS   S04-R3   tpm2_getrandom działa
PASS   S04-R4   PCR 0-7 (zapisz do evidence)
PASS   S04-R5   licznik DA (lockout) = 0 (nieczyste wyłączenia i błędy autoryzacji go podbijają)
PASS   S04-R6   PCR 0-7 niezerowe (UWAGA: na RPi5 niezerowe PCR to efekt measured-boot.service w userspace, nie firmware)
PASS   S04-R7   baseline PCR PRZED pomiarem = 0 => potwierdza, że firmware RPi5 niczego nie mierzy
PASS   S04-R8   measured-boot.service aktywny, events.log zawiera zdarzenia PCR 0-7
PASS   S04-R9   pcr-map: mapa PCR 0-7 + zdarzenia, które je rozszerzyły
PASS   S04-R10  tpm2_ptool DZIAŁA (nie tylko istnieje: wymaga python3-tpm2-pytss; brak = przebuduj obraz nowym Yocto.sh)
PASS   S04-R12  (tryb prowadzony) powtarzalność PCR: 3 starty PO ODCIĘCIU ZASILANIA (poweroff, ~10 s; sam reboot może nie zerować PCR) -> bash /usr/share/embedded-lab/verification/stage-04/pcr-snapshot.sh (porównuje z poprzednimi)
WARN   S04-R13  OP-TEE na RPi5: /dev/tee0 (port niedojrzały; zaliczenie przez QEMU ARMv8 jest dopuszczalne wg programu)
PASS=11  FAIL=0  WARN=1  MANUAL=1  SKIP=0
```

**Mapa PCR (pcr-map, fragment)** · [`verify-rpi5-20250626-085521.log`](dowody/verify-rpi5-20250626-085521.log)

```text
           | Bank: sha256 | polityka LUKS (SEAL_PCRS): 0,1,4,5,7
           | UWAGA: PCR mierzy userspace (measured-boot.service), NIE firmware.
           | 
           | PCR 0  [w polityce: TAK]  firmware/platforma  - tozsamosc platformy (model z DT)
           |         wartosc: fe2a5d14b0b803e1a381a6604de1cd55b00a8da31c55ae4eb35eb7752e0ed709
           |         <- 9126c629e6181ad9...    platform model: Raspberry Pi 5 Model B Rev 1.1
           | PCR 1  [w polityce: TAK]  konfiguracja firmware - config.txt, *.dtb, dtoverlay=*.dtbo
           |         wartosc: 674f43bca7cdc70bf3f889c8104acfe691a6406bf3dbb503975d86efb6035c67
           |         <- f0e17c341ff166d0...    config.txt
           |         <- e6bd4a60d24ffeb2...    dtb:bcm2712-rpi-5-b.dtb
           |         <- 0aca349ad6dae2c1...    dtb:bcm2712-rpi-cm5-cm4io.dtb
           |         <- 1fa1766c1bf875ad...    dtb:bcm2712-rpi-cm5-cm5io.dtb
           |         <- 910c1d42e321751e...    dtb:bcm2712-rpi-cm5l-cm4io.dtb
           |         <- bab2ada28ce9bccd...    dtb:bcm2712-rpi-cm5l-cm5io.dtb
           |         <- 8b7cc553891eed47...    overlay:vc4-kms-v3d [absent]
           |         <- 69606575e5e586d6...    overlay:tpm-slb9670
           | PCR 2  [w polityce: nie]  kod option ROM      - NIEUZYWANY (brak option ROM na RPi)
           |         wartosc: 0000000000000000000000000000000000000000000000000000000000000000
           | PCR 3  [w polityce: nie]  konfiguracja option ROM - NIEUZYWANY
           |         wartosc: 0000000000000000000000000000000000000000000000000000000000000000
           | PCR 4  [w polityce: TAK]  kod bootloadera     - obraz jadra (kernel_2712.img/Image) + initramfs
           |         wartosc: a335fffef1669ed1864346e67e7cf554dccb3d0bacd4600579b172eff103e442
           |         <- 26509a5b825822b6...    kernel:kernel_2712.img
           | PCR 5  [w polityce: TAK]  konfiguracja bootloadera - cmdline.txt (linia polecen jadra)
           |         wartosc: ebec93a54ec8676f0b24a010940f2021fc130d2aba7e0f33d706fc601ebc3abb
           |         <- 8038e32c58f282f8...    cmdline.txt
           | PCR 6  [w polityce: nie]  producent platformy / resume - NIEUZYWANY
           |         wartosc: 0000000000000000000000000000000000000000000000000000000000000000
           | PCR 7  [w polityce: TAK]  polityka secure boot - deklaracja /etc/secureboot-state
           |         wartosc: d965b3060a2890a74a987cf7c8632d70b8c3b9b79713346260e6e612c45a1f49
           |         <- d38ef0c40836c63f...    secure boot state: disabled
           | 
           | PCR 8-15: zarezerwowane dla OS/aplikacji (tu nieuzywane).
```

**PKCS#11 na TPM: S04-R11** · [`verify-rpi5-20250626-084559.log`](dowody/verify-rpi5-20250626-084559.log)

```text
GUIDED S04-R11  SOPIN=… USERPIN=… tpm-pkcs11-demo na fizycznym TPM
PASS   S04-R11  (tryb prowadzony) SOPIN=… USERPIN=… tpm-pkcs11-demo na fizycznym TPM
```

**Klucz w TPM i podpis** · [`pkcs11-tpm.log`](dowody/pkcs11-tpm.log)

```text
  token model        : SLB9672
  Access:     sensitive, always sensitive, never extractable, local
  Access:     local
Verified OK
OK: podpis wykonany kluczem z TPM przez PKCS#11
```

**Powtarzalność PCR: nagłówki zapisów** · [`pcr-snapshots.txt`](dowody/pcr-snapshots.txt)

```text
### 2025-06-26T08:47:37Z boot_id=a9f17c0c-c03a-4f00-a532-8789680e4302
### 2025-06-26T08:52:50Z boot_id=129216f5-e3ab-4865-82b7-59adc0ca1a7c
### 2025-06-26T08:54:22Z boot_id=51c4871b-119e-4288-9525-5f8da9d2bb99
### 2025-06-26T08:56:04Z boot_id=51c4871b-119e-4288-9525-5f8da9d2bb99
```

**OP-TEE xtest (QEMU ARMv8)** · [`xtest.log`](dowody/xtest.log)

```text
32263 subtests of which 0 failed
136 test cases of which 0 failed
0 test cases were skipped
TEE test application done!
```

**PKCS#11 TA przez OpenSC** · [`pkcs11-optee.log`](dowody/pkcs11-optee.log)

```text
[    1.167311] optee: revision 4.1 (18b424c2)
Verified OK
OK: podpis wykonany kluczem z TEE przez PKCS#11 (libckteec + OpenSC)
Verified OK
```

## Pliki

| Plik | Rola |
|---|---|
| [`weryfikacja/verify.sh`](weryfikacja/verify.sh) | procedura weryfikacji (poziomy `host`, `vm`, `rpi5`) |
| [`weryfikacja/pcr-snapshot.sh`](weryfikacja/pcr-snapshot.sh) | zapis PCR bieżącego rozruchu i porównanie z poprzednimi |
| [`artefakty/Yocto.sh`](artefakty/Yocto.sh) | generuje warstwy, `measured-boot.service`, `pcr-map`, `tpm-pkcs11-demo`, buduje obraz i uruchamia QEMU |
| [`dowody/`](dowody/) | dowody |
| [`github-pages/docs/verification/stage-04.md`](../github-pages/docs/verification/stage-04.md) | opis każdej kontroli i oczekiwanego wyniku |

## Jak sprawdzić samodzielnie

Na GitHubie: kontrole S04-R* i ich kod znajdziesz w [`weryfikacja/verify.sh`](weryfikacja/verify.sh). Pomiar rozruchu (funkcje `measure_events`, `measured-boot.sh`) jest w [`artefakty/Yocto.sh`](artefakty/Yocto.sh): widać, że mierzone są pliki z `/boot`, a nie wykonywany kod.

Na żywo:

```bash
# NA RPI5 (obraz z Yocto.sh)
lab-verify 4
```

```bash
# NA PC: warstwy i build (C1)
bash zadanie-04/weryfikacja/verify.sh host
```

## Ograniczenia dowodów

- Ścieżki w treści logów (`evidence/stage-NN/…`, `verification/stage-NN/…`) to układ repo sprzed przeniesienia plików do `zadanie-NN/`.
- **Pomiar z userspace, nie pełny measured boot.** Firmware RPi5 nie zapisuje pomiarów do TPM (baseline PCR = 0, S04-R7). Pliki z `/boot` mierzy `measured-boot.service` po starcie systemu. Root może odtworzyć oczekiwane wartości PCR, co otwarcie przyznaje [notatka 04](notatka.md#mini-threat-model-3-zdania).
- Secure boot nie jest włączony: PCR7 zawiera tylko deklarację `secure boot state: disabled` z pliku `/etc/secureboot-state`. Nazwa etapu („secure boot”) pochodzi z programu zadań.
- Kryterium C1: w repo brak logu powtarzalnego builda (porównanie manifestów) i startu obrazu `qemu-tpm` w QEMU ARM64.
- `CRITERIA-rpi5.md` pochodzi z przebiegu `085521`, w którym S04-R11 jest `MANUAL`. PASS S04-R11 jest w przebiegu `084559`.
- `pcr-snapshots.txt` ma 4 wpisy, ale 3 rozruchy: czwarty wpis ma ten sam `boot_id` co trzeci (powtórny zapis z tego samego startu). Od 2026-12-03 `pcr-snapshot.sh` odmawia drugiego zapisu z tego samego rozruchu.
- Logi OP-TEE (`xtest.log`, `pkcs11-optee.log`) nie mają nagłówka z datą ani przebiegu `verify.sh vm`. OP-TEE na RPi5 nie działa (S04-R13 WARN), a program dopuszcza QEMU ARMv8.
- Daty `2025-06-26` pochodzą z niezsynchronizowanego zegara RPi5 (brak RTC z baterią). Faktyczną kolejność prac pokazuje historia commitów.
