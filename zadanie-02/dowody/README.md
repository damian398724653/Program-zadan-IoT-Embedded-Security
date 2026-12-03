# Dowody · zadanie 02 · Gentoo na Raspberry Pi 5

Kryteria: **C1** bootuje na płytce · **C2** binhost zamiast kompilacji na RPi · **C3** SSH, konto nie-root, porządek

| Plik | Kryt. | Co to jest |
|---|---|---|
| `verify-rpi5-20261202-004528.log` | C1–C3 | **główny dowód:** PASS 15 / FAIL 0, w tym S02-R17 (notatka) |
| `verify-rpi5-19700101-000034.log` | C1 | przebieg tuż po odcięciu zasilania, S02-R16 PASS (data 1970: zegar przed NTP) |
| `verify-rpi5-20261202-003721.log` | C1–C3 | pierwszy przebieg, PASS 14 (restart i notatka jeszcze otwarte) |
| `restart-ssh.log` | C1 | nowy `boot_id` po odcięciu zasilania (przez `sudo`; „SSH OK” to stały napis) |
| `dlaczego-binhost.txt` | C2 | krótkie uzasadnienie (ucięte; pełne w notatce) |
| `zasilanie.log` | C3 | brak undervoltage w `dmesg` i `hwmon` (do WARN S02-R11) |
| `CRITERIA-rpi5.md` | C1–C3 | z przebiegu `004528` (S02-R16 był w nim jeszcze MANUAL) |


Portal: [Dowody · etap 02](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-02/)
