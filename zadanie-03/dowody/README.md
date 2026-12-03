# Dowody · zadanie 03 · Peryferia

| Plik | Co to jest |
|---|---|
| `verify-rpi5-20261202-004807.log` | pierwszy przebieg: PASS 13, FAIL I2C (S03-R7), bo moduł `i2c-dev` nie był jeszcze załadowany |
| `verify-rpi5-20261202-005311.log` | przebieg po załadowaniu `i2c-dev`: PASS 14 / FAIL 0 |
| `verify-rpi5-20261202-005556.log` | przebieg z rozpoczęciem przełączania I2C w trybie prowadzonym: PASS 14 / FAIL 0 |
| `verify-rpi5-20261202-005825.log` | jak wyżej, kolejna próba przełączania I2C: PASS 14 / FAIL 0 |
| `verify-rpi5-20261202-010210.log` | przebieg po ponownym włączeniu I2C: FAIL WiFi 5 GHz (S03-R3), bo pojedynczy skan nie złapał sieci 5 GHz |
| `verify-rpi5-20261202-010453.log` | **główny dowód:** końcowy przebieg RPi5, PASS 14 / FAIL 0 (10 peryferiów, sterowniki i węzły DT) |
| `toggle-i2c-20261202-005342/toggle.log` | przebieg wyłączenia i włączenia I2C przez Device Tree (3 fazy, 2 restarty) |
| `toggle-i2c-20261202-005342/config-before.txt, config-off.txt, config-on.txt` | `config.txt` przed zmianą, z `dtparam=i2c_arm=off` i po ponownym włączeniu |
| `toggle-i2c-20261202-005342/dt-before.dts, dt-off.dts, dt-on.dts` | Device Tree odczytany z działającego systemu w każdej fazie |
| `toggle-i2c-20261202-005342/dt-before-vs-off.diff, dt-off-vs-on.diff` | różnice DT: `status = "okay"` ↔ `"disabled"` |
| `toggle-i2c-20261202-005342/report-after.txt` | raport peryferiów tuż po ponownym włączeniu I2C (FAIL 5 GHz z pojedynczego skanu) |
| `functional-proof.log` | wyliczenie urządzeń: USB, GPIO, I2C (skan bez podłączonych układów), SPI, audio, HDMI |
| `wifi-scan-bands.log` | liczba trafień skanu WiFi na częstotliwość: 2437 MHz (2.4 GHz) i 5180 MHz (5 GHz) |
| `CRITERIA-rpi5.md` | kryteria C1–C3 → kontrole → pliki; C3 = RĘCZNE, bo przełączenie zrobiono osobnym `toggle-test.sh` |

Przebiegi z FAIL są zostawione celowo, żeby było widać, co i dlaczego poprawiłem. MAC i numer seryjny płytki są zamaskowane.

Portal: [Dowody · etap 03](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-03/)
