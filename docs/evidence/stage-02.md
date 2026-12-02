# Dowody · etap 02 · Gentoo na Raspberry Pi 5

<span class="lab-badge lab-badge--success">SUCCESS</span> · **RPi5** · PASS 15 / FAIL 0

!!! success "Co udowodniono"
    - Gentoo bootuje na Raspberry Pi 5: model z DT, `aarch64`, kernel `6.18.50-v8-16k+`. Po odcięciu zasilania płytka wraca sama z nowym `boot_id`, a SSH działa.
    - Binhost zamiast kompilacji: `getbinpkg`, **332 z 341** pakietów z binarek, pusty `/var/tmp/portage`.
    - SSH tylko kluczem (`PasswordAuthentication no`, `PermitRootLogin no`), root zablokowany, konto nie-root w `wheel`, brak usług w stanie crashed, chronyd działa, brak undervoltage.

| ID | Krok | Dowód |
|---|---|---|
| S02-R16 | Twardy restart | PASS w `verify-rpi5-19700101-000034.log`, [`restart-ssh.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-02/restart-ssh.log) |
| S02-R17 | Uzasadnienie binhosta | PASS w `verify-rpi5-20261202-004528.log`, [notatka 02](../engineering-notes/stage-02.md#pytania-dlaczego-tak) |
| S02-R11 (WARN) | Zasilanie bez `vcgencmd` | [`zasilanie.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-02/zasilanie.log): brak undervoltage, alarm hwmon = 0 |

Data `1970-01-01` w jednym logu pochodzi z pierwszych sekund po zimnym starcie, zanim chronyd zsynchronizował zegar (RPi5 nie ma RTC z baterią). Adres MAC jest zamaskowany.

## Logi

??? success "verify-rpi5-20261202-004528.log: przebieg z S02-R17 PASS"
    ```text
    --8<-- "evidence/stage-02/verify-rpi5-20261202-004528.log"
    ```

??? success "verify-rpi5-19700101-000034.log: przebieg po twardym restarcie (S02-R16 PASS)"
    ```text
    --8<-- "evidence/stage-02/verify-rpi5-19700101-000034.log"
    ```

??? note "restart-ssh.log · zasilanie.log"
    ```text
    --8<-- "evidence/stage-02/restart-ssh.log"
    ```
    ```text
    --8<-- "evidence/stage-02/zasilanie.log"
    ```
