---
stage: 3
level: HARDWARE
group: Fundament
state: in-progress
---
# 03 · Zarządzanie peryferiami

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 03</span><span class="lab-source-panel__state">SOURCE MAP</span></div>

  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">scripts/gentoo-rpi5-flash.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/gentoo-rpi5-flash.sh" target="_blank" rel="noopener">Instalator i narzędzia peryferiów ↗</a></li>
    </ul>
  </div>
</div>

## Implementation

Skrypt `scripts/gentoo-rpi5-flash.sh` instaluje na urządzeniu narzędzia raportujące i przełączające część funkcji przez konfigurację boot/Device Tree. Szczegółowe możliwości wynikają z modelu Raspberry Pi 5 i wersji firmware/kernel.

## Sterowniki i Device Tree

Sterownik jądra obsługuje kontroler/urządzenie i udostępnia interfejs systemowy; Device Tree opisuje sprzęt, adresy, przerwania, zegary, piny i połączenia, aby kernel mógł poprawnie zainicjalizować urządzenie. Dla co najmniej dwóch peryferiów dołącz nazwę sterownika (`lspci -k`, `lsusb -t`, `dmesg`) oraz właściwy węzeł Device Tree (`/proc/device-tree` lub źródło DTS).

## Przełączanie

```bash
/usr/local/sbin/periph-toggle.sh        # bez argumentów wypisuje użycie (skrypt nie ma opcji --help)
sudo /usr/local/sbin/periph-toggle.sh <audio|i2c|spi|bt|wifi|pcie> <on|off>
```

Użyj wyłącznie udokumentowanych opcji skryptu; przed zmianą skrypt robi kopię `config.txt.bak.<timestamp>`. Zmiana konfiguracji boot/DT wymaga restartu. Nie używaj `raspi-config` jako dowodu spełnienia kryterium.

## Kryteria ukończenia

Procedura i dowody: [Weryfikacja etapu 03](../verification/stage-03.md).

- [ ] Narzędzia testowe i przełączające są dostarczane przez instalator RPi.
- [ ] Każde wymagane peryferium ma osobny dowód działania.
- [ ] Dwa sterowniki i dwa wpisy DT są opisane.
- [ ] Co najmniej jedno peryferium zostało wyłączone i ponownie włączone przez Device Tree/kernel config, z logami przed/po.

<!-- stage-evidence -->

## Notatka projektowa

[Notatka projektowa — etap 03](../engineering-notes/stage-03.md) — wymagana do odbioru etapu.
