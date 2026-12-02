# Notatka · etap 03 · Peryferia

## Decyzje

- **Jeden skrypt testowy** (`peripherals-test.sh`) sprawdza wszystkie peryferia tak samo za każdym razem. Testy funkcjonalne (pendrive, `i2cdetect`, `aplay -l`, stan HDMI) potwierdzają, że coś naprawdę działa, a nie tylko jest widoczne.
- **Przełączanie przez `config.txt`** (`periph-toggle.sh`, `dtparam=i2c_arm=off/on`): zmiana jest jawna, odwracalna (kopia `config.txt.bak.*`) i działa przed startem kernela. `raspi-config` nie jest dowodem.
- **Do testu wybrane I2C**: nie odcina sieci ani TPM (TPM siedzi na SPI0).

## Sterownik i Device Tree

| Peryferium | Sterownik | Węzeł DT |
|---|---|---|
| Ethernet | `macb` (Cadence GEM w RP1) | `/axi/pcie@1000120000/rp1/ethernet@100000` |
| WiFi | `brcmfmac` (CYW43455 po SDIO) | `/axi/mmc@1100000/wifi@1` |

Większość peryferiów RPi5 (Ethernet, USB, GPIO, I2C, SPI) siedzi w układzie **RP1**, podłączonym do SoC przez PCIe. Dlatego ich węzły DT są pod `pcie@…/rp1`.

Na RPi5 `/dev/i2c-13` i `/dev/i2c-14` to magistrale DDC HDMI i istnieją zawsze. Magistrala na złączu GPIO to `/dev/i2c-1`, i to ją wyłączałem.

## Alternatywy

- `rmmod`/`modprobe`: szybkie, ale sprzęt dalej jest opisany w DT i może się ponownie związać. Odrzucone jako dowód wyłączenia.
- Własny skompilowany DTS: pełna kontrola, ale zbędna, skoro wystarczają gotowe `dtparam`/overlaye.

## Mini threat model (3 zdania)

Nieużywane interfejsy (WiFi, Bluetooth, SPI/I2C, USB) powiększają powierzchnię ataku. Atakujący w zasięgu radiowym albo z dostępem do złączy może je wykorzystać. Wyłączenie ich w DT przed startem kernela usuwa je z systemu, ale każdy z dostępem do `/boot` może je włączyć z powrotem.

## Pytania „dlaczego tak"

**Skąd kernel wie, jakiego sterownika użyć?** Węzeł DT ma `compatible`, sterownik ma listę obsługiwanych napisów (`of_match_table`). Gdy się zgadzają, kernel wywołuje `probe()`.

**Czym `dtparam` w `config.txt` różni się od `rmmod`?** Firmware nakłada zmianę na DT, zanim kernel wystartuje, więc urządzenie w ogóle się nie pojawia (w diffie DT: `status = "okay"` → `"disabled"`). Dlatego potrzebny jest restart.

**Związek z etapem 05:** zmiana `config.txt` zmienia pomiar PCR1, więc po legalnej zmianie trzeba zrobić re-seal klucza LUKS.
