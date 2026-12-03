# Evidence · etap 03 · Peryferia: SUCCESS

| Plik | Co dowodzi |
|---|---|
| `verify-rpi5-20261202-010453.log` | końcowy przebieg RPi5: PASS 14 / FAIL 0 |
| `verify-rpi5-20261202-00*.log`, `…010210.log` | wcześniejsze przebiegi (w tym FAIL I2C przed `i2c-dev` i pojedynczy skan bez 5 GHz) |
| `toggle-i2c-20261202-005342/` | I2C wyłączone i włączone przez `dtparam=i2c_arm`: `toggle.log`, `config-*.txt`, `dt-*.dts`, diffy DT |
| `functional-proof.log` | wyliczenie urządzeń USB, GPIO, I2C (skan bez podłączonych układów), SPI, audio, HDMI |
| `wifi-scan-bands.log` | sieci 2.4 GHz (2437) i 5 GHz (5180) |
| `CRITERIA-rpi5.md` | kryteria → kontrole → pliki (C3 = RĘCZNE, bo przełączenie zrobiono osobnym `toggle-test.sh`) |

MAC i numer seryjny płytki w zrzutach DT są zamaskowane.
Portal: [Dowody · etap 03](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-03/)
