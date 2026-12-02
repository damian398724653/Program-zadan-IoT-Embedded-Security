# Weryfikacja 05 · Szyfrowanie storage: LUKS + TPM sealing

!!! success "Wynik: SUCCESS · RPi5 PASS 12 / FAIL 0 · HOST (swtpm) PASS 16 / FAIL 0"
    Kroki ręczne S05-R12, R14, R15 i R16 mają osobne logi, a negatyw S05-R13 przechodzi automatycznie. S05-H16 to opisane ryzyko resztkowe pomiaru w userspace. Logi: [Dowody · etap 05](../evidence/stage-05.md).

## Plan testów

Symulujemy tylko to, co grozi uszkodzeniem urządzenia (zmiana `cmdline.txt`/kernela, re-seal) — na swtpm i w VM. Wszystko inne sprawdzasz od razu na RPi5. Świeży obraz nie ma jeszcze LUKS: skrypt pokaże `MANUAL` z `luks-tpm-provision` (kasuje partycję danych — rób raz, świadomie) zamiast `FAIL`.

| Poziom | Po co | Polecenie |
|---|---|---|
| HOST | **logika PCR / seal / update na swtpm** (16 testów, bez sprzętu) | `bash verification/stage-05/verify.sh host` |
| VM | opcjonalnie: przećwiczenie LUKS bez ryzyka dla karty | `bash verification/stage-05/verify.sh vm` |
| RPi5 | **tu zdajesz**: stan, pozytyw, bezpieczny negatyw (zmiana PCR5 w TPM, bez ruszania `/boot`), recovery | `lab-verify 5`<br>`/usr/share/embedded-lab/verification/stage-05/verify.sh` |

## Kryteria i dowody

| # | Kryterium | Dowody |
|---|---|---|
| C1 | Partycja otwiera się automatycznie **wyłącznie przy nienaruszonym łańcuchu bootowania** | S05-H4, H5, V12, R12 |
| C2 | Po manipulacji (zmiana kernela/konfiguracji): **odmowa + ścieżka recovery z passphrase** | S05-H7 … H9, V13, V14, R13, R14 |
| C3 | **Scenariusz aktualizacji**: nowe PCR → re-sealing wpisany w procedurę update'u, opisany w notatce | S05-H11 … H15, V15, R15 |

??? abstract "Poziom 1 — HOST (swtpm)"
    Test uruchamia **te same skrypty, które trafiają do obrazu** (`measure-lib.sh`, `luks-tpm-lib.sh`, `measured-boot.sh`, `luks-tpm-update.sh` — wycinane z `scripts/Yocto.sh`) na programowym TPM. „Restart" to `Shutdown(CLEAR)` + reinit + `Startup(CLEAR)`, czyli PCR wracają do zera tak jak po czystym rebocie.

    | ID | Co dowodzi | Oczekiwany wynik |
    |---|---|---|
    | S05-H1 | swtpm startuje czysto | PCR 0–7 = 0 |
    | S05-H2 / H2b | `measured-boot` pracuje | ≥ 7 zdarzeń w `events.log`; PCR 0,1,4,5,7 ≠ 0 |
    | S05-H3 | **Seal** klucza pod polityką PCR 0,1,4,5,7 | sukces |
    | S05-H4 | **Auto-unlock** w stanie zaufanym | odpieczętowany klucz = oryginał |
    | S05-H5 | Powtarzalność | te same pliki ⇒ identyczne PCR po ponownym starcie |
    | S05-H6 | Powtarzalny unseal | działa po restarcie |
    | S05-H7 | **Odmowa po zmianie `cmdline.txt`** | PCR5 inny ⇒ unseal odmawia |
    | S05-H8 | **Odmowa po zmianie kernela** | PCR4 inny ⇒ odmowa |
    | S05-H9 | **Odmowa po zmianie `config.txt`/overlay** | PCR1 inny ⇒ odmowa |
    | S05-H10 | Powrót do stanu zaufanego | auto-unlock znów działa |
    | S05-H11 | `luks-tpm-update prepare` | powstaje `next.{pub,priv,sel}` |
    | S05-H12 | Start z nowym kernelem | stara polityka (`current`) odmawia |
    | S05-H13 | … a nowa (`next`) odblokowuje **ten sam klucz** | klucz identyczny ⇒ bez ponownego szyfrowania danych |
    | S05-H14 | Przewidziane PCR = żywe PCR | `luks-tpm-update status`: ZGODNE |
    | S05-H15 | **Rollback kernela** | `current` nadal działa, bez ponownego sealingu |
    | S05-H16 | Znane ograniczenie | **WARN z założenia**: root powtarzający skróty z `events.log` odblokowuje klucz — pomiar userspace nie jest odporny na kod już działający z uprawnieniami roota |

    !!! info "Czego host NIE dowodzi"
        Warstwa dm-crypt/LUKS (slot z passphrase, `cryptsetup open`), fizyczne PCR RPi5 i prawdziwy TPM. To domykają poziomy VM i RPi5. S05-H16 ma trafić do **threat modelu** w notatce 05 (3 zdania).

