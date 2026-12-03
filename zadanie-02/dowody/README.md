# Evidence · etap 02 · Gentoo na RPi5: SUCCESS

| Plik | Co dowodzi |
|---|---|
| `verify-rpi5-20261202-004528.log` | przebieg RPi5: PASS 15 / FAIL 0 (S02-R17 PASS) |
| `verify-rpi5-19700101-000034.log` | przebieg po twardym restarcie (S02-R16 PASS; zegar przed synchronizacją) |
| `verify-rpi5-20261202-003721.log` | pierwszy przebieg (przed restartem) |
| `restart-ssh.log` | nowy `boot_id` po odcięciu zasilania (uruchomione jako root przez sudo; linia „SSH OK” to stały napis skryptu) |
| `zasilanie.log` | brak undervoltage (dmesg, hwmon) |
| `dlaczego-binhost.txt` | uzasadnienie binhosta (ucięte; pełne w notatce 02) |
| `CRITERIA-rpi5.md` | kryteria → kontrole → pliki (z przebiegu `004528`, w którym S02-R16 był jeszcze MANUAL) |

Portal: [Dowody · etap 02](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-02/)
