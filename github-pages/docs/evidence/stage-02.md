# Dowody · etap 02 · Gentoo na Raspberry Pi 5

<span class="lab-badge lab-badge--success">SUCCESS</span> · **RPi5** · PASS 15 / FAIL 0

!!! success "Co udowodniono"
    - Gentoo bootuje na Raspberry Pi 5: model z DT, `aarch64`, kernel `6.18.50-v8-16k+`. Po odcięciu zasilania płytka wraca sama z nowym `boot_id`.
    - Binhost zamiast kompilacji: `getbinpkg`, **332 z 341** pakietów z binarek, pusty `/var/tmp/portage`.
    - Konfiguracja SSH tylko kluczem (`sshd -T`: `PasswordAuthentication no`, `PermitRootLogin no`), root zablokowany, konto nie-root w `wheel`, brak usług w stanie crashed, chronyd działa, brak undervoltage.

!!! warning "Ograniczenia dowodów"
    - `restart-ssh.log` wykonano z uprawnieniami **root** (`id -un` = `root`, przez `sudo`). Log potwierdza nowy `boot_id` po odcięciu zasilania. Linia „SSH po restarcie: OK (ta sesja)” to stały napis skryptu, a nie sprawdzenie połączenia. Logowanie po SSH z hosta pokazuje się na demo.
    - Poziom HOST (S02-H5 … H8: SSH z hosta, odmowa roota i hasła) nie był uruchomiony. Polityka SSH jest potwierdzona z płytki (`sshd -T`, S02-R8).
    - Kroki S02-R16 i S02-R17 zamknięto w **dwóch różnych przebiegach**, więc `CRITERIA-rpi5.md` (z przebiegu `004528`) pokazuje S02-R16 jako `MANUAL`.
    - Logi powstały na wcześniejszej wersji skryptu: S02-R11 miał opis z `vcgencmd`, a S02-R17 był krokiem z wpisywaniem tekstu. Obecny skrypt sprawdza zasilanie przez `dmesg` + `hwmon`, a S02-R17 przez notatkę.
    - `dlaczego-binhost.txt` jest ucięty w połowie zdania. Pełne uzasadnienie jest w [notatce 02](../engineering-notes/stage-02.md#dlaczego-binhost-a-nie-kompilacja-na-rpi).

| ID | Krok | Dowód |
|---|---|---|
| S02-R16 | Twardy restart (nowy `boot_id`) | PASS w `verify-rpi5-19700101-000034.log`, [`restart-ssh.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-02/dowody/restart-ssh.log) |
| S02-R17 | Uzasadnienie binhosta | PASS w `verify-rpi5-20261202-004528.log`, [notatka 02](../engineering-notes/stage-02.md#dlaczego-binhost-a-nie-kompilacja-na-rpi) |
| S02-R11 (WARN) | Zasilanie bez `vcgencmd` | [`zasilanie.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-02/dowody/zasilanie.log): brak undervoltage, alarm hwmon = 0 |

Data `1970-01-01` w jednym logu pochodzi z pierwszych sekund po zimnym starcie, zanim chronyd zsynchronizował zegar (RPi5 nie ma RTC z baterią). Adres MAC jest zamaskowany.

## Logi

??? success "verify-rpi5-20261202-004528.log: przebieg z S02-R17 PASS"
    ```text
    --8<-- "zadanie-02/dowody/verify-rpi5-20261202-004528.log"
    ```

??? success "verify-rpi5-19700101-000034.log: przebieg po twardym restarcie (S02-R16 PASS)"
    ```text
    --8<-- "zadanie-02/dowody/verify-rpi5-19700101-000034.log"
    ```

??? note "restart-ssh.log · zasilanie.log"
    ```text
    --8<-- "zadanie-02/dowody/restart-ssh.log"
    ```
    ```text
    --8<-- "zadanie-02/dowody/zasilanie.log"
    ```
