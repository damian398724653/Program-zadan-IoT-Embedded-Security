# Notatka · etap 03 · Peryferia

Sprawdziłem 10 peryferiów jednym skryptem (Ethernet, WiFi 2.4 i 5 GHz, USB, PCIe, GPIO, I2C, SPI, audio i HDMI). I2C wyłączyłem i włączyłem z powrotem przez Device Tree.

## Sterownik i Device Tree

| Peryferium | Sterownik | Węzeł DT |
|---|---|---|
| Ethernet | `macb` | `/axi/pcie@1000120000/rp1/ethernet@100000` |
| WiFi | `brcmfmac` | `/axi/mmc@1100000/wifi@1` |

Na ARM sprzęt nie wykrywa się sam jak na PC: kernel czyta jego opis z Device Tree (DTB). Każdy węzeł ma `compatible` (np. `cdns,macb`). Kernel porównuje go z listą urządzeń obsługiwanych przez sterownik i po dopasowaniu wywołuje `probe()`. Ethernet siedzi w RP1, kontrolerze I/O podłączonym do SoC przez PCIe; stąd `pcie@…/rp1` w ścieżce. WiFi jest na SDIO (`mmc@…`).

## Decyzje

- **Wyłączenie przez `config.txt`**: `dtparam=i2c_arm=off` firmware nakłada na DT przed startem kernela. Węzeł dostaje `status = "disabled"` i `/dev/i2c-1` w ogóle nie powstaje, co widać w diffie DT przed i po. Potem `on`, restart i magistrala wraca.
- **I2C jako peryferium do testu**: jego wyłączenie nie rusza sieci ani TPM (TPM jest na SPI).
- **Test patrzy na `/dev/i2c-1`**, a nie na wszystkie `/dev/i2c-*`: `i2c-13` i `i2c-14` to magistrale DDC od HDMI, aktywne zawsze.
- **Jeden skrypt dla wszystkich peryferiów**, żeby wynik był powtarzalny.

Zmiana `config.txt` zmienia PCR1, więc w etapie 05 po takiej zmianie trzeba ponownie zapieczętować klucz LUKS.

## Rozważone alternatywy

- **`rmmod`**: usuwa tylko moduł z działającego kernela, a urządzenie dalej jest opisane w DT, więc to nie jest wyłączenie.
- **Własny plik DTS lub overlay**: pełna kontrola, ale zbędna, skoro wystarcza `dtparam`.

## Mini threat model (3 zdania)

Każdy włączony, a nieużywany interfejs (WiFi, Bluetooth, USB, GPIO) to dodatkowe wejście do systemu. Może z niego skorzystać ktoś w zasięgu radia albo z dostępem do złączy. Wyłączenie w Device Tree usuwa interfejs z systemu, ale kto ma dostęp do `/boot`, może go włączyć z powrotem.
