# Dowody · etap 04 · Yocto + measured boot + TEE + PKCS#11

<span class="lab-badge lab-badge--success">SUCCESS</span> · **RPi5 + TPM Infineon SLB9672** · **QEMU ARMv8** (OP-TEE)

!!! success "Co udowodniono"
    - **TPM:** `/dev/tpm0` i `/dev/tpmrm0` są dostępne, producent `IFX`, `tpm2_getrandom` działa, licznik DA = 0.
    - **Pomiar rozruchu (z userspace):** baseline PCR = 0, więc firmware RPi5 niczego nie mierzy (S04-R7). `measured-boot.service` rozszerza PCR 0, 1, 4, 5, 7, a `pcr-map` pokazuje, które zdarzenie rozszerzyło który PCR.
    - **Powtarzalność:** identyczne PCR 0–7 w **3 startach po odcięciu zasilania** (3 różne `boot_id`). `pcr-snapshots.txt` ma 4 wpisy: czwarty (08:56:04) to drugi zapis z tego samego rozruchu co trzeci (ten sam `boot_id`), więc nie jest osobnym startem. Od 2026-12-03 `pcr-snapshot.sh` odmawia drugiego zapisu z tego samego rozruchu.
    - **PKCS#11 na TPM:** klucz RSA-2048 ma atrybuty `sensitive, always sensitive, never extractable, local`, a podpis `SHA256-RSA-PKCS` daje `Verified OK`.
    - **OP-TEE (QEMU ARMv8):** sterownik `optee: revision 4.1`. `xtest` regression+pkcs11 daje **136 przypadków, 32263 podtesty, 0 błędów**. Token PKCS#11 TA (`opteetoken`) generuje nieeksportowalny klucz przez OpenSC.

## Przebiegi na RPi5

| Log | PASS | FAIL | WARN | MANUAL | Uwagi |
|---|:---:|:---:|:---:|:---:|---|
| `verify-rpi5-20250626-084453.log` | 10 | 0 | — | — | pierwszy przebieg, przerwany przed krokami ręcznymi |
| `verify-rpi5-20250626-084559.log` | 11 | 0 | 1 | 1 | **S04-R11 PASS** (tryb `--guided`) |
| `verify-rpi5-20250626-085443.log` | 10 | 0 | 1 | 2 | przebieg kontrolny po starcie |
| `verify-rpi5-20250626-085521.log` | 11 | 0 | 1 | 1 | **S04-R12 PASS** (3. snapshot PCR) |

## Zamknięcie kroków ręcznych i ostrzeżeń

| ID | Krok | Dowód |
|---|---|---|
| S04-R11 | Klucz w TPM, podpis przez PKCS#11 | PASS w `084559`, [`pkcs11-tpm.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/pkcs11-tpm.log) |
| S04-R12 | Powtarzalność PCR po odcięciu zasilania | PASS w `085521`, [`pcr-snapshots.txt`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/pcr-snapshots.txt) |
| S04-R13 (WARN) | OP-TEE na RPi5 | brak dojrzałego portu na RPi5; program dopuszcza QEMU ARMv8: [`xtest.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/xtest.log), [`pkcs11-optee.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/pkcs11-optee.log) |

## Kryteria → kontrole (wygenerowane na RPi5)

--8<-- "zadanie-04/dowody/CRITERIA-rpi5.md:5:11"

`CRITERIA-rpi5.md` pochodzi z przebiegu `085521`, w którym S04-R11 jest `MANUAL`. PASS S04-R11 jest w przebiegu `084559`. Kryteria C1, C4 i C5 nie są sprawdzane na poziomie RPi5. C4 potwierdzają logi OP-TEE z QEMU ARMv8 (poniżej), a C5 [notatka 04](../engineering-notes/stage-04.md). Dla C1 nie ma jeszcze logu powtarzalnego builda ani startu obrazu w QEMU ARM64 (`verify.sh host` / `vm`).

## Logi

??? success "pcr-snapshots.txt: PCR 0–7 w kolejnych zimnych startach"
    ```text
    --8<-- "zadanie-04/dowody/pcr-snapshots.txt"
    ```

??? success "pkcs11-tpm.log: klucz w TPM + podpis PKCS#11"
    ```text
    --8<-- "zadanie-04/dowody/pkcs11-tpm.log"
    ```

??? success "pkcs11-optee.log: OP-TEE, Trusted Applications, PKCS#11 TA"
    ```text
    --8<-- "zadanie-04/dowody/pkcs11-optee.log"
    ```

??? success "xtest.log: początek i podsumowanie (pełny plik: 2364 linie)"
    ```text
    --8<-- "zadanie-04/dowody/xtest.log:1:12"
    [...]
    --8<-- "zadanie-04/dowody/xtest.log:2340:2364"
    ```
    Pełny log: [`zadanie-04/dowody/xtest.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/xtest.log).

??? success "verify-rpi5-20250626-085521.log: przebieg z mapą PCR (S04-R12 PASS)"
    ```text
    --8<-- "zadanie-04/dowody/verify-rpi5-20250626-085521.log"
    ```

??? note "verify-rpi5-20250626-084559.log: przebieg z S04-R11 PASS"
    ```text
    --8<-- "zadanie-04/dowody/verify-rpi5-20250626-084559.log"
    ```

??? note "verify-rpi5-20250626-084453.log i 085443.log: przebiegi pomocnicze"
    ```text
    --8<-- "zadanie-04/dowody/verify-rpi5-20250626-084453.log"
    ```
    ```text
    --8<-- "zadanie-04/dowody/verify-rpi5-20250626-085443.log"
    ```
