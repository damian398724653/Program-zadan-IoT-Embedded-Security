# Zadanie 01 · Gentoo na VM, własny kernel

**Status:** `SUCCESS` · **poziom testów:** VM (KVM, gość Gentoo)

Portal: [etap](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/tasks/01-gentoo-vm/) · [weryfikacja](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/verification/stage-01/) · [dowody](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-01/) · [notatka](notatka.md)

Ten folder to punkt wejścia dla weryfikującego. Wszystko poniżej da się sprawdzić na GitHubie: fragmenty logów są skopiowane dosłownie z plików w [`dowody/`](dowody/), a każdy link prowadzi do pliku źródłowego.

| Folder / plik | Zawartość |
|---|---|
| [`artefakty/`](artefakty/) | `gentoo-vm.sh` (host), `gentoo-install.sh` (w VM) |
| [`weryfikacja/`](weryfikacja/) | `verify.sh` i skrypty pomocnicze (wspólna biblioteka: [`github-pages/verification/`](../github-pages/verification/)) |
| [`dowody/`](dowody/) | logi przebiegów, `CRITERIA-<poziom>.md`, dowody kroków ręcznych |
| [`notatka.md`](notatka.md) | notatka projektowa (ta sama treść co na portalu) |

## Kryteria programu → dowody

| # | Kryterium | Dowód | Gdzie w logu |
|---|---|---|---|
| C1 | System bootuje się z własnoręcznie skompilowanego kernela | [`verify-vm-20261201-211734.log`](dowody/verify-vm-20261201-211734.log) | S01-V3 … V7 PASS: sufiks `-gentoo-lab`, UEFI, `BOOTX64.EFI == /boot/vmlinuz-$(uname -r)`, opcje kernela |
| C2 | Świadomy wybór profilu i USE flags (umie uzasadnić) | ten sam log + [`snapshot-vm.log`](dowody/snapshot-vm.log) | S01-V2, V8 … V11 PASS: profil `default/linux/amd64/23.0`, USE z komentarzem, brak `X`, `@world` spójny |
| C3 | Notatka: source-based vs binarne i co z tego dla embedded | [notatka 01](notatka.md#source-based-vs-binarne) | sekcja „Source-based vs binarne” |

## Fragmenty logów (dosłownie)

**Wynik kontroli na VM** · [`verify-vm-20261201-211734.log`](dowody/verify-vm-20261201-211734.log)

```text
PASS   S01-V1   /etc/gentoo-release istnieje
PASS   S01-V2   profil dokładnie default/linux/amd64/23.0
PASS   S01-V3   kernel z sufiksem -gentoo-lab (własna konfiguracja LOCALVERSION)
PASS   S01-V4   start przez UEFI (/sys/firmware/efi)
PASS   S01-V5   firmware uruchamia NASZ kernel: BOOTX64.EFI == /boot/vmlinuz-$(uname -r)
PASS   S01-V6   źródła i moduły zbudowane lokalnie (/usr/src/linux/.config, /lib/modules/$(uname -r))
PASS   S01-V7   opcje kernela =y: EFI_STUB, VIRTIO_PCI/BLK/NET, EXT4_FS, DEVTMPFS, IKCONFIG_PROC
PASS   S01-V8   USE zadeklarowane w make.conf (do uzasadnienia na demo)
PASS   S01-V9   USE ma komentarz uzasadniający (≥3 linie # przy USE)
PASS   S01-V10  USE efektywne: bez stosu graficznego (flaga X nieaktywna)
PASS   S01-V11  @world spójny z USE/profilem (brak zaległych przebudów -N)
PASS   S01-V12  root = ext4, ESP = vfat
PASS   S01-V13  OpenRC: sshd i dhcpcd uruchomione
PASS   S01-V14  sieć: ping 1.1.1.1
MANUAL S01-V15  zrzut konsoli po starcie + wynik uname -a/eselect profile show; odpowiedz na pytania 'dlaczego' z docs
PASS=14  FAIL=0  WARN=0  MANUAL=1  SKIP=0
```

**Snapshot systemu** · [`snapshot-vm.log`](dowody/snapshot-vm.log)

```text
Linux gentoo-vm 6.18.63-gentoo-gentoo-lab #1 SMP PREEMPT_DYNAMIC Fri Nov 13 20:08:22 CET 2026 x86_64 11th Gen Intel(R) Core(TM) i5-11400F @ 2.60GHz GenuineIntel GNU/Linux
Gentoo Base System release 2.18
Current /etc/portage/make.profile symlink:
  default/linux/amd64/23.0
COMMON_FLAGS="-O2 -pipe -march=native"
MAKEOPTS="-j4"
USE="-X -wayland -gtk -gtk3 -qt5 -qt6 -kde -gnome -cups -bluetooth -pulseaudio -pipewire -alsa -sound -dvd -cdr"
UEFI=tak
```

## Pliki

| Plik | Rola |
|---|---|
| [`weryfikacja/verify.sh`](weryfikacja/verify.sh) | procedura weryfikacji (poziomy `host`, `vm`) |
| [`artefakty/gentoo-vm.sh`](artefakty/gentoo-vm.sh) | tworzenie VM (KVM/libvirt) |
| [`artefakty/gentoo-install.sh`](artefakty/gentoo-install.sh) | instalacja Gentoo i własnego kernela (weryfikuje podpis GPG Stage 3) |
| [`dowody/`](dowody/) | dowody |
| [`github-pages/docs/verification/stage-01.md`](../github-pages/docs/verification/stage-01.md) | opis każdej kontroli i oczekiwanego wyniku |

## Jak sprawdzić samodzielnie

Na GitHubie: otwórz log z tabeli i porównaj linie `PASS` z opisem kontroli w [`docs/verification/stage-01.md`](../github-pages/docs/verification/stage-01.md). Kod każdej kontroli jest w [`weryfikacja/verify.sh`](weryfikacja/verify.sh) (szukaj ID, np. `S01-V5`).

Na żywo (wewnątrz gościa Gentoo, w katalogu repo):

```bash
bash zadanie-01/weryfikacja/verify.sh vm
```

## Ograniczenia dowodów

- Ścieżki w treści logów (`evidence/stage-NN/…`, `verification/stage-NN/…`) to układ repo sprzed przeniesienia plików do `zadanie-NN/`.
- Na początku logu jest ostrzeżenie `sed: can't read /home/lab/scripts/gentoo-vm.sh` (skrypt uruchomiony w gościu poza katalogiem repo), a na końcu nieudana próba zgrania dowodów przez `scp` (`Permission denied`). Nie wpływa to na wynik kontroli.
- Poziom HOST (S01-H1 … H9) nie był uruchomiony, więc `CRITERIA-vm.md` pokazuje C3 jako „nie dotyczy tego poziomu”.
- S01-V15 jest `MANUAL`: uzasadnienie „dlaczego” (profil, USE, kernel) jest w notatce i omawiane ustnie na demo.
