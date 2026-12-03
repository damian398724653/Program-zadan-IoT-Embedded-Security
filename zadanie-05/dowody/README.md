# Dowody · zadanie 05 · LUKS + TPM sealing

Kryteria: **C1** auto-unlock tylko przy nienaruszonym rozruchu · **C2** odmowa po manipulacji i recovery hasłem · **C3** aktualizacja z re-sealingiem

| Plik | Kryt. | Co to jest |
|---|---|---|
| `rpi5-glowny-111638.log` | C1 C2 | **główny dowód:** PASS 12 / FAIL 0, LUKS2, polityka PCR 0,1,4,5,7, odmowa po `tpm2_pcrextend` |
| `host-swtpm-234046.log` | C2 C3 | swtpm: zmiana kernela i `cmdline.txt`, seal, update; PASS 16 / FAIL 0 |
| `positive.log` | C1 | `UNLOCKED(current)`, `/data` zamontowane |
| `negative-cmdline.log` | C2 | `luks-tpm-unlock` w stanie odmowy (`LOCKED`) |
| `recovery.log` | C2 | odblokowanie hasłem przez `luks-tpm-recover` |
| `da-lockout.log` | C2 | licznik prób TPM (DA) = 0 po testach |
| `update.log` | C3 | klucz pod przewidywane PCR (`next`), wszystkie `ZGODNE` |
| `update-refused-untrusted.log` | C3 | odmowa aktualizacji z niezaufanego stanu |

Końcówka nazwy logu przebiegu to czas z oryginalnej nazwy `verify-<poziom>-<data>-<czas>.log`, do której odwołuje się `CRITERIA-*.md` i treść logów. `positive.log`, `negative-cmdline.log` i `recovery.log` nie mają nagłówka z datą.

Portal: [Dowody · etap 05](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-05/)
