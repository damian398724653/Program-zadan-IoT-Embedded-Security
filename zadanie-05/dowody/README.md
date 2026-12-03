# Dowody · zadanie 05 · LUKS + TPM sealing

| Plik | Co to jest |
|---|---|
| `verify-rpi5-20250626-111638.log` | **główny dowód:** przebieg RPi5, PASS 12 / FAIL 0 (LUKS2, 2 sloty, polityka PCR 0,1,4,5,7, odmowa po `tpm2_pcrextend` S05-R13) |
| `verify-host-20261201-234046.log` | przebieg HOST na swtpm: 16 scenariuszy (zmiana kernela i `cmdline.txt`, seal, update), PASS 16 / FAIL 0 |
| `positive.log` | automatyczne odblokowanie: `UNLOCKED(current)`, `/data` zamontowane (S05-R12) |
| `negative-cmdline.log` | komunikat `luks-tpm-unlock` w stanie odmowy (`LOCKED`) |
| `recovery.log` | odblokowanie hasłem awaryjnym przez `luks-tpm-recover` (S05-R14) |
| `update.log` | aktualizacja: klucz zapieczętowany pod przewidywane PCR (`next`), wszystkie PCR `ZGODNE` (S05-R15) |
| `update-refused-untrusted.log` | odmowa aktualizacji z niezaufanego stanu (PCR już niezgodne) |
| `da-lockout.log` | licznik prób TPM (DA lockout) = 0 po testach (S05-R16) |

`positive.log`, `negative-cmdline.log` i `recovery.log` nie mają nagłówka z datą i poleceniem. Daty `2025-06-26` pochodzą z niezsynchronizowanego zegara RPi5.

Portal: [Dowody · etap 05](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-05/)
