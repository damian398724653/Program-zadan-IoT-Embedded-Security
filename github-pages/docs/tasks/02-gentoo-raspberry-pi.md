---
stage: 2
level: FOUNDATION
group: Fundament
state: success
---
# 02 · Gentoo Linux na Raspberry Pi 5

!!! success "SUCCESS · RPi5: PASS 15 / FAIL 0 · 332 z 341 pakietów z binhosta · [dowody](../evidence/stage-02.md)"

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 02</span><span class="lab-source-panel__state">SOURCE MAP</span></div>

  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">zadanie-02/artefakty/gentoo-rpi5-flash.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-02/artefakty/gentoo-rpi5-flash.sh" target="_blank" rel="noopener">Flashowanie Gentoo ARM64 na RPi5 ↗</a></li>
    </ul>
  </div>
</div>

## Jak to działa

`gentoo-rpi5-flash.sh` uruchamiasz na PC jako root. Skrypt przygotowuje kartę microSD: Stage 3 ARM64, chroot przez qemu-user, pakiety z binhosta, konto nie-root, SSH tylko kluczem i sieć (dhcpcd, opcjonalnie WiFi). Wgrywa też narzędzia do etapu 03.

```bash
# NA PC (karta microSD w czytniku, katalog repo)
lsblk -o NAME,SIZE,MODEL,TRAN                    # ustal, które urządzenie to karta
sudo ./zadanie-02/artefakty/gentoo-rpi5-flash.sh /dev/sdX     # kasuje całe urządzenie
```

Uwagi wdrożeniowe:

- Domyślny użytkownik to `gentoo`, a nazwa hosta `rpi5-gentoo`. SSH wpuszcza tylko to konto.
- Płytka na kablu prosto do PC: na Ubuntu włącz udostępnianie połączenia (`nmcli connection modify "<połączenie>" ipv4.method shared`). Płytka dostanie adres `10.42.0.x`.
- Jeśli DNS nie działa, usuń `/etc/resolv.conf` (skopiowany z hosta) i zrestartuj `dhcpcd`.
- `net.ifnames=0` w `cmdline.txt` przywraca nazwę `eth0` zamiast `end0`.

## Kryteria ukończenia

Procedura: [Weryfikacja etapu 02](../verification/stage-02.md).

- [x] Gentoo bootuje na fizycznym Raspberry Pi 5 (aarch64, kernel `6.18.50-v8-16k+`); twardy restart z odcięciem zasilania: [restart-ssh.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-02/dowody/restart-ssh.log).
- [x] Binhost zamiast kompilacji na płytce: `getbinpkg`, 332 z 341 pakietów z binhosta, brak katalogów kompilacji (S02-R12 … R15). Uzasadnienie w [notatce 02](../engineering-notes/stage-02.md#dlaczego-binhost-a-nie-kompilacja-na-rpi).
- [x] SSH tylko kluczem, `PermitRootLogin no`, `PasswordAuthentication no`, root zablokowany, konto nie-root w `wheel` (S02-R5 … R8, sprawdzone na płytce; logowanie z hosta pokazywane na demo).
- [x] Porządek w systemie: brak usług w stanie crashed, chronyd, brak undervoltage ([zasilanie.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-02/dowody/zasilanie.log)).

<!-- stage-evidence -->

[Notatka projektowa](../engineering-notes/stage-02.md)
