# Notatka · etap 03 · Peryferia

**Podsumowanie:** potwierdzono działanie 10 peryferiów (Ethernet, WiFi 2.4 i 5 GHz, USB, PCIe, GPIO, I2C, SPI, dźwięk i obraz HDMI). Interfejs I2C został wyłączony i ponownie włączony wyłącznie zmianą konfiguracji Device Tree.

## Pojęcia

- **Sterownik (driver)**: moduł jądra obsługujący konkretne urządzenie, np. `macb` dla kontrolera Ethernet.
- **Device Tree (DT)**: plik opisujący sprzęt płytki (urządzenia, adresy rejestrów, przerwania, piny). Na platformach ARM sprzęt nie jest wykrywany automatycznie jak na PC, dlatego jądro odczytuje ten opis przy starcie. Wersja źródłowa to **DTS** (Device Tree Source), skompilowana to **DTB** (Device Tree Blob).
- **Overlay i `dtparam`**: poprawki nakładane na DT przez firmware RPi na podstawie `config.txt`, przed startem jądra. `dtparam=i2c_arm=on` włącza magistralę I2C na złączu GPIO.
- **`compatible`**: właściwość węzła DT z identyfikatorem urządzenia (np. `cdns,macb`), na podstawie której jądro dobiera sterownik.
- **RP1**: kontroler wejścia/wyjścia (southbridge) w RPi 5, w którym znajduje się większość peryferiów. Jest połączony z procesorem przez PCIe.
- **PCIe (PCI Express)**: szybka magistrala do podłączania urządzeń. W RPi 5 łączy procesor z RP1 i udostępnia złącze dla np. dysku NVMe.
- **GPIO (General-Purpose Input/Output)**: piny ogólnego przeznaczenia, sterowane programowo jako wejścia lub wyjścia.
- **I2C (Inter-Integrated Circuit)**: prosta, dwuprzewodowa magistrala (SDA, SCL) do czujników i małych układów. Na RPi 5 magistrala na pinach GPIO2/3 to `/dev/i2c-1`.
- **SPI (Serial Peripheral Interface)**: szybsza magistrala szeregowa, czteroprzewodowa. Na SPI0 jest podłączony moduł TPM.
- **DDC (Display Data Channel)**: wewnętrzna magistrala I2C w HDMI, przez którą system odczytuje parametry monitora (`/dev/i2c-13`, `/dev/i2c-14`).

## Sterownik i Device Tree (dwa przykłady)

| Peryferium | Sterownik | Węzeł DT |
|---|---|---|
| Ethernet | `macb` | `/axi/pcie@1000120000/rp1/ethernet@100000` |
| WiFi | `brcmfmac` | `/axi/mmc@1100000/wifi@1` |

Właściwość `compatible` węzła DT jest porównywana z listą obsługiwanych urządzeń sterownika. Po dopasowaniu jądro wywołuje funkcję `probe()` sterownika.

## Decyzje

- **Jeden skrypt testowy dla wszystkich peryferiów**: zapewnia powtarzalność wyników.
- **Wyłączanie przez `config.txt`** (`dtparam=i2c_arm=off`): zmiana Device Tree wprowadzana przez firmware przed startem jądra, bez użycia `raspi-config`.
- **I2C jako interfejs testowy**: jego wyłączenie nie wpływa na łączność sieciową ani na moduł TPM (podłączony przez SPI).

## Rozważone alternatywy

- **`rmmod`**: usuwa jedynie moduł z działającego jądra, a urządzenie pozostaje opisane w DT i może zostać ponownie powiązane. Nie stanowi więc dowodu wyłączenia.
- **Własny plik DTS**: pełna kontrola, lecz zbędna, gdy wystarczają standardowe parametry `dtparam`.

## Mini threat model (3 zdania)

Każdy aktywny, lecz nieużywany interfejs (WiFi, Bluetooth, USB, piny GPIO) zwiększa powierzchnię ataku. Atakujący w zasięgu radiowym lub z fizycznym dostępem do złączy może wykorzystać go jako punkt wejścia. Wyłączenie interfejsu w Device Tree usuwa go z systemu, jednak osoba z dostępem do `/boot` może go ponownie włączyć.

## Pytania „dlaczego tak”

**Czym różni się wyłączenie w Device Tree od `rmmod`?** Zmiana DT jest stosowana przed startem jądra, więc urządzenie w ogóle nie zostaje utworzone. Diff DT pokazuje zmianę `status = "okay"` → `"disabled"`. Dlatego zmiana wymaga restartu.

**Dlaczego test sprawdza `/dev/i2c-1`, a nie wszystkie `/dev/i2c-*`?** RPi 5 udostępnia również wewnętrzne magistrale I2C dla HDMI (`i2c-13`, `i2c-14`), aktywne niezależnie od konfiguracji. Magistrala wyprowadzona na złącze GPIO to `i2c-1`.

**Związek z etapem 05:** zmiana `config.txt` modyfikuje pomiar PCR1, dlatego po zamierzonej zmianie konfiguracji wymagane jest ponowne zapieczętowanie klucza LUKS.
