# Dowody · zadanie 04 · Yocto, TPM, OP-TEE, PKCS#11

Kryteria: **C1** warstwy Yocto, QEMU ARM64 · **C2** measured boot, mapa PCR · **C3** klucz w TPM, podpis PKCS#11 · **C4** OP-TEE, xtest, PKCS#11 TA · **C5** notatka TPM vs TEE ([notatka](../notatka.md))

| Plik | Kryt. | Co to jest |
|---|---|---|
| `rpi5-glowny-085521.log` | C2 | **główny dowód:** PASS 11, mapa PCR 0–7, S04-R12 PASS |
| `pcr-snapshots.txt` | C2 | PCR 0–7 w 3 zimnych startach, identyczne (4. wpis = ten sam `boot_id` co 3.) |
| `rpi5-pkcs11-084559.log` | C3 | S04-R11 PASS: klucz w TPM, podpis przez PKCS#11 |
| `pkcs11-tpm.log` | C3 | RSA-2048 w TPM (`never extractable`), `Verified OK` |
| `xtest.log` | C4 | `xtest` w QEMU ARMv8: 136 przypadków, 0 błędów |
| `pkcs11-optee.log` | C4 | OP-TEE 4.1: TA, token PKCS#11 TA, podpis przez OpenSC i libp11 |
| `rpi5-bez-prowadzenia-085443.log` | C2 | przebieg bez trybu prowadzonego: PASS 10, R11 i R12 jako MANUAL |
| `rpi5-przerwany-084453.log` | C3 | przebieg przerwany przy podawaniu PIN-ów, bez podsumowania |
| `CRITERIA-rpi5.md` | C1–C5 | z przebiegu `085521` (S04-R11 PASS jest w `084559`) |

Końcówka nazwy logu przebiegu to czas z oryginalnej nazwy `verify-<poziom>-<data>-<czas>.log`, do której odwołuje się `CRITERIA-*.md` i treść logów. C1: brak logu powtarzalnego builda i startu `qemu-tpm` w QEMU. Daty `2025-06-26` pochodzą z zegara RPi5.

Portal: [Dowody · etap 04](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-04/)
