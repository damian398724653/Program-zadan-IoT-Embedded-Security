---
stage: 3
level: HARDWARE
group: Fundament
state: success
---
# 03 · Zarządzanie peryferiami

!!! success "SUCCESS · RPi5: 10 peryferiów PASS · I2C wyłączone i włączone przez DT · [dowody](../evidence/stage-03.md)"

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 03</span><span class="lab-source-panel__state">SOURCE MAP</span></div>

  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">zadanie-03/artefakty/gentoo-rpi5-flash.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-03/artefakty/gentoo-rpi5-flash.sh" target="_blank" rel="noopener">Instalator i narzędzia peryferiów ↗</a></li>
    </ul>
  </div>
</div>

## Jak to działa

Instalator z etapu 02 wgrywa na płytkę dwa narzędzia:

- `peripherals-test.sh`: raport wszystkich peryferiów z nazwą sterownika i węzłem DT (`/var/log/peripherals-report.txt`),
- `periph-toggle.sh <audio|i2c|spi|bt|wifi|pcie> <on|off>`: włącza/wyłącza peryferium przez `config.txt` (`dtparam`/`dtoverlay`) i robi kopię pliku.

Test wyłączenia i włączenia z powrotem (dwa restarty):

```bash
# NA RPI5 (przez SSH, katalog ~/Program-zadan-IoT-Embedded-Security)
sudo bash zadanie-03/weryfikacja/toggle-test.sh start i2c     # wyłącza, potem reboot
sudo bash zadanie-03/weryfikacja/toggle-test.sh continue      # sprawdza, że zniknęło, włącza, reboot
sudo bash zadanie-03/weryfikacja/toggle-test.sh continue      # sprawdza, że wróciło
```

Nie przełączaj `spi` (siedzi na nim TPM) ani `wifi`, jeśli łączysz się po WiFi.

## Kryteria ukończenia

Procedura: [Weryfikacja etapu 03](../verification/stage-03.md).

- [x] Lista peryferiów z dowodem wykrycia i działania (zakres dowodu dla każdego: [Dowody 03](../evidence/stage-03.md)): Ethernet 1 Gb/s, WiFi 2.4 i 5 GHz, USB 3.0 (pendrive), PCIe (RP1), GPIO, I2C, SPI, audio HDMI, HDMI (S03-R1 … R10, [functional-proof.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-03/dowody/functional-proof.log), [wifi-scan-bands.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-03/dowody/wifi-scan-bands.log)).
- [x] Sterownik i węzeł DT dla ≥ 2 peryferiów: Ethernet `macb` → `/axi/pcie@1000120000/rp1/ethernet@100000`, WiFi `brcmfmac` → `/axi/mmc@1100000/wifi@1` (S03-R11, R12).
- [x] I2C wyłączone i włączone z powrotem przez `dtparam=i2c_arm` w `config.txt`, z diffem DT przed/po ([toggle-i2c](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/zadanie-03/dowody/toggle-i2c-20261202-005342)).

<!-- stage-evidence -->

[Notatka projektowa](../engineering-notes/stage-03.md)
