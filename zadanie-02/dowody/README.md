# Dowody · zadanie 02 · Gentoo na Raspberry Pi 5

| Plik | Co to jest |
|---|---|
| `verify-rpi5-20261202-003721.log` | pierwszy przebieg na RPi5: PASS 14; restart (S02-R16) i notatka (S02-R17) jeszcze do zrobienia |
| `verify-rpi5-20261202-004528.log` | **główny dowód:** przebieg RPi5, PASS 15 / FAIL 0, w tym S02-R17 (notatka: binhost) |
| `verify-rpi5-19700101-000034.log` | przebieg tuż po twardym restarcie (odcięcie zasilania): PASS 15, w tym S02-R16; data 1970, bo zegar przed synchronizacją NTP |
| `restart-ssh.log` | nowy `boot_id` po odcięciu zasilania (S02-R16); uruchomione przez `sudo`, linia „SSH OK” to stały napis skryptu |
| `zasilanie.log` | brak komunikatów o undervoltage w `dmesg` i odczyt `hwmon` (do WARN S02-R11) |
| `dlaczego-binhost.txt` | krótkie uzasadnienie binhosta zapisane podczas weryfikacji (ucięte; pełne w notatce 02) |
| `CRITERIA-rpi5.md` | kryteria C1–C3 → kontrole → pliki, wygenerowane z przebiegu `004528` (S02-R16 był w nim jeszcze MANUAL) |

S02-R11 (zasilanie) jest WARN we wszystkich przebiegach. Ta wersja skryptu oceniała zasilanie przez `vcgencmd`, a `zasilanie.log` pokazuje brak undervoltage.

Portal: [Dowody · etap 02](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-02/)
