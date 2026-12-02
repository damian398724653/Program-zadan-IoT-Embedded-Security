---
stage: 2
level: FOUNDATION
group: Fundament
state: success
---
# 02 · Gentoo Linux na Raspberry Pi 5

!!! success "SUCCESS · RPi5: PASS 15 / FAIL 0 · 332 z 341 pakietów z binhosta · [dowody](../evidence/stage-02.md)"

!!! danger "Destrukcyjny instalator"
    `gentoo-rpi5-flash.sh` kasuje wskazane urządzenie blokowe i tworzy na nim partycje. Przed uruchomieniem sprawdź `lsblk -o NAME,SIZE,MODEL,TRAN`; pomyłka może skasować dysk hosta.

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 02</span><span class="lab-source-panel__state">SOURCE MAP</span></div>

  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">scripts/gentoo-rpi5-flash.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/gentoo-rpi5-flash.sh" target="_blank" rel="noopener">Flashowanie Gentoo ARM64 na RPi5 ↗</a></li>
    </ul>
  </div>
</div>

## Implementation

## Artefakt

`scripts/gentoo-rpi5-flash.sh` — instalator Gentoo ARM64 dla Raspberry Pi 5, uruchamiany na PC Linux jako root.

## Założenia i działanie

Skrypt przygotowuje kartę microSD, instaluje system ARM64 w chroot na hoście i wykorzystuje Gentoo BINHOST, aby uniknąć kompilacji całego systemu na Raspberry Pi. Konfiguruje konto nie-root, SSH oraz podstawową konfigurację sieci. Opcjonalne zmienne obejmują hostname, nazwę użytkownika, hasło, klucz SSH, SSID/PSK Wi-Fi, kraj i strefę czasową.

Binhost dostarcza gotowe pakiety dla zgodnej architektury/ABI, co skraca czas instalacji na urządzeniu. `crossdev` daje większą kontrolę nad toolchainem i własnymi pakietami, ale wymaga utrzymania cross-toolchainu oraz konfiguracji hosta. W tym repozytorium domyślną ścieżką jest binhost; nie deklarujemy ukończonego cross-compilation.

## Użycie

```bash
lsblk -o NAME,SIZE,MODEL,TRAN
sudo ./scripts/gentoo-rpi5-flash.sh /dev/sdX
```

Zalecane jest uwierzytelnianie SSH kluczem publicznym. Nie podawaj hasła jako zmiennej w historii powłoki. Po instalacji uruchom Raspberry Pi z karty i sprawdź:

```bash
uname -m
uname -a
id
getent passwd gentoo
rc-service sshd status
ip -br link
```

## Kryteria ukończenia

Procedura i dowody: [Weryfikacja etapu 02](../verification/stage-02.md).

- [x] Gentoo bootuje na fizycznym Raspberry Pi 5 (aarch64, kernel `6.18.50-v8-16k+`); twardy restart z odcięciem zasilania: [restart-ssh.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-02/restart-ssh.log).
- [x] Binhost zamiast kompilacji na płytce: `getbinpkg`, 332 z 341 pakietów z binhosta, brak katalogów kompilacji (S02-R12 … R15). Uzasadnienie w [notatce 02](../engineering-notes/stage-02.md#pytania-dlaczego-tak).
- [x] SSH tylko kluczem, `PermitRootLogin no`, `PasswordAuthentication no`, root zablokowany, konto nie-root w `wheel` (S02-R5 … R8).
- [x] Porządek w systemie: brak usług w stanie crashed, chronyd, brak undervoltage ([zasilanie.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-02/zasilanie.log)).

<!-- stage-evidence -->

## Notatka projektowa

[Notatka projektowa — etap 02](../engineering-notes/stage-02.md) — wymagana do odbioru etapu.
