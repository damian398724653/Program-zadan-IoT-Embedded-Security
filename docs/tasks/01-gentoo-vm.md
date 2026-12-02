---
stage: 1
level: FOUNDATION
group: Fundament
state: success
---
# 01 · Gentoo Linux na maszynie wirtualnej

!!! success "Etap zaliczony · SUCCESS"
    Gentoo działa w VM z **własnoręcznie skompilowanego kernela** `6.18.63-gentoo-gentoo-lab`, uruchamianego przez UEFI jako EFI stub. Profil to `default/linux/amd64/23.0`, USE flags są ograniczone i uzasadnione. Weryfikacja na poziomie VM: **PASS 14 / FAIL 0**. Snapshot stanu systemu jest zapisany jako dowód.
    Logi: [Dowody · etap 01](../evidence/stage-01.md).

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 01</span><span class="lab-source-panel__state">SOURCE MAP</span></div>

  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">scripts/gentoo-vm.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/gentoo-vm.sh" target="_blank" rel="noopener">Skrypty VM i instalator Gentoo ↗</a></li>
      <li><span class="lab-source-panel__path">scripts/gentoo-install.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/gentoo-install.sh" target="_blank" rel="noopener">Instalator systemu ↗</a></li>
    </ul>
  </div>
</div>

## Implementation

Host: Ubuntu 24.04, KVM/libvirt. Gość: Gentoo amd64, profil `default/linux/amd64/23.0`, OpenRC, GPT/UEFI, własny kernel `gentoo-sources` uruchamiany jako EFI stub.

## Artefakty

- `scripts/gentoo-vm.sh` — host: zależności, ISO, VM, serwer HTTP, konsola i uruchomienie z dysku.
- `scripts/gentoo-install.sh` — gość: partycjonowanie, Stage 3, Portage, kernel i konfiguracja systemu.

## Wymagania

- Host Linux Ubuntu 24.04 z włączoną wirtualizacją VT-x/AMD-V i `/dev/kvm`.
- Uprawnienia sudo; połączenie z Internetem.
- Domyślnie 6 GiB RAM, 4 vCPU, dysk qcow2 40 GiB.
- Gentoo minimal amd64 ISO; podpis ISO i Stage 3 są weryfikowane GPG.

## Architektura

`Ubuntu host → KVM/libvirt → Gentoo minimal ISO → Stage 3/OpenRC → Portage → gentoo-sources → EFI stub → Gentoo VM`.

VM używa VirtIO dla dysku i sieci oraz UEFI z wyłączonym Secure Boot. Instalator tworzy GPT: ESP 512 MiB i partycję root ext4. Kernel ma sterowniki VirtIO, ext4, EFI stub i wbudowaną linię poleceń z PARTUUID root.

## Procedura

Wykonaj instrukcje z głównego `README.md` repozytorium. W VM przed uruchomieniem instalatora sprawdź `lsblk`; domyślny `DISK=/dev/vda` jest niszczony. Nie uruchamiaj instalatora na hoście.

Przydatne zmienne:
- `DISK=/dev/vda` — dysk docelowy wewnątrz VM.
- `USER_NAME=lab`, `HOSTNAME_NEW=gentoo-vm`.
- `JOBS=$(nproc)`, `MENUCONFIG=1` — ręczna konfiguracja kernela.
- `SKIP_WORLD=1` — pominięcie długiej przebudowy `@world`.

## Portage i kernel

`make.conf` ustawia `-O2 -pipe -march=native`, równoległość kompilacji i profil USE bez stosu desktopowego/audio/drukowania/Bluetooth. `cpuid2cpuflags` zapisuje flagi CPU. Instalator ustawia profil `default/linux/amd64/23.0`, instaluje `gentoo-sources`, uruchamia `make defconfig` i `make kvm_guest.config`, wymusza wymagane opcje, kompiluje kernel i kopiuje EFI stub do `EFI/BOOT/BOOTX64.EFI`.

### Source-based vs binary

Gentoo jest dystrybucją source-based: Portage buduje pakiety ze źródeł, co daje kontrolę nad USE flags, opcjami kompilacji i zależnościami, ale zwiększa czas kompilacji, zużycie RAM/CPU i koszt utrzymania. Dystrybucje binarne dostarczają gotowe pakiety, więc instalacja i aktualizacje są zwykle szybsze i bardziej przewidywalne, kosztem mniejszej kontroli nad wariantami kompilacji. W embedded wybór zależy od zasobów urządzenia, potrzeby powtarzalności, czasu aktualizacji i dostępności infrastruktury cross-compilation/binhost; kompilacja na słabym urządzeniu może być niepraktyczna.

## Kryteria ukończenia

Procedura i dowody: [Weryfikacja etapu 01](../verification/stage-01.md).

- [x] Skrypty przygotowują VM i instalują własny kernel: `gentoo-vm.sh` + `gentoo-install.sh`, instalacja wykonana.
- [x] System uruchamia się z własnego kernela: S01-V3 … V7 PASS, `BOOTX64.EFI == /boot/vmlinuz-$(uname -r)` ([log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-01/verify-vm-20261201-211734.log)).
- [x] Świadomy wybór profilu i USE flags: S01-V2, V8 … V11 PASS, uzasadnienie w [notatce](../engineering-notes/stage-01.md#profil-i-flagi-use-uzasadnienie).
- [x] Notatka etapu: Gentoo (source-based) vs dystrybucje binarne. Zobacz [notatkę 01](../engineering-notes/stage-01.md).

<!-- stage-evidence -->

## Notatka projektowa

[Notatka projektowa — etap 01](../engineering-notes/stage-01.md) — wymagana do odbioru etapu.
