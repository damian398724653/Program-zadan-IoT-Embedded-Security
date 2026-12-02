---
stage: 2
level: FOUNDATION
group: Fundament
state: in-progress
---
# 02 · Gentoo Linux na Raspberry Pi 5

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

- [ ] Skrypt instalacyjny ARM64, binhost, konto non-root i SSH są przygotowane.
- [ ] Umiem wyjaśnić, **dlaczego** binhost/crossdev zamiast kompilowania wszystkiego na RPi (czas, RAM 2 GB, wear karty, powtarzalność) — zapisane w notatce etapu.
- [ ] Gentoo faktycznie bootuje na fizycznym Raspberry Pi 5.
- [ ] Zdalne SSH potwierdzone logiem; konto nie-root użyte do administracji przez sudo.
- [ ] Logi z modelu płytki, wersji firmware/kernel i architektury zapisane w `evidence/stage-02/`.

## Ograniczenia

Nie ma w archiwum dowodu uruchomienia na fizycznym RPi5. Kompatybilność firmware, kernel, Wi-Fi i bootloadera należy zweryfikować na konkretnym modelu i nośniku.

<!-- stage-evidence -->

## Notatka projektowa

[Notatka projektowa — etap 02](../engineering-notes/stage-02.md) — wymagana do odbioru etapu.
