# Evidence · etap 04 · Yocto + measured boot + TEE + PKCS#11: SUCCESS

| Plik | Co dowodzi |
|---|---|
| `verify-rpi5-20250626-085521.log` | przebieg RPi5: PASS 11, mapa PCR 0–7, **S04-R12 PASS** |
| `verify-rpi5-20250626-084559.log` | przebieg RPi5 z **S04-R11 PASS** (PKCS#11 na TPM) |
| `verify-rpi5-20250626-084453.log`, `verify-rpi5-20250626-085443.log` | przebiegi pomocnicze |
| `CRITERIA-rpi5.md` | kryteria C1–C5 → kontrole → pliki (z przebiegu `085521`; S04-R11 PASS jest w `084559`) |
| `pcr-snapshots.txt` | PCR 0–7 w 3 startach po odcięciu zasilania (identyczne); 4. wpis to powtórny zapis z 3. rozruchu (ten sam `boot_id`) |
| `pkcs11-tpm.log` | klucz RSA-2048 w TPM (`never extractable`), podpis PKCS#11, `Verified OK` |
| `pkcs11-optee.log` | OP-TEE 4.1 (QEMU ARMv8), lista TA, token PKCS#11 TA |
| `xtest.log` | `xtest` regression+pkcs11: 136 przypadków, 0 błędów |

Daty `2025-06-26` pochodzą z niezsynchronizowanego zegara RPi5 (brak RTC z baterią). Brak w repo: logu powtarzalnego builda i startu obrazu `qemu-tpm` w QEMU (kryterium C1).

Portal: [Dowody · etap 04](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-04/)
