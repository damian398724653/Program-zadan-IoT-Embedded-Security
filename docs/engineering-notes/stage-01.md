# Notatka · etap 01 · Gentoo na VM

## Decyzje

- **KVM/libvirt + VirtIO**: najmniejszy narzut wirtualizacji, dysk i sieć bez emulacji starego sprzętu.
- **Profil `default/linux/amd64/23.0` + OpenRC**: aktualny, wspierany profil bez desktopu. OpenRC jest prosty i ma mało zależności.
- **USE bez stosu graficznego i multimediów** (`-X -wayland -gtk -qt* -cups -bluetooth -pulseaudio …`): VM jest serwerem, więc te funkcje to tylko dłuższa kompilacja i więcej kodu do załatania.
- **Kernel jako EFI stub z wbudowanym cmdline**: UEFI uruchamia kernel bezpośrednio, bez GRUB-a i initramfs. Krótszy łańcuch rozruchu, ale sterowniki dysku i systemu plików muszą być `=y`.

## Source-based vs binarne

Gentoo kompiluje pakiety ze źródeł pod wybrane USE i CFLAGS, więc w systemie jest tylko to, co świadomie włączyłem. Kosztem jest czas kompilacji i utrzymanie. Dystrybucje binarne dają gotowe pakiety i szybkie aktualizacje, ale z flagami wybranymi przez opiekuna.

Wniosek dla embedded: kontrola nad zawartością obrazu jest bardzo cenna (to samo robi Yocto), ale kompilować trzeba na mocnym hoście (crossdev/binhost), a nie na urządzeniu.

## Alternatywy

- GRUB + initramfs: bardziej elastyczny boot, ale więcej elementów do zmierzenia i podpisania.
- Binarna dystrybucja w VM: szybsza instalacja, ale nie pokazuje pracy z Portage i USE.

## Mini threat model (3 zdania)

Ktoś z dostępem do hosta i libvirt może podmienić dysk VM albo kernel gościa. Złośliwy Stage 3 lub ISO wprowadziłby obcy kod, dlatego oba są weryfikowane GPG. Hasła i klucze SSH nie mogą trafiać do logów ani do repo.

## Pytania „dlaczego tak"

**Dlaczego OpenRC, a nie systemd?** Mniej zależności i prostsze skrypty init, czyli mniejszy system i mniejsza powierzchnia ataku. Tracę gotowe funkcje systemd (journald, socket activation, sandboxing jednostek).

**Jak sprawdzisz, że flaga USE coś zmieniła?** `emerge -pv <pakiet>` pokazuje flagi i zależności, a `ldd` na binarce pokazuje, że nie linkuje np. bibliotek X11.

**Dlaczego EFI stub?** Firmware ładuje dokładnie ten plik, który zbudowałem (S01-V5: `BOOTX64.EFI == /boot/vmlinuz-$(uname -r)`). Każda aktualizacja kernela to podmiana pliku na ESP.
