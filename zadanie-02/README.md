# Zadanie 02 · Gentoo na Raspberry Pi 5

**Status:** `SUCCESS` · **poziom testów:** RPi5

Portal: [etap](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/tasks/02-gentoo-raspberry-pi/) · [weryfikacja](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/verification/stage-02/) · [dowody](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-02/) · [notatka](../docs/engineering-notes/stage-02.md)

Ten folder to punkt wejścia dla weryfikującego. Wszystko poniżej da się sprawdzić na GitHubie: fragmenty logów są skopiowane dosłownie z plików w [`evidence/stage-02/`](../evidence/stage-02/), a każdy link prowadzi do pliku źródłowego.

## Kryteria programu → dowody

| # | Kryterium | Dowód | Gdzie w logu |
|---|---|---|---|
| C1 | System bootuje na płytce | [`verify-rpi5-20261202-004528.log`](../evidence/stage-02/verify-rpi5-20261202-004528.log), [`restart-ssh.log`](../evidence/stage-02/restart-ssh.log) | S02-R1 … R4 PASS; S02-R16 PASS w [`verify-rpi5-19700101-000034.log`](../evidence/stage-02/verify-rpi5-19700101-000034.log) |
| C2 | Cross-kompilacja (crossdev lub binhost) zamiast kompilowania wszystkiego na RPi — umie wyjaśnić dlaczego | ten sam log, [notatka 02](../docs/engineering-notes/stage-02.md#pytania-dlaczego-tak) | S02-R12 … R15 PASS: binhost, `getbinpkg`, „z binhosta: 332 z 341”; S02-R17 PASS |
| C3 | Dostęp po SSH, konto nie-root, porządek w systemie | ten sam log | S02-R5 … R10 PASS (konto nie-root w `wheel`, root zablokowany, `sshd -T`); S02-R11 WARN, patrz [`zasilanie.log`](../evidence/stage-02/zasilanie.log) |

## Fragmenty logów (dosłownie)

**Wynik kontroli na RPi5 (przebieg z S02-R17 PASS)** · [`verify-rpi5-20261202-004528.log`](../evidence/stage-02/verify-rpi5-20261202-004528.log)

```text
PASS   S02-R1   model z Device Tree: Raspberry Pi 5
PASS   S02-R2   userland ARM64 (uname -m = aarch64)
PASS   S02-R3   Gentoo (/etc/gentoo-release)
PASS   S02-R4   kernel RPi i cmdline (log do evidence)
PASS   S02-R5   istnieje konto nie-root (UID>=1000) w grupie wheel
PASS   S02-R6   konto root zablokowane (passwd -S = L)
PASS   S02-R7   sshd działa (OpenRC)
PASS   S02-R8   polityka sshd (PermitRootLogin no; hasło wg decyzji)
           | PermitRootLogin no
           | PubkeyAuthentication yes
           | PasswordAuthentication no
PASS   S02-R9   usługi w stanie crashed: brak
PASS   S02-R10  czas zsynchronizowany (chronyd uruchomiony)
WARN   S02-R11  zasilanie: vcgencmd get_throttled = 0x0 (brak undervoltage)
PASS   S02-R12  skonfigurowany binhost Gentoo (binrepos.conf)
PASS   S02-R13  FEATURES zawiera getbinpkg
PASS   S02-R14  dowód: pakiety zainstalowane z binarek (BINPKGMD5 w /var/db/pkg) vs wszystkie
           | z binhosta: 332 z 341
PASS   S02-R15  brak świeżych katalogów kompilacji w /var/tmp/portage (nic nie kompilowano na płytce)
PASS=15  FAIL=0  WARN=1  MANUAL=1  SKIP=0
```

**Twardy restart (przebieg po odcięciu zasilania)** · [`verify-rpi5-19700101-000034.log`](../evidence/stage-02/verify-rpi5-19700101-000034.log)

```text
GUIDED S02-R16  twardy restart (odetnij zasilanie) -> płytka wraca i SSH z hosta działa bez interakcji
PASS   S02-R16  (tryb prowadzony) twardy restart (odetnij zasilanie) -> płytka wraca i SSH z hosta działa bez interakcji
```

**Dowód restartu** · [`restart-ssh.log`](../evidence/stage-02/restart-ssh.log)

```text
znacznik: 2026-12-02T00:39:34Z 33e6d469-2c6f-4fb0-8f9a-c20da0a60ff5
nowy boot_id: 9e0ad979-1ae9-40a7-9a94-fc8bd53698e2
up 0 minute
         start systemu 1970-01-01 01:00
root
SSH po restarcie: OK (ta sesja)
```

## Pliki

| Plik | Rola |
|---|---|
| [`verification/stage-02/verify.sh`](../verification/stage-02/verify.sh) | procedura weryfikacji (poziomy `host`, `rpi5`) |
| [`scripts/gentoo-rpi5-flash.sh`](../scripts/gentoo-rpi5-flash.sh) | przygotowanie karty: Stage 3 ARM64, binhost, konto nie-root, SSH kluczem |
| [`evidence/stage-02/`](../evidence/stage-02/) | dowody |
| [`docs/verification/stage-02.md`](../docs/verification/stage-02.md) | opis każdej kontroli i oczekiwanego wyniku |

## Jak sprawdzić samodzielnie

Na GitHubie: porównaj linie `PASS` z logu z opisem w [`docs/verification/stage-02.md`](../docs/verification/stage-02.md), a kod kontroli znajdziesz po ID w [`verification/stage-02/verify.sh`](../verification/stage-02/verify.sh).

Na żywo:

```bash
# NA RPI5 (katalog repo)
sudo bash verification/stage-02/verify.sh rpi5
```

```bash
# NA PC: SSH z hosta, odmowa roota i hasła (S02-H5 … H8)
PI_SSH=gentoo@<adres-rpi5> bash verification/stage-02/verify.sh host
```

## Ograniczenia dowodów

- `restart-ssh.log` wykonano jako **root** (`id -un` = `root`, przez `sudo`). Log potwierdza nowy `boot_id` po odcięciu zasilania. Linia „SSH po restarcie: OK (ta sesja)” to stały napis skryptu, a nie sprawdzenie połączenia.
- Poziom HOST (S02-H5 … H8: SSH z hosta, odmowa roota i hasła) nie był uruchomiony. Polityka SSH jest potwierdzona z płytki (`sshd -T`, S02-R8).
- S02-R16 i S02-R17 zamknięto w dwóch różnych przebiegach. `CRITERIA-rpi5.md` pochodzi z przebiegu `004528`, w którym S02-R16 był jeszcze `MANUAL`.
- Logi powstały na wcześniejszej wersji skryptu: S02-R11 miał opis z `vcgencmd`, a S02-R17 był krokiem z wpisywaniem tekstu. Obecna wersja sprawdza zasilanie przez `dmesg` + `hwmon`, a S02-R17 przez notatkę.
- S02-R17 w obecnym skrypcie daje PASS także wtedy, gdy pliku notatki nie ma (`[[ ! -r NOTE ]] || grep …`).
- Data `1970-01-01`: pierwsze sekundy po zimnym starcie, przed synchronizacją zegara (RPi5 nie ma RTC z baterią).
- `dlaczego-binhost.txt` jest ucięty w połowie zdania. Pełne uzasadnienie jest w notatce 02.
