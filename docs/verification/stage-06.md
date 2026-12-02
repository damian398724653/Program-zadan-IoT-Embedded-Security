# Weryfikacja 06 · Podpisane aktualizacje OTA

!!! warning "Stan: IN PROGRESS · HOST PASS 10 / FAIL 0 (2026-12-01). Brakuje testów SWUpdate i U-Boot na VM/RPi5."
    Logi: [Dowody · etap 06](../evidence/stage-06.md).

## Plan testów

Duże ryzyko (zepsute sloty, power-loss) — podpisy i rollback na hoście, scenariusze awarii na VM, na RPi5 tylko to, czego VM nie pokaże.

| Poziom | Po co | Polecenie |
|---|---|---|
| HOST | **podpisy CMS, anti-rollback** w jednym przebiegu | `bash verification/stage-06/verify.sh host` |
| VM | A/B, trzy odmowy, power-loss przez `kill` | `bash verification/stage-06/verify.sh vm` |
| RPi5 | watchdog, fizyczne odcięcie zasilania, **TPM NV** | `lab-verify 6`<br>`/usr/share/embedded-lab/verification/stage-06/verify.sh` |

## Kryteria i dowody

| # | Kryterium | Dowody |
|---|---|---|
| C1 | Urządzenie **odrzuca niepodpisany lub przepodpisany złym kluczem** artefakt | S06-H2, V10, R10 |
| C2 | **Zerwanie zasilania w połowie update'u → stary slot** (bootcount + watchdog w U-Boocie, automatyczny rollback — zademonstrowane) | S06-H1, H7, V12/V13, R12/R13 |
| C3 | **Anti-rollback**: instalacja starszej wersji niż licznik — odmowa | S06-H3 … H5, V14, R14 |
| C4 | **Dane provisioningu przeżywają upgrade** | S06-H6, V15, R15 |