??? abstract "Poziom 2 — VM (QEMU)"
    Uruchom: `bash verification/stage-05/verify.sh vm`

    Najpierw automat tylko do odczytu (bezpieczny dla danych), potem scenariusze ręczne. **Rób je na nośniku testowym** (obraz QEMU albo osobna karta), nie na danych, których nie chcesz stracić.

    | ID | Co dowodzi | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S05-V1 | Narzędzia w obrazie | `cryptsetup`, `tpm2_unseal` | obecne |
    | S05-V2 | Partycja danych to LUKS2 | `cryptsetup isLuks <dev>` | PASS |
    | S05-V3 | **Dwa sloty**: TPM + recovery | `cryptsetup luksDump <dev>` | ≥ 2 sloty |
    | S05-V4 | Zapieczętowany klucz | `/var/lib/luks-tpm/current.{pub,priv,sel}` | istnieją |
    | S05-V5 | Polityka PCR | `current.sel`, `SEAL_PCRS` | PCR zmieniające się przy manipulacji (0,1,4,5,7) |
    | S05-V6 | Pomiar w tym rozruchu | `events.log`, `pcr-after.txt` | niepuste |
    | S05-V7 | **Status odblokowania** | `cat /run/luks-tpm.status` | `UNLOCKED` w stanie zaufanym |
    | S05-V8 | Mapowanie i mount | `cryptsetup status securedata`, `findmnt /data` | aktywne |
    | S05-V9 | Przewidziane vs żywe PCR | `luks-tpm-update status` | ZGODNE |
    | S05-V10 | Licznik DA | `tpm2_getcap properties-variable` | 0 (WARN) |
    | S05-V11 | Baseline PCR | `pcr-baseline.txt` | zera (WARN) |
    | S05-V12 | **Pozytyw** | reboot bez zmian | `UNLOCKED`, `/data` bez pytania o hasło |
    | S05-V13 | **Negatyw** | dopisz `init=/bin/sh` do `cmdline.txt` (**backup!**), reboot | `LOCKED`, `/data` niedostępne |
    | S05-V14 | **Recovery** | w stanie LOCKED: `luks-tpm-recover` (passphrase) | `/data` otwarte; potem re-seal pod nowy stan |
    | S05-V15 | **Update** | `luks-tpm-update prepare --boot-dir <nowy>` → wgraj nowy kernel → reboot | `UNLOCKED` przez `next`, promocja `next → current` |
    | S05-V16 | Higiena DA | `tpm2_getcap properties-variable \| grep -i lockout` po negatywach | 0 lub `--clear-lockout` |

??? abstract "Poziom 3 — RPi5"
    Uruchom: `lab-verify 5` (skrypt: `/usr/share/embedded-lab/verification/stage-05/verify.sh`)

    | ID | Co dowodzi | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S05-R1 | Narzędzia w obrazie | `cryptsetup`, `tpm2_unseal` | obecne |
    | S05-R2 | Partycja danych to LUKS2 | `cryptsetup isLuks <dev>` | PASS |
    | S05-R3 | **Dwa sloty**: TPM + recovery | `cryptsetup luksDump <dev>` | ≥ 2 sloty |
    | S05-R4 | Zapieczętowany klucz | `/var/lib/luks-tpm/current.{pub,priv,sel}` | istnieją |
    | S05-R5 | Polityka PCR | `current.sel`, `SEAL_PCRS` | PCR zmieniające się przy manipulacji (0,1,4,5,7) |
    | S05-R6 | Pomiar w tym rozruchu | `events.log`, `pcr-after.txt` | niepuste |
    | S05-R7 | **Status odblokowania** | `cat /run/luks-tpm.status` | `UNLOCKED` w stanie zaufanym |
    | S05-R8 | Mapowanie i mount | `cryptsetup status securedata`, `findmnt /data` | aktywne |
    | S05-R9 | Przewidziane vs żywe PCR | `luks-tpm-update status` | ZGODNE |
    | S05-R10 | Licznik DA | `tpm2_getcap properties-variable` | 0 (WARN) |
    | S05-R11 | Baseline PCR | `pcr-baseline.txt` | zera (WARN) |
    | S05-R12 | **Pozytyw** | start po odcięciu zasilania, bez zmian | `UNLOCKED`, `/data` bez pytania o hasło |
    | S05-R13 | **Negatyw (bezpieczny)** | automat: `tpm2_pcrextend` PCR5 → próba unseal; `/boot` i dane nietknięte, reboot przywraca PCR | odmowa; po reboocie `UNLOCKED` |
    | S05-R14 | **Recovery** | `cryptsetup open --test-passphrase --key-slot 1` (bez odmontowywania `/data`); pełne `luks-tpm-recover` w stanie LOCKED opcjonalnie | passphrase otwiera slot 1; odmowę TPM pokazuje R13 |
    | S05-R15 | **Update (bez wgrywania kernela)** | `luks-tpm-update prepare --boot-dir /boot`, `luks-tpm-update status` | `ZGODNE`; pełny scenariusz z nowym kernelem: symulacja HOST (S05-H11 … H15) |
    | S05-R16 | Higiena DA | `tpm2_getcap properties-variable \| grep -i lockout` po negatywach | 0 lub `--clear-lockout` |

    **Procedura negatywu (S05-x13) — krok po kroku**

    ```bash
    sudo cp /boot/cmdline.txt /root/cmdline.txt.bak              # 1. backup
    echo ' init=/bin/sh' | sudo tee -a /boot/cmdline.txt         # 2. manipulacja
    sudo reboot                                                   # 3. restart (czysty = PCR od zera)
    cat /run/luks-tpm.status; findmnt /data || echo "brak /data" # 4. oczekiwane: LOCKED, brak /data
    # 5. recovery: luks-tpm-recover (passphrase), potem przywróć plik i re-seal
    sudo cp /root/cmdline.txt.bak /boot/cmdline.txt
    ```

    Zapisz zrzuty kroków 4 i 5 do `evidence/stage-05/`.
