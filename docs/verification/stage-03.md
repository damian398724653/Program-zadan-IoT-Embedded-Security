# Weryfikacja 03 · Obsługa wszystkich peryferiów

!!! success "Wynik: SUCCESS · RPi5 PASS 14 / FAIL 0 · I2C przełączone przez DT"
    [Dowody · etap 03](../evidence/stage-03.md)

## Plan testów

Peryferia istnieją tylko na płytce — od razu RPi5, host tylko analizuje raport.

| Poziom | Po co | Polecenie |
|---|---|---|
| VM | pominięte — brak WiFi/PCIe/GPIO/I2C/SPI | — |
| RPi5 | **tu zdajesz**: 10 peryferiów + przełączanie DT | `sudo bash verification/stage-03/verify.sh rpi5` |
| HOST | opcjonalnie: analiza pobranego raportu | `bash verification/stage-03/verify.sh host` |

## Kryteria i dowody

| # | Kryterium | Dowody |
|---|---|---|
| C1 | **Lista peryferiów z dowodem działania każdego** (log/test) | S03-R1 … R10, R15 |
| C2 | Dla min. **dwóch** rozumie sterownik i wpis w Device Tree | S03-R11, R12 |
| C3 | Jedno peryferium **celowo wyłączone i włączone z powrotem** przez zmianę DT/konfiguracji kernela (nie `raspi-config`) | S03-R14 |

??? abstract "Poziom RPi5 — lista peryferiów"
    Automat (`peripherals-test.sh`) potwierdza **obecność i podstawową sprawność**. Dla zaliczenia „dowodu działania" dodaj test funkcjonalny z prawej kolumny, zwłaszcza tam, gdzie nic nie jest podłączone.

    | ID | Peryferium | Test automatyczny | Wzmocnienie funkcjonalne (zrób i zapisz) |
    |---|---|---|---|
    | S03-R1 | Ethernet 1 Gb/s | link + ping | `ethtool eth0 \| grep Speed` → `1000Mb/s`; `iperf3 -c <host>` |
    | S03-R2 | WiFi 2.4 GHz | skan widzi sieci | połącz z AP 2.4 GHz; `iw dev wlan0 link` → `freq: 24xx` |
    | S03-R3 | WiFi 5 GHz | skan widzi sieci | połącz z AP 5 GHz; `iw dev wlan0 link` → `freq: 5xxx` |
    | S03-R4 | USB (4×) | kontrolery/huby | pendrive: `lsblk`, `dd if=/dev/sdX of=/dev/null bs=1M count=200` |
    | S03-R5 | PCIe | RP1 widoczny | urządzenie na PCIe (np. NVMe): `lspci -nn`, `lspci -vv \| grep LnkSta` |
    | S03-R6 | GPIO | `gpiochip` | pętla pinów (zworka) + `gpioset`/`gpioget` (libgpiod) → odczyt = zapis |
    | S03-R7 | I2C | magistrala | `i2cdetect -y 1` z podłączonym urządzeniem pokazuje adres |
    | S03-R8 | SPI | `spidev` | zworka MOSI↔MISO i test loopback (`spidev_test`) |
    | S03-R9 | Audio | karta dźwiękowa | `speaker-test -t sine -c 2 -l 1` na HDMI lub `aplay -l` |
    | S03-R10 | HDMI | wyjścia DRM | `cat /sys/class/drm/*/status` → `connected` z monitorem |
    | S03-R0 | Narzędzie testowe z instalatora | `/usr/local/sbin/peripherals-test.sh` | istnieje |
    | S03-R13 | `dmesg` bez błędów | `dmesg \| grep -Ei "under.?voltage\|timeout\|fail"` | pusto (WARN) |
    | S03-R15 | Dowód funkcjonalny wzmocniony | NVMe, pętla GPIO, SPI, USB, audio/HDMI | krok ręczny + logi w `evidence/stage-03/` |

    !!! warning "SPI a TPM"
        Jeśli TPM siedzi na SPI0 (overlay `tpm-slb9670`), nie włączaj `dtparam=spi` ani nie rób loopbacku na tych samych liniach — kolidują z TPM. Test SPI rób na wolnym kanale lub przed montażem TPM.

??? abstract "Sterownik i Device Tree (C2)"
    Raport zawiera mapowanie dla wielu peryferiów (S03-R11/R12). Na demo umiej to odtworzyć ręcznie dla co najmniej dwóch:

    ```bash
    # sterownik interfejsu sieciowego
    basename "$(readlink -f /sys/class/net/eth0/device/driver)"
    # węzeł Device Tree urządzenia i jego 'compatible'
    readlink -f /sys/class/net/eth0/device/of_node
    tr '\0' '\n' < /sys/class/net/eth0/device/of_node/compatible
    # który sterownik związał się z urządzeniem i dlaczego (compatible → driver)
    dmesg | grep -i <nazwa_sterownika>
    # całe drzewo do pliku (porównania przed/po)
    dtc -I fs -O dts -o /tmp/dt.dts /proc/device-tree
    ```

    Umiej odpowiedzieć: *`compatible` z DT → sterownik z `of_match_table` → `probe()` → węzeł urządzenia w `/sys`*.

??? abstract "Wyłącz / włącz przez DT (C3)"
    Narzędzie `toggle-test.sh` prowadzi przez trzy fazy i zapisuje dowód (stan przed/po, diff `config.txt` i drzewa DT, jeśli jest `dtc`):

    ```bash
    sudo bash verification/stage-03/toggle-test.sh start i2c     # faza 0: zapis stanu + periph-toggle i2c off
    sudo reboot
    sudo bash verification/stage-03/toggle-test.sh continue      # faza 1: i2c ZNIKNĘŁO? → periph-toggle i2c on
    sudo reboot
    sudo bash verification/stage-03/toggle-test.sh continue      # faza 2: i2c WRÓCIŁO? + raport końcowy
    ```

    | Cel | Czy nadaje się? | Dlaczego |
    |---|---|---|
    | `i2c` | **tak — domyślny wybór** | wyraźny skutek (`/dev/i2c-*`), nie rusza sieci ani TPM |
    | `bt` | tak | skutek: `/sys/class/bluetooth/hci*` |
    | `wifi` | ostrożnie | nie rób przez SSH po WiFi — odetniesz sobie dostęp |
    | `spi` | uwaga | kolizja z TPM na SPI0 |
    | `audio` | niewskazane | RPi 5 nie ma analogowego audio; `dtparam=audio` może nie zmienić niczego widocznego |

    Dowód: `evidence/stage-03/toggle-<peryferium>-<czas>/` (log, `dt-before-vs-off.diff`, `dt-off-vs-on.diff`, raport po zmianie).

??? abstract "Poziom HOST"
    | ID | Co dowodzi | Jak |
    |---|---|---|
    | S03-H0 (pobranie raportu), S03-H\* | to samo co R1 … R12, ale analizowane z raportu pobranego po `scp` | `PI_SSH=user@rpi5 verify.sh host` lub `REPORT=plik` |
    | S03-H13 | Notatka ma sekcję o DT/sterownikach i threat model | automat |
    | S03-H14 | Demo | [Notatka → Demo](../engineering-notes/stage-03.md#demo-30-min) |

    Host zapisuje kopię raportu w `evidence/stage-03/`. To wygodny sposób na zebranie dowodów, gdy płytka stoi na biurku z podłączonym sprzętem.
