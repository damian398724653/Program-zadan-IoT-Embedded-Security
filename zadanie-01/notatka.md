# Notatka · etap 01 · Gentoo na VM

Postawiłem Gentoo na VM (KVM/libvirt, UEFI) i uruchamiam je z własnego kernela. Kernel ma sufiks `-gentoo-lab` w `uname -r`, a UEFI startuje `BOOTX64.EFI` identyczny z `/boot/vmlinuz-$(uname -r)` (S01-V5).

## Decyzje

- **Profil `default/linux/amd64/23.0` z OpenRC**: system bez desktopu, a OpenRC ma mniej zależności niż systemd i w zupełności wystarcza.
- **USE**: wyłączyłem `X`, dźwięk, drukowanie i Bluetooth, a każda flaga w `make.conf` ma komentarz, po co jest. Mniej kodu oznacza krótszą kompilację i mniejszą powierzchnię ataku. Działanie flagi sprawdzam przez `emerge -pv <pakiet>` i `ldd` (np. brak bibliotek X11).
- **Kernel jako EFI stub, bez initramfs**: krótszy łańcuch rozruchu (UEFI → kernel). Sterowniki dysku (VirtIO) i systemu plików są wkompilowane na stałe (`=y`).

## Source-based vs binarne

Gentoo buduje pakiety ze źródeł z moimi flagami USE, więc w systemie jest tylko to, co świadomie włączyłem. Ceną jest czas kompilacji. Dystrybucja binarna instaluje się szybko, ale konfigurację pakietów wybrali za mnie opiekunowie.

**Dla embedded:** chcę pełnej kontroli nad zawartością obrazu (to samo daje Yocto), ale kompilować na mocnym hoście, a nie na urządzeniu.

## Rozważone alternatywy

- **systemd**: program dopuszcza oba, ale dla małego systemu bez desktopu OpenRC jest prostszy.
- **GRUB + initramfs**: większa elastyczność, ale więcej elementów, które w kolejnych etapach trzeba mierzyć.
- **Dystrybucja binarna w VM**: szybsza instalacja, ale nie pokazuje pracy z Portage i USE.

## Mini threat model (3 zdania)

Podrobiony obraz instalacyjny wprowadziłby do systemu obcy kod. Dlatego przed instalacją sprawdzam podpis GPG ISO i Stage 3. Kto ma dostęp do hosta i libvirt, ten może zmienić dysk albo kernel VM, więc host traktuję jako zaufany.
