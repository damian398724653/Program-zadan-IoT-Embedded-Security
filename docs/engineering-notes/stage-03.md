# Notatka · etap 03 · Peryferia

**W skrócie:** na płytce działa 10 peryferiów (Ethernet, WiFi w obu pasmach, USB, PCIe, GPIO, I2C, SPI, dźwięk i obraz HDMI). Dodatkowo wyłączyłem I2C samą zmianą konfiguracji i włączyłem je z powrotem.

## Pojęcia

- **Sterownik**: kod w kernelu, który obsługuje dane urządzenie (np. `macb` obsługuje kartę sieciową).
- **Device Tree (DT)**: opis sprzętu płytki (jakie urządzenia są, pod jakim adresem, na jakich pinach). Kernel czyta go przy starcie i na tej podstawie dobiera sterowniki.
- **RP1**: osobny układ na RPi5, w którym siedzi większość peryferiów (Ethernet, USB, GPIO, I2C, SPI). Jest podłączony do procesora przez PCIe.

## Sterownik i Device Tree (dwa przykłady)

| Peryferium | Sterownik | Węzeł w DT |
|---|---|---|
| Ethernet | `macb` | `/axi/pcie@1000120000/rp1/ethernet@100000` |
| WiFi | `brcmfmac` | `/axi/mmc@1100000/wifi@1` |

Węzeł ma pole `compatible`. Kernel szuka sterownika, który obsługuje ten napis, i go uruchamia.

## Decyzje

- **Jeden skrypt testowy** dla wszystkich peryferiów, żeby test był za każdym razem taki sam.
- **Wyłączanie przez `config.txt`** (`dtparam=i2c_arm=off`), bo to zmiana konfiguracji DT przed startem kernela, a nie narzędzie typu `raspi-config`.
- **Do testu wybrane I2C**, bo jego wyłączenie nie odcina sieci ani TPM (TPM jest na SPI).

## Alternatywy

- **`rmmod` (wyładowanie sterownika)**: szybkie, ale urządzenie dalej jest opisane w DT i wraca. To nie jest prawdziwe wyłączenie.
- **Własny plik DTS**: pełna kontrola, ale niepotrzebna, skoro wystarczają gotowe przełączniki `dtparam`.

## Mini threat model (3 zdania)

Każdy włączony, a nieużywany interfejs (WiFi, Bluetooth, USB, piny) to dodatkowe wejście do systemu. Atakujący w zasięgu radia albo z dostępem do złączy może z niego skorzystać. Wyłączenie interfejsu w DT usuwa go z systemu, ale każdy, kto ma dostęp do `/boot`, może go włączyć z powrotem.

## Pytania „dlaczego tak”

**Czym różni się wyłączenie w DT od `rmmod`?** Zmiana w DT działa, zanim kernel wystartuje, więc urządzenia w ogóle nie ma. W diffie DT widać `status = "okay"` → `"disabled"`. Dlatego trzeba restartu.

**Dlaczego test sprawdza `/dev/i2c-1`, a nie każde `/dev/i2c-*`?** RPi5 ma też wewnętrzne magistrale I2C do monitora (`i2c-13`, `i2c-14`), które są zawsze. Ta na pinach to `i2c-1`.

**Związek z etapem 05:** zmiana `config.txt` zmienia pomiar w TPM (PCR1), więc po takiej zmianie trzeba na nowo zapieczętować klucz dysku.
