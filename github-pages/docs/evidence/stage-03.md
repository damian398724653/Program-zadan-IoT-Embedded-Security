# Dowody · etap 03 · Peryferia

<span class="lab-badge lab-badge--success">SUCCESS</span> · **RPi5** · PASS 14 / FAIL 0

!!! success "Co udowodniono"
    - 10 peryferiów jest wykrytych i obsłużonych przez sterowniki: Ethernet 1 Gb/s (link + ping), WiFi 2.4 GHz (2437 MHz) i 5 GHz (5180 MHz) w skanie, USB 3.0 (pendrive 5000M), PCIe (RP1), GPIO (`pinctrl-rp1`, 54 linie), I2C (`i2cdetect -y 1`), SPI (`spidev0.0/0.1`), audio HDMI, HDMI (`HDMI-A-2: connected`).
    - Sterownik i węzeł DT: Ethernet `macb` → `/axi/pcie@1000120000/rp1/ethernet@100000`, WiFi `brcmfmac` → `/axi/mmc@1100000/wifi@1`.
    - **I2C wyłączone i włączone z powrotem przez Device Tree** (`dtparam=i2c_arm=off/on` w `config.txt`, bez `raspi-config`). Węzeł I2C w DT zmienia `status = "okay"` → `"disabled"` → `"okay"`, a `/dev/i2c-1` znika i wraca.

| ID | Krok | Dowód |
|---|---|---|
| S03-R14 | Przełączenie I2C przez DT | [`toggle-i2c-20261202-005342/`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/zadanie-03/dowody/toggle-i2c-20261202-005342): `toggle.log`, `config-*.txt`, diffy DT |
| S03-R15 | Dowody funkcjonalne | [`functional-proof.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-03/dowody/functional-proof.log) |
| S03-R13 (WARN) | dmesg | brak firmware specyficznego dla płytki (sterownik ładuje ogólny) i brak initramfs; oba nieszkodliwe. W logu WARN, bo ówczesny filtr w skrypcie (`firmware.*direct`) nie pasował do komunikatu „Direct firmware load”; filtr poprawiono 2026-12-03 (komunikat o initramfs nadal daje WARN) |

!!! warning "Ograniczenia dowodów"
    - `functional-proof.log` to w większości **wyliczenie urządzeń** (`lsusb`, `gpioinfo`, `ls /dev/spidev*`, `aplay -l`, stan HDMI), a nie test działania. Skan I2C nie znalazł żadnego urządzenia, bo nic nie było podłączone do magistrali. Nie było odczytu z NVMe ani pętli GPIO/SPI. Działanie w ścisłym sensie pokazują: Ethernet (link + ping), WiFi (skan obu pasm), USB (pendrive widziany jako dysk), HDMI (`connected`).
    - `CRITERIA-rpi5.md` pokazuje C3 jako `[RĘCZNE]`, bo przełączenie I2C wykonano osobnym skryptem `toggle-test.sh`. Dowód to katalog `toggle-i2c-20261202-005342/`.
    - `report-after.txt` w tym katalogu (raport tuż po ponownym włączeniu I2C) ma FAIL dla WiFi 5 GHz z pojedynczego skanu. Końcowy przebieg `010453` ma PASS, a `wifi-scan-bands.log` pokazuje obie częstotliwości w 3 skanach.

Pierwsze wpisy FAZA 1 w `toggle.log` (FAIL) wynikały z błędu w teście: liczył on każdą magistralę `/dev/i2c-*`, w tym DDC HDMI (`i2c-13`, `i2c-14`). Po poprawce test sprawdza `/dev/i2c-1`. Przebiegi z FAIL S03-R7 (I2C przed włączeniem modułu `i2c-dev`) i S03-R3 (pojedynczy skan bez sieci 5 GHz) są zostawione w `zadanie-03/dowody/`. Końcowy przebieg to `verify-rpi5-20261202-010453.log`.

## Kryteria → kontrole

--8<-- "zadanie-03/dowody/CRITERIA-rpi5.md:5:9"

## Logi

??? success "toggle.log i diff Device Tree"
    ```text
    --8<-- "zadanie-03/dowody/toggle-i2c-20261202-005342/toggle.log"
    ```
    ```diff
    --8<-- "zadanie-03/dowody/toggle-i2c-20261202-005342/dt-before-vs-off.diff"
    ```
    ```diff
    --8<-- "zadanie-03/dowody/toggle-i2c-20261202-005342/dt-off-vs-on.diff"
    ```

??? success "functional-proof.log · wifi-scan-bands.log"
    ```text
    --8<-- "zadanie-03/dowody/functional-proof.log"
    ```
    ```text
    --8<-- "zadanie-03/dowody/wifi-scan-bands.log"
    ```

??? success "verify-rpi5-20261202-010453.log: końcowy przebieg"
    ```text
    --8<-- "zadanie-03/dowody/verify-rpi5-20261202-010453.log"
    ```
