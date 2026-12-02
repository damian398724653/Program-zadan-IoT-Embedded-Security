# Notatka · etap 01 · Gentoo na VM

**Podsumowanie:** Gentoo zostało zainstalowane na maszynie wirtualnej KVM i uruchamia się z samodzielnie skonfigurowanego i skompilowanego kernela. Celem etapu było świadome określenie zawartości systemu: profilu, flag USE i konfiguracji jądra.

## Pojęcia

- **Profil Gentoo**: bazowy zestaw ustawień systemu (architektura, system init, domyślne flagi). Zastosowano `default/linux/amd64/23.0`.
- **Flagi USE**: włączają lub wyłączają opcjonalne funkcje pakietów w czasie kompilacji, np. `-X` wyłącza obsługę X11.
- **EFI stub**: jądro uruchamiane bezpośrednio przez firmware UEFI, bez osobnego bootloadera.

## Decyzje

- **KVM/libvirt z urządzeniami VirtIO**: najniższy narzut wirtualizacji i brak emulacji przestarzałego sprzętu.
- **OpenRC zamiast systemd**: mniejsza liczba zależności i prostsza inicjalizacja, wystarczająca dla systemu bez środowiska graficznego.
- **Ograniczone flagi USE** (bez grafiki, dźwięku, drukowania i Bluetooth): krótszy czas kompilacji i mniejsza powierzchnia ataku.
- **Jądro jako EFI stub**: skrócony łańcuch rozruchu (UEFI → jądro). Sterowniki dysku i systemu plików są wkompilowane na stałe (`=y`), ponieważ system nie korzysta z initramfs.

## Source-based vs binarne

Gentoo buduje pakiety ze źródeł zgodnie z wybranymi flagami USE, dzięki czemu system zawiera wyłącznie świadomie włączone funkcje. Kosztem jest czas kompilacji i utrzymania. Dystrybucje binarne dostarczają gotowe pakiety z konfiguracją wybraną przez opiekunów, co przyspiesza instalację i aktualizacje, ale ogranicza kontrolę.

**Wniosek dla systemów embedded:** pełna kontrola nad zawartością obrazu jest pożądana (to samo zapewnia Yocto), natomiast kompilacja powinna odbywać się na wydajnym hoście, a nie na urządzeniu docelowym.

## Rozważone alternatywy

- **GRUB + initramfs**: większa elastyczność rozruchu kosztem dodatkowych komponentów, które należałoby mierzyć i podpisywać.
- **Dystrybucja binarna w VM**: szybsza instalacja, ale bez demonstracji pracy z Portage i flagami USE.

## Mini threat model (3 zdania)

Osoba z dostępem do hosta i libvirt może zmodyfikować dysk lub jądro maszyny wirtualnej. Podrobiony obraz instalacyjny wprowadziłby nieautoryzowany kod, dlatego ISO i Stage 3 są weryfikowane podpisem GPG. Hasła i klucze SSH nie mogą trafiać do logów ani do repozytorium.

## Pytania „dlaczego tak”

**Jak potwierdzić, że system startuje z własnego jądra?** `uname -r` zawiera sufiks `-gentoo-lab`, a plik uruchamiany przez UEFI (`BOOTX64.EFI`) jest identyczny z `/boot/vmlinuz-$(uname -r)` (kontrola S01-V5).

**Jak zweryfikować działanie flagi USE?** `emerge -pv <pakiet>` pokazuje flagi i zależności użyte przy budowie, a `ldd` na pliku wykonywalnym potwierdza brak powiązania np. z bibliotekami X11.
