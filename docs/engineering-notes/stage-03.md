# Notatka · etap 03 · Peryferia

**Podsumowanie:** potwierdzono działanie 10 peryferiów (Ethernet, WiFi 2.4 i 5 GHz, USB, PCIe, GPIO, I2C, SPI, dźwięk i obraz HDMI). Interfejs I2C został wyłączony i ponownie włączony wyłącznie zmianą konfiguracji Device Tree.

## Pojęcia

- **Sterownik**: moduł jądra obsługujący konkretne urządzenie, np. `macb` dla kontrolera Ethernet.
- **Device Tree (DT)**: opis sprzętu płytki (urządzenia, adresy, przerwania, piny), na podstawie którego jądro dobiera sterowniki podczas startu.
- **RP1**: układ wejścia/wyjścia RPi 5, w którym znajduje się większość peryferiów (Ethernet, USB, GPIO, I2C, SPI). Jest połączony z procesorem przez PCIe.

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
