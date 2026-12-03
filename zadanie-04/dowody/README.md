# Dowody · zadanie 04 · Yocto, TPM, OP-TEE, PKCS#11

| Plik | Co to jest |
|---|---|
| `verify-rpi5-20250626-084453.log` | przebieg przerwany przy podawaniu PIN-ów do demo PKCS#11 (S04-R11), bez podsumowania |
| `verify-rpi5-20250626-084559.log` | przebieg RPi5 z **S04-R11 PASS**: klucz w TPM i podpis przez PKCS#11; PASS 11 |
| `verify-rpi5-20250626-085443.log` | przebieg bez trybu prowadzonego: PASS 10, S04-R11 i R12 jako MANUAL |
| `verify-rpi5-20250626-085521.log` | **główny dowód:** przebieg RPi5, PASS 11, mapa PCR 0–7 i **S04-R12 PASS** (powtarzalność PCR) |
| `pcr-snapshots.txt` | PCR 0–7 w 3 startach po odcięciu zasilania, identyczne; 4. wpis to powtórny zapis z 3. rozruchu (ten sam `boot_id`) |
| `pkcs11-tpm.log` | klucz RSA-2048 w TPM (`never extractable`), podpis przez PKCS#11, `Verified OK` |
| `xtest.log` | OP-TEE `xtest` (regression + pkcs11) w QEMU ARMv8: 136 przypadków, 0 błędów |
| `pkcs11-optee.log` | OP-TEE 4.1 w QEMU ARMv8: lista TA, token PKCS#11 TA, podpis przez OpenSC i libp11, `Verified OK` |
| `CRITERIA-rpi5.md` | kryteria C1–C5 → kontrole → pliki, wygenerowane z przebiegu `085521` (S04-R11 PASS jest w `084559`) |

Daty `2025-06-26` pochodzą z niezsynchronizowanego zegara RPi5. Brak w repo: logu powtarzalnego builda i startu obrazu `qemu-tpm` w QEMU (kryterium C1).

Portal: [Dowody · etap 04](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-04/)
