# Weryfikacja 04 · Yocto + measured boot (TPM) + TEE + PKCS#11

!!! success "Wynik: SUCCESS · RPi5 PASS 11 / FAIL 0 · OP-TEE xtest 0 błędów (QEMU ARMv8)"
    S04-R11 (PKCS#11 na TPM) i S04-R12 (powtarzalność PCR) zamknięte w trybie `--guided`. S04-R13 (OP-TEE na RPi5) to świadomy WARN, bo program dopuszcza QEMU ARMv8. Logi: [Dowody · etap 04](../evidence/stage-04.md).

## Plan testów

Zasada „QEMU najpierw” — mapę PCR 0–7 i OP-TEE dowodzisz bezpiecznie na VM, a na RPi5 potwierdzasz fizyczny TPM.

| Poziom | Po co | Polecenie |
|---|---|---|
| HOST | warstwy Yocto, powtarzalność builda (szybko) | `bash verification/stage-04/verify.sh host` |
| VM | **mapa PCR 0–7, event log, OP-TEE `xtest`** (QEMU ARM64 + swtpm) | `bash verification/stage-04/verify.sh vm` |
| RPi5 | fizyczny TPM, PKCS#11, powtarzalność PCR (3 starty po odcięciu zasilania) | `lab-verify 4`<br>`/usr/share/embedded-lab/verification/stage-04/verify.sh` |

## Kryteria i dowody

| # | Kryterium | Dowody |
|---|---|---|
| C1 | Własna warstwa Yocto, **czysty podział BSP / distro / aplikacje**; obraz buduje się **powtarzalnie** i odpala też pod **QEMU ARM64** | S04-H3 … H9, S04-V* |
| C2 | **Measured boot**: kolejne etapy rozszerzają PCR-y; umie pokazać i objaśnić **mapę PCR 0–7** | S04-V6 … V9, S04-R6 … R9 |
| C3 | `tpm2-tools` + `tpm2-pkcs11`: klucz w TPM, **podpis przez PKCS#11** | S04-V12, S04-R11 |
| C4 | **OP-TEE** (RPi lub QEMU ARMv8): `xtest` przechodzi; PKCS#11 TA spięte z libp11/OpenSC | S04-V13 … V15, S04-R13 |
| C5 | Notatka: TPM vs TEE — co chroni przed czym, kiedy który | S04-H10 |

??? abstract "Poziom 1 — HOST"
    | ID | Co dowodzi | Jak | Oczekiwany wynik |
    |---|---|---|---|
    | S04-H1 | Skrypt budujący poprawny | `bash -n` + `shellcheck` | PASS |
    | S04-H2 | Host ma zależności | `Yocto.sh check --profile qemu-tpm` | PASS (WARN: wypisze brakujące pakiety) |
    | S04-H3a/b/c | Trzy warstwy: `meta-rpi5-bsp`, `-distro`, `-apps` | `conf/layer.conf` w każdej | PASS |
    | S04-H4 | Rewizje upstream przypięte | `layers.lock` | niepusty plik |
    | S04-H5 | **Podział odpowiedzialności** | `IMAGE_INSTALL` tylko w warstwie aplikacji | PASS (BSP i distro go nie zawierają) |
    | S04-H6 | Definicja distro | `conf/distro/*.conf` w warstwie distro | PASS |
    | S04-H7 | Warstwy widoczne dla bitbake | `bitbake-layers show-layers > evidence/stage-04/layers.txt` | trzy warstwy rpi5 + upstream |
    | S04-H8 | **Powtarzalność buildu** | `rm -rf build-qemu-tpm/tmp`, ponowny `bitbake`; `diff` plików `*.manifest` | diff pusty (te same pakiety i wersje) |
    | S04-H9 | Obraz startuje pod QEMU | `./scripts/Yocto.sh run --profile qemu-tpm` | login prompt; log do evidence |
    | S04-H10 | Notatka | automat: TPM vs TEE, **tabela PCR 0–7 (8 wierszy)**, threat model | PASS |

    !!! note "Czym jest „powtarzalny build" tutaj"
        Dowodem jest: te same rewizje warstw (`layers.lock`), czysty `tmp`, identyczny manifest pakietów. Bit-w-bit powtarzalność obrazu to dużo twardsze kryterium (znaczniki czasu) i nie jest wymagana programem.

??? abstract "Poziom 2 — VM (QEMU ARM64 + swtpm)"
    To tutaj udowadniasz **mapę PCR 0–7**, bo UEFI w QEMU mierzy rozruch (RPi5 nie).

    | ID | Co dowodzi | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S04-V1 | TPM widoczny | `ls /dev/tpm0 /dev/tpmrm0` | oba węzły |
    | S04-V2 | Typ TPM | `tpm2_getcap properties-fixed` | producent swtpm (`IBM`) |
    | S04-V3 | TPM odpowiada | `tpm2_getrandom 8 --hex` | 16 znaków hex |
    | S04-V4 | Stan PCR | `tpm2_pcrread sha256:0,1,2,3,4,5,6,7` | zapisz do evidence |
    | S04-V5 | Licznik DA | `tpm2_getcap properties-variable` | `LOCKOUT_COUNTER: 0` |
    | S04-V6 | Firmware **mierzy** | PCR 0–7 niezerowe | PASS (FAIL = brak TCG2/UEFI w profilu) |
    | S04-V7 | Log zdarzeń TCG | `/sys/kernel/security/tpm0/binary_bios_measurements` | plik czytelny |
    | S04-V8 | **Kto rozszerzył który PCR** | `tpm2_eventlog <plik> \| less` | zdarzenia przypisane do PCR (podsumowanie w wyniku) |
    | S04-V9 | Mapa PCR z objaśnieniem | `pcr-map` | tabela PCR 0–7 |
    | S04-V10 | Pomiar userspace | `systemctl is-active measured-boot` | active (WARN gdy nie) |
    | S04-V11 | Narzędzia PKCS#11 | `command -v tpm2_ptool` | ścieżka |
    | S04-V12 | **Klucz w TPM + podpis PKCS#11** | `SOPIN=… USERPIN=… tpm-pkcs11-demo` | podpis weryfikuje się `openssl` |
    | S04-V13 | OP-TEE obecne | `ls /dev/tee0 /dev/teepriv0` | (profil `qemu-optee`) |
    | S04-V14 | `xtest` | `xtest` jako root | końcowe podsumowanie „… of which 0 failed" |
    | S04-V15 | PKCS#11 TA | `pkcs11-tool --module <libckteec.so> -L`, potem podpis | token OP-TEE widoczny; ścieżka biblioteki zależy od obrazu |

    **Mapa PCR 0–7 (do omówienia na tablicy)**

    | PCR | Co zawiera (TCG PC Client) | Kto to wpisuje w QEMU/UEFI | Zmiana oznacza |
    |---|---|---|---|
    | 0 | kod firmware (platform firmware) | UEFI | podmiana/aktualizacja firmware |
    | 1 | konfiguracja firmware | UEFI | zmiana ustawień/urządzeń platformy |
    | 2 | kod rozszerzeń (option ROM, sterowniki UEFI) | UEFI | nowy/zmieniony sterownik |
    | 3 | konfiguracja rozszerzeń | UEFI | j.w. |
    | 4 | boot manager i załadowane obrazy (loader, kernel EFI) | UEFI | zmiana bootloadera/kernela |
    | 5 | konfiguracja boot managera, tablica GPT | UEFI | zmiana układu dysku / wpisów boot |
    | 6 | stan wznowienia / dane producenta | UEFI | rzadko używane |
    | 7 | **polityka Secure Boot** (PK, KEK, db, dbx) | UEFI | włączenie/wyłączenie Secure Boot, zmiana kluczy |

    Na RPi5 `measured-boot.service` **emuluje** podobną strukturę z userspace (kernel→PCR4, cmdline→PCR5, config.txt/overlay→PCR1…), co pokazuje `pcr-map`. Na demo mów wprost, że to uproszczenie i dlaczego.

??? abstract "Poziom 3 — RPi5 + TPM (LetsTrust, Infineon SPI)"
    | ID | Co dowodzi | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S04-R1 | TPM podłączony i widziany | `ls /dev/tpm0 /dev/tpmrm0` | oba węzły (brak = overlay SPI/okablowanie) |
    | S04-R2 | Producent | `tpm2_getcap properties-fixed` | `IFX` (Infineon) |
    | S04-R3 | TPM odpowiada | `tpm2_getrandom` | hex |
    | S04-R4 | PCR | `tpm2_pcrread` | zapisz |
    | S04-R5 | Licznik DA | `LOCKOUT_COUNTER` | 0 |
    | S04-R6 | PCR niezerowe | po `measured-boot` | WARN-info: to efekt userspace |
    | S04-R7 | **Baseline = 0** | `/var/lib/luks-tpm/pcr-baseline.txt` | zera ⇒ firmware niczego nie mierzy |
    | S04-R8 | Pomiar wykonany | `measured-boot.service`, `events.log` ≥ 7 zdarzeń | PASS |
    | S04-R9 | Mapa | `pcr-map` | PCR 0–7 + zdarzenia |
    | S04-R10/R11 | PKCS#11 na fizycznym TPM | `tpm2_ptool`, `tpm-pkcs11-demo` | podpis weryfikuje się |
    | S04-R12 | **Powtarzalność PCR** | po każdym z 3 startów **po odcięciu zasilania** (`poweroff`, zasilanie out ~10 s; sam `reboot` nie musi zerować PCR): `bash /usr/share/embedded-lab/verification/stage-04/pcr-snapshot.sh` | „IDENTYCZNE jak poprzedni rozruch" |
    | S04-R13 | OP-TEE na RPi5 | `ls /dev/tee0` | WARN dopuszczalny: program pozwala zaliczyć OP-TEE przez QEMU ARMv8 |

??? abstract "Testy negatywne"
    - Zmień `cmdline.txt` **tylko w VM (QEMU)**, nie na RPi5: `pcr-snapshot.sh` ma pokazać **zmianę PCR5** (i tylko jego, o ile nic innego się nie zmieniło).
    - Podmień `kernel_2712.img` na zmodyfikowany: zmiana PCR4.
    - Spróbuj podpisu PKCS#11 ze złym PIN-em: odmowa. Każda taka próba podbija licznik DA TPM.
