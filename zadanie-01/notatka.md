# Notatka · etap 01 · Gentoo na VM

**Podsumowanie:** Gentoo zostało zainstalowane na maszynie wirtualnej KVM i uruchamia się z samodzielnie skonfigurowanego i skompilowanego kernela. Celem etapu było świadome określenie zawartości systemu: profilu, flag USE i konfiguracji jądra.

## Pojęcia

- **KVM (Kernel-based Virtual Machine)**: moduł jądra Linux, który zamienia system w hiperwizor i korzysta ze sprzętowego wsparcia wirtualizacji (Intel VT-x, AMD-V). **libvirt** to warstwa zarządzania maszynami wirtualnymi (`virsh`, `virt-install`).
- **VirtIO**: urządzenia parawirtualne (dysk, sieć) zaprojektowane dla maszyn wirtualnych. Gość wie, że działa w VM, więc nie trzeba emulować prawdziwego sprzętu, co daje wyższą wydajność.
- **UEFI (Unified Extensible Firmware Interface)**: współczesny firmware płyty głównej, następca BIOS-u. Uruchamia pliki `.efi` z partycji systemowej ESP (EFI System Partition).
- **EFI stub**: jądro Linux zbudowane tak, że UEFI może je uruchomić bezpośrednio jako plik `.efi`, bez bootloadera (np. GRUB). Parametry startowe (cmdline) są wkompilowane w jądro.
- **initramfs (initial RAM filesystem)**: mały system plików ładowany do pamięci przed głównym systemem, zwykle po to, żeby doładować sterowniki dysku. Tu nie jest używany.
- **Portage**: menedżer pakietów Gentoo. Pobiera źródła, kompiluje je zgodnie z konfiguracją i instaluje (`emerge`).
- **Profil Gentoo**: bazowy zestaw ustawień systemu (architektura, system init, domyślne flagi). Zastosowano `default/linux/amd64/23.0`.
- **Flagi USE**: przełączniki opcjonalnych funkcji pakietów w czasie kompilacji, np. `-X` wyłącza obsługę X11 (systemu okien).
- **Stage 3**: archiwum z minimalnym, skompilowanym systemem Gentoo, od którego zaczyna się instalacja.
- **OpenRC**: system inicjalizacji (init), który uruchamia usługi przy starcie. Alternatywa dla systemd.
- **GPG (GNU Privacy Guard)**: narzędzie do podpisów kryptograficznych, użyte do sprawdzenia, że ISO i Stage 3 pochodzą od Gentoo.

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
