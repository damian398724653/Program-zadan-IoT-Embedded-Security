# Notatka · etap 01 · Gentoo na VM

**W skrócie:** postawiłem Gentoo na maszynie wirtualnej i uruchamiam je z kernela, który sam skonfigurowałem i skompilowałem. Chodziło o to, żeby zrozumieć, z czego składa się system i jak go odchudzić.

## Pojęcia

- **Profil Gentoo**: gotowy zestaw ustawień bazowych (architektura, init, domyślne flagi). Wybrałem `default/linux/amd64/23.0`.
- **Flagi USE**: przełączniki „ta funkcja tak / nie” dla pakietów. `-X` oznacza na przykład: buduj bez obsługi grafiki X11.
- **EFI stub**: kernel, który UEFI potrafi uruchomić bezpośrednio, bez bootloadera typu GRUB.

## Decyzje

- **KVM/libvirt i VirtIO**, bo to najszybsza wirtualizacja na Linuksie, a VirtIO nie emuluje starego sprzętu.
- **OpenRC zamiast systemd**, bo jest prostszy i ma mniej zależności. Na serwerze bez desktopu wystarcza.
- **USE bez grafiki, dźwięku, drukowania i Bluetooth**, bo VM tego nie używa. Mniej funkcji to krótsza kompilacja i mniej kodu, w którym może być luka.
- **Kernel jako EFI stub**, bo łańcuch rozruchu jest wtedy krótki: UEFI → mój kernel. Sterowniki dysku i systemu plików muszą być wkompilowane na stałe (`=y`), bo nie ma initramfs.

## Source-based vs binarne

Gentoo kompiluje wszystko ze źródeł, pod moje flagi USE. W systemie jest więc tylko to, co włączyłem, ale kompilacja trwa długo. Ubuntu czy Debian dają gotowe paczki: instalacja jest szybka, ale funkcje wybrał za mnie opiekun dystrybucji.

**Co z tego dla embedded:** kontrola nad zawartością obrazu jest bardzo cenna (Yocto robi to samo), ale kompilować trzeba na mocnym komputerze, nie na małym urządzeniu.

## Alternatywy

- **GRUB + initramfs**: bardziej elastyczny start, ale więcej elementów, które trzeba by mierzyć i podpisywać.
- **Gotowa dystrybucja w VM**: szybciej, ale nie pokazuje pracy z Portage i USE.

## Mini threat model (3 zdania)

Ktoś z dostępem do hosta może podmienić dysk albo kernel maszyny wirtualnej. Podrobiony obraz instalacyjny wprowadziłby obcy kod, dlatego ISO i Stage 3 są sprawdzane podpisem GPG. Hasła i klucze SSH nie mogą trafiać do logów ani do repozytorium.

## Pytania „dlaczego tak”

**Skąd wiesz, że system startuje z Twojego kernela?** `uname -r` pokazuje mój sufiks `-gentoo-lab`, a plik, który uruchamia UEFI (`BOOTX64.EFI`), jest identyczny z moim `/boot/vmlinuz` (kontrola S01-V5).

**Jak sprawdzisz, że flaga USE coś zmieniła?** `emerge -pv <pakiet>` pokazuje, z jakimi flagami pakiet się zbuduje, a `ldd` na gotowym programie pokazuje, że nie korzysta na przykład z bibliotek X11.
