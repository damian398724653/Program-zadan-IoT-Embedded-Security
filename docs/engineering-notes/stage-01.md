# Engineering note · Stage 01

## Decyzje projektowe
- KVM/libvirt i VirtIO ograniczają narzut wirtualizacji.
- OpenRC wybrano jako prosty init; Gentoo profile `default/linux/amd64/23.0`.
- EFI stub upraszcza ścieżkę bootowania, ale kernel nie jest podpisany i Secure Boot jest wyłączony.

## Source-based (Gentoo) vs dystrybucje binarne
Gentoo buduje pakiety ze źródeł pod wybrane flagi USE i CFLAGS, więc obraz zawiera tylko to, co świadomie włączono (mniejsza powierzchnia ataku, kontrola nad zależnościami), kosztem czasu kompilacji i ciężaru utrzymania. Dystrybucje binarne dają gotowe, jednakowe pakiety i szybkie aktualizacje, ale z flagami wybranymi przez opiekuna. Dla embedded oznacza to: Gentoo uczy kontroli nad zawartością systemu (podobnie jak Yocto), a w praktyce kompilację trzeba przenieść na mocniejszy host (crossdev/binhost).

## Profil i flagi USE — uzasadnienie
Profil `default/linux/amd64/23.0` (OpenRC, bez desktopu): stabilny, wspierany, minimalny. Flagi USE ograniczone do potrzeb serwera/VM (bez X, bez multimediów), co zmniejsza liczbę zależności i czas budowy; `-systemd` wynika z wyboru OpenRC.

## Alternatywy
GRUB + initramfs daje bardziej elastyczny proces bootowania; EFI stub jest prostszy dla kontrolowanej VM. Binarny system gościa skróciłby czas instalacji, ale ograniczyłby demonstrację Portage/USE.

## Mini threat model (3 zdania)
Host lub konto z uprawnieniami libvirt może modyfikować dysk VM i kernel gościa. Niezaufany obraz Stage 3 lub ISO może wprowadzić złośliwy kod, dlatego artefakty są weryfikowane podpisem GPG. Hasło instalacyjne i dostęp SSH mogą zostać przejęte, jeśli zostaną zapisane w logach lub użyte poza zaufaną siecią.

## Demo (30 min)

1. Start VM od zimnego, konsola do loginu (2 min).
2. `uname -a`, `eselect profile show`, `cmp` stubu (3 min).
3. `make.conf` i omówienie USE (5 min).
4. Fragment konfiguracji kernela: co jest `=y`, czego nie ma (5 min).
5. Pytania (15 min).

## Pytania „dlaczego tak"

**1. Dlaczego ten profil i OpenRC zamiast systemd?**

Profil `default/linux/amd64/23.0` to bieżący, wspierany profil bazowy, a OpenRC jest lekki: mniej zależności, prosta inicjalizacja, skrypty init czytelne jak zwykły shell. W embedded oznacza to mniejszy obraz i mniejszą powierzchnię ataku, kosztem mniejszej liczby gotowych funkcji (journald, socket activation, sandboxing jednostek), które trzeba wtedy odtworzyć inaczej.

**2. Które flagi USE wyłączyłeś i jak sprawdzisz, że naprawdę zmieniły pakiet?**

Wyłączam flagi, których serwer/VM nie potrzebuje (komponenty graficzne, multimedia, funkcje desktopowe), co zmniejsza liczbę zależności, czas budowy i powierzchnię ataku. Zmianę pokazuję poleceniem `emerge -pv <pakiet>` (zestaw flag i zależności przed/po) oraz `equery uses <pakiet>` i `ldd` na zbudowanym pliku — brak linkowania z odpowiednią biblioteką dowodzi, że flaga zadziałała. Pełna lista flag jest w `make.conf` z etapu.

**3. Dlaczego kernel jako EFI stub z wbudowanym cmdline, bez GRUB i initramfs?**

Mniej ruchomych elementów: firmware UEFI uruchamia kernel bezpośrednio, a cmdline jest częścią obrazu, więc łańcuch rozruchu jest krótszy i łatwiejszy do zmierzenia i podpisania w kolejnych etapach. Konsekwencja: każda aktualizacja kernela to podmiana pliku na ESP (i wpisu w UEFI), a wszystko krytyczne dla rozruchu (np. sterownik dysku) musi być wkompilowane `=y`.

## Wnioski i ograniczenia
Instalacja wymaga znacznych zasobów CPU/RAM i czasu kompilacji. EFI stub nie zapewnia Secure Boot ani łańcucha zaufania. Konieczny jest test uruchomienia po instalacji.