??? abstract "Poziom 1 — HOST"
    | ID | Co dowodzi | Jak | Oczekiwany wynik |
    |---|---|---|---|
    | S06-H1 | Logika A/B + bootcount + rollback | `model-bootlogic.py` | wszystkie scenariusze OK |
    | S06-H2 | **Podpisy** | `test-signing.sh` (OpenSSL CMS + SoftHSM) | poprawny OK; zmieniony, obcy klucz i brak podpisu **odrzucone** |
    | S06-H3 | Anti-rollback: **niższy licznik** | logika `ota-check-rollback` z podstawionym licznikiem (TPM=5, artefakt=3) | odmowa (rc=1) |
    | S06-H4 | Licznik równy | (5, 5) | przyjęty |
    | S06-H5 | Licznik wyższy | (5, 7) | przyjęty |
    | S06-H6 | Układ dysku | `boot, rootA, rootB, rescue, data`; `data` poza obrazem rootfs | PASS |
    | S06-H7 | U-Boot: `bootlimit`, `saveenv` przed startem, `wdt start` | statycznie `boot.cmd.in` | PASS |
    | S06-H8 | `sw-description` sprawdza anty-rollback i skróty | statycznie | PASS |
    | S06-H9 | Jakość skryptów | `shellcheck` | PASS |
    | S06-H10 | Notatka | threat model, SWUpdate vs Mender, anti-rollback | PASS |
    | S06-H11 | Demo | [Notatka → Demo](../engineering-notes/stage-06.md#demo-30-min) | — |

    !!! warning "Granica poziomu HOST"
        HOST nie testuje SWUpdate na urządzeniu, U-Boota, power-loss ani TPM NV. Test `S06-H2` weryfikuje podpis **OpenSSL-em**, nie samym `swupdate` — to dowód formatu i kluczy, nie zachowania usługi. Zachowanie usługi dowodzisz na V/R.

??? abstract "Poziom 2 — VM (QEMU)"
    Uruchom: `bash verification/stage-06/verify.sh vm`

    Automat `verify.sh vm|rpi5` czyta stan (bez zmian): narzędzia, układ dysku, zmienne U-Boot, klucz publiczny, watchdog, `ota-confirm`, partycja `/data`, licznik NV (RPi5). Scenariusze robisz skryptem **`ota-scenarios.sh`**.

    **Artefakty testowe**

    Przygotuj cztery pliki `.swu`: `good.swu` (poprawny, podpisany Twoim kluczem), `unsigned.swu` (bez podpisu), `tampered.swu` (po podpisie zmieniony bajt artefaktu), `wrongkey.swu` (podpisany obcym kluczem).

    | ID | Scenariusz | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S06-V1 … V7 | Stan i konfiguracja | `verify.sh vm` | PASS |
    | S06-V10 | **Negatywy** | `ota-scenarios.sh negatives good.swu unsigned.swu tampered.swu wrongkey.swu` | każdy zły: **rc≠0**, zmienne U-Boot bez zmian, nieaktywny slot **nietknięty** (sha256 pierwszych 128 MiB przed = po) |
    | S06-V11 | **Pozytyw** | `ota-scenarios.sh positive good.swu` → reboot → `ota-scenarios.sh confirm` | `active` zmienione, `upgrade_available` → 0 po potwierdzeniu |
    | S06-V12 | **Power-loss (QEMU)** | w trakcie `ota-apply` zabij proces QEMU (`kill -9`); dysk = overlay qcow2; uruchom ponownie | system wstaje ze **starego** slotu |
    | S06-V13 | **Rollback po nieudanym starcie** | zainstaluj poprawnie podpisany artefakt z celowo zepsutym userlandem (nie woła `ota-confirm`) | po `bootlimit` (3) prób **automatyczny powrót** do starego slotu |
    | S06-V14 | **Anti-rollback** | artefakt z licznikiem < `ota-counter read` | odmowa w logu swupdate (`ANTI-ROLLBACK … odrzucony`) |
    | S06-V15 | **Provisioning przeżywa** | `echo ok > /data/provisioning.marker` przed update | plik i zawartość identyczne po update i po rollbacku |

    !!! tip "Power-loss w QEMU jest pełnoprawnym dowodem na poziomie V"
        Uruchom QEMU z dyskiem jako overlay (`qemu-img create -b obraz.wic -F raw -f qcow2 test.qcow2`), a w trakcie kopiowania slotu zabij proces. To odtwarza nagłe przerwanie zapisu bez ryzyka dla karty SD. Na RPi5 powtórz raz dla pewności — fizyczne odcięcie zasilania obejmuje zachowanie kontrolera pamięci i zapisów `saveenv`.

??? abstract "Poziom 3 — RPi5"
    Uruchom: `lab-verify 6` (skrypt: `/usr/share/embedded-lab/verification/stage-06/verify.sh`)

    | ID | Scenariusz | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S06-R1 … R7 | Stan i konfiguracja | `lab-verify 6` | PASS |
    | S06-R8 | Licznik NV w TPM | `ota-counter read` | liczba (RPi5) |
    | S06-R9 | Licznik DA TPM | `tpm2_getcap properties-variable` | 0 (WARN) |
    | S06-R10 | **Negatywy** | `ota-scenarios.sh negatives good.swu unsigned.swu tampered.swu wrongkey.swu` | każdy zły: **rc≠0**, zmienne U-Boot bez zmian, nieaktywny slot **nietknięty** (sha256 pierwszych 128 MiB przed = po) |
    | S06-R11 | **Pozytyw** | `ota-scenarios.sh positive good.swu` → reboot → `ota-scenarios.sh confirm` | `active` zmienione, `upgrade_available` → 0 po potwierdzeniu |
    | S06-R12 | **Power-loss (RPi5) — bez odcinania zasilania** | symulacja nieudanego startu jak w R13; fizyczne odcięcie tylko opcjonalnie na zapasowej karcie | start ze starego slotu; licznik DA TPM bez zmian |
    | S06-R13 | **Rollback po nieudanym starcie** | zainstaluj poprawnie podpisany artefakt z celowo zepsutym userlandem (nie woła `ota-confirm`) | po `bootlimit` (3) prób **automatyczny powrót** do starego slotu |
    | S06-R14 | **Anti-rollback** | artefakt z licznikiem < `ota-counter read` | odmowa w logu swupdate (`ANTI-ROLLBACK … odrzucony`) |
    | S06-R15 | **Provisioning przeżywa** | `echo ok > /data/provisioning.marker` przed update | plik i zawartość identyczne po update i po rollbacku |
