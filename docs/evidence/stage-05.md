# Dowody · etap 05 · LUKS + TPM sealing

<span class="lab-badge lab-badge--success">SUCCESS</span> · **RPi5 + TPM** PASS 12 / FAIL 0 · **HOST (swtpm)** PASS 16 / FAIL 0

!!! success "Co udowodniono"
    - Partycja `/data` (`/dev/mmcblk0p3`) to **LUKS2**, `aes-xts-plain64`, 512 bit. Ma ≥ 2 sloty: TPM i passphrase recovery.
    - Klucz jest zapieczętowany pod polityką **`sha256:0,1,4,5,7`**. W stanie zaufanym: `UNLOCKED(current)` i `/data` zamontowane bez hasła.
    - **Negatyw na sprzęcie:** po `tpm2_pcrextend` PCR5 TPM odmawia unseal (S05-R13 PASS w `verify-rpi5-20250626-111638.log`). `/boot` i dane pozostają nietknięte. `negative-cmdline.log` zawiera komunikat `luks-tpm-unlock` w stanie odmowy (`LOCKED: polityka PCR niespelniona`).
    - **Recovery:** odblokowanie passphrase przez `luks-tpm-recover` i ponowne zamontowanie `/data`.
    - **Aktualizacja:** `next.*` jest pieczętowane pod przewidywane PCR, wszystkie PCR polityki są `ZGODNE`, a stara polityka nadal działa (rollback). Z niezaufanego stanu aktualizacja jest **odrzucana** (`policy check failed`).
    - Licznik dictionary-attack po testach negatywnych = 0.
    - Pełny scenariusz z **nowym kernelem**, zmianą `cmdline.txt` i `config.txt` był symulowany na swtpm, bo na RPi5 mógłby uszkodzić system: S05-H1 … H15 PASS.

!!! warning "Ograniczenia dowodów"
    - `positive.log`, `negative-cmdline.log` i `recovery.log` to zapisane wyjścia poleceń **bez nagłówka** z datą i poleceniem (tryb `--guided` dopisuje taki nagłówek). Nie da się z nich odczytać, kiedy i na którym przebiegu powstały.
    - `recovery.log` to wyjście `luks-tpm-recover` (pełna ścieżka recovery), a nie `cryptsetup --test-passphrase`, które opisuje procedura S05-R14.
    - Granice modelu bezpieczeństwa (rootfs poza pomiarem, unseal możliwy po starcie dla roota) opisuje [notatka 05](../engineering-notes/stage-05.md#mini-threat-model-3-zdania).

## Zamknięcie kroków ręcznych

| ID | Krok | Dowód |
|---|---|---|
| S05-R12 | Pozytyw: reboot bez zmian, `UNLOCKED` | [`positive.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/positive.log) |
| S05-R13 | Negatyw (automat PASS) | [`negative-cmdline.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/negative-cmdline.log) |
| S05-R14 | Recovery passphrase | [`recovery.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/recovery.log) |
| S05-R15 | Update z re-sealingiem | [`update.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/update.log), [`update-refused-untrusted.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/update-refused-untrusted.log) |
| S05-R16 | Licznik DA po negatywach | [`da-lockout.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/da-lockout.log) |
| S05-H16 (WARN) | Ograniczenie modelu: pomiar w userspace | świadomie opisane ryzyko resztkowe, patrz [notatka 05](../engineering-notes/stage-05.md) |

## Logi RPi5

??? success "positive.log · negative-cmdline.log · recovery.log"
    ```text
    --8<-- "evidence/stage-05/positive.log"
    ```
    ```text
    --8<-- "evidence/stage-05/negative-cmdline.log"
    ```
    ```text
    --8<-- "evidence/stage-05/recovery.log"
    ```

??? success "update.log · update-refused-untrusted.log"
    ```text
    --8<-- "evidence/stage-05/update.log"
    ```
    ```text
    --8<-- "evidence/stage-05/update-refused-untrusted.log"
    ```

??? success "da-lockout.log"
    ```text
    --8<-- "evidence/stage-05/da-lockout.log"
    ```

??? success "verify-rpi5-20250626-111638.log: pełny przebieg na RPi5"
    ```text
    --8<-- "evidence/stage-05/verify-rpi5-20250626-111638.log"
    ```

## Log HOST (swtpm)

??? success "verify-host-20261201-234046.log: 16 scenariuszy PCR / seal / update"
    ```text
    --8<-- "evidence/stage-05/verify-host-20261201-234046.log"
    ```
