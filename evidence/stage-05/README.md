# Evidence · etap 05 · LUKS + TPM sealing: SUCCESS

| Plik | Co dowodzi |
|---|---|
| `verify-rpi5-20250626-111638.log` | przebieg RPi5: PASS 12 / FAIL 0 (LUKS2, polityka PCR 0,1,4,5,7, negatyw S05-R13) |
| `verify-host-20261201-234046.log` | HOST (swtpm): 16 scenariuszy PCR / seal / update, PASS 16 / FAIL 0 |
| `positive.log` | S05-R12: `UNLOCKED(current)`, `/data` zamontowane |
| `negative-cmdline.log` | S05-R13: `LOCKED: polityka PCR niespelniona` |
| `recovery.log` | S05-R14: odblokowanie passphrase |
| `update.log` | S05-R15: `next.*` pod przewidywane PCR, wszystkie `ZGODNE` |
| `update-refused-untrusted.log` | odmowa aktualizacji z niezaufanego stanu |
| `da-lockout.log` | S05-R16: licznik DA = 0 |

Portal: [Dowody · etap 05](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-05/)
