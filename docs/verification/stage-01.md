# Weryfikacja 01 · Gentoo na VM

!!! success "Wynik: SUCCESS · VM PASS 14 / FAIL 0 (2026-12-01)"
    Krok S01-V15 zamknięty snapshotem stanu systemu. Logi i mapowanie kryteriów: [Dowody · etap 01](../evidence/stage-01.md).

## Plan testów

Gentoo to maszyna wirtualna — tu zdajesz na VM. Host sprawdza tylko KVM.

| Poziom | Po co | Polecenie |
|---|---|---|
| HOST | preflight: KVM, obraz | `bash verification/stage-01/verify.sh host` |
| VM | **tu zdajesz**: kernel, profil, USE | `bash verification/stage-01/verify.sh vm`  *(wewnątrz Gentoo)* |
| RPi5 | nie dotyczy — fizyczny ARM64 to etap 02 | — |

## Kryteria i dowody

| # | Kryterium | Dowody |
|---|---|---|
| C1 | System bootuje się z **własnoręcznie skompilowanego kernela** | S01-V3 … V7, S01-H7 |
| C2 | **Świadomy wybór profilu i USE flags** (umie uzasadnić) | S01-V2, V8 … V11 + pytania „dlaczego" |
| C3 | Notatka: source-based vs binarne i co z tego dla embedded | S01-H8 |

??? abstract "Poziom 1 — HOST (Ubuntu 24.04)"
    Cel: upewnić się, że środowisko jest poprawne i że VM da się obserwować z zewnątrz.

    | ID | Co dowodzi | Jak | Oczekiwany wynik |
    |---|---|---|---|
    | S01-H1 | Akceleracja KVM | automat: `/dev/kvm` r/w | PASS. FAIL = włącz VT-x/AMD-V, dodaj użytkownika do grupy `kvm` |
    | S01-H2 | Skrypty się parsują | `bash -n` | PASS |
    | S01-H3 | Brak typowych błędów | `shellcheck -S warning` | PASS (SKIP bez shellcheck) |
    | S01-H4 | Stage 3 weryfikowany GPG | statycznie: `gpg --verify` w instalatorze | PASS |
    | S01-H5 | VM istnieje i działa | `virsh domstate <vm>` = `running` + `dominfo` | `running`, CPU/RAM zgodne z konfiguracją |
    | S01-H6 | Dysk qcow2 | `qemu-img info` | `file format: qcow2` |
    | S01-H7 | Dowód **z zewnątrz**: gość działa z własnego kernela | `VM_SSH=… verify.sh host` (lub ręcznie `ssh lab@IP uname -srm`) | w wyniku `-gentoo-lab` |
    | S01-H8 | Notatka kompletna | automat szuka sekcji: decyzje, alternatywy, threat model, source-based, USE | PASS |
    | S01-H9 | Demo | [Notatka → Demo](../engineering-notes/stage-01.md#demo-30-min) | zrzut/nagranie |

??? abstract "Poziom 2 — VM (wewnątrz Gentoo)"
    | ID | Co dowodzi | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S01-V1 | To jest Gentoo | `cat /etc/gentoo-release` | „Gentoo Base System…" |
    | S01-V2 | Profil dokładnie `23.0` | `eselect profile show` | `default/linux/amd64/23.0` |
    | S01-V3 | **Własny kernel** | `uname -a` | wersja z sufiksem `-gentoo-lab` |
    | S01-V4 | Start przez UEFI | `ls /sys/firmware/efi` | katalog istnieje |
    | S01-V5 | Firmware ładuje **ten** kernel | `cmp /efi/EFI/BOOT/BOOTX64.EFI /boot/vmlinuz-$(uname -r)` | brak różnic — mocny dowód, że to nie kernel z ISO |
    | S01-V6 | Kernel zbudowany lokalnie | `/usr/src/linux/.config`, `/lib/modules/$(uname -r)` | oba istnieją |
    | S01-V7 | Wymagane opcje wbudowane | `zcat /proc/config.gz` | `=y`: EFI_STUB, VIRTIO_PCI/BLK/NET, EXT4_FS, DEVTMPFS, IKCONFIG_PROC |
    | S01-V8 | USE do uzasadnienia | `grep -E '^(USE\|COMMON_FLAGS\|MAKEOPTS)=' /etc/portage/make.conf` | zapisz do evidence |
    | S01-V9 | USE ma uzasadnienie w pliku | automat: ≥3 linie `#` nad `USE=` | PASS |
    | S01-V10 | USE faktycznie działa | `emerge --info \| grep '^USE='` | flaga `X` nieobecna |
    | S01-V11 | `@world` spójny | `emerge -pvuDN @world` | brak zaległych przebudów (WARN, jeśli są nowe wersje) |
    | S01-V12 | Układ dysku | `findmnt / /efi` | root ext4, ESP vfat |
    | S01-V13 | OpenRC | `rc-status` | `sshd`, `dhcpcd` = started |
    | S01-V14 | Sieć | `ping 1.1.1.1` | odpowiedź (WARN, gdy brak) |
    | S01-V15 | Dowód do repo | zrzut konsoli po starcie + log | `evidence/stage-01/` |

??? abstract "Testy negatywne (opcjonalne, wzmacniają dowód)"
    - Usuń kopię stubu z ESP (na kopii VM / snapshocie): maszyna ma **nie wystartować** z „tego samego" kernela — dowodzi, że boot idzie z ESP, nie z ISO.
    - Zmień `CONFIG_LOCALVERSION`, przebuduj: `uname -r` zmienia się po restarcie — dowodzi, że to Twój build.
