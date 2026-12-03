# Dowody · zadanie 03 · Peryferia

Kryteria: **C1** lista peryferiów z dowodem działania · **C2** sterownik i DT dla dwóch · **C3** wyłączenie i włączenie przez DT

| Plik | Kryt. | Co to jest |
|---|---|---|
| `rpi5-glowny-010453.log` | C1 C2 | **główny dowód:** PASS 14 / FAIL 0, 10 peryferiów, sterowniki i węzły DT |
| `functional-proof.log` | C1 | USB, GPIO, I2C (bez podłączonych układów), SPI, audio, HDMI |
| `wifi-scan-bands.log` | C1 | trafienia skanu: 2437 MHz (2.4 GHz) i 5180 MHz (5 GHz) |
| `toggle-i2c-20261202-005342/` | C3 | `toggle.log` (3 fazy), `config-*.txt`, `dt-*.dts`, diffy DT `okay` ↔ `disabled`, `report-after.txt` |
| `rpi5-i2c-fail-004807.log` | C1 | FAIL I2C: moduł `i2c-dev` jeszcze niezaładowany |
| `rpi5-po-i2c-dev-005311.log` | C1 | po załadowaniu `i2c-dev`: PASS 14 |
| `rpi5-przelaczanie-i2c-005556.log, …-005825.log` | C1 C3 | przebiegi z próbami przełączania I2C: PASS 14 |
| `rpi5-wifi5ghz-fail-010210.log` | C1 | po włączeniu I2C: FAIL 5 GHz z pojedynczego skanu |
| `CRITERIA-rpi5.md` | C1–C3 | C3 = RĘCZNE, bo przełączenie robi osobny `toggle-test.sh` |

Końcówka nazwy logu przebiegu to czas z oryginalnej nazwy `verify-<poziom>-<data>-<czas>.log`, do której odwołuje się `CRITERIA-*.md` i treść logów. Przebiegi z FAIL zostawiłem celowo. MAC i numer seryjny są zamaskowane.

Portal: [Dowody · etap 03](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-03/)
