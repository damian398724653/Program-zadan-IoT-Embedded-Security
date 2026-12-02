# Engineering note · Stage 02

## Decyzje projektowe
Domyślna ścieżka wykorzystuje Gentoo ARM64 BINHOST i instalację z hosta przez chroot, aby ograniczyć kompilację na Raspberry Pi 5.

## Alternatywy
`crossdev` zapewnia własny toolchain i kontrolę nad konfiguracją, ale zwiększa koszt utrzymania. Kompilacja natywna jest najprostsza koncepcyjnie, lecz może być zbyt wolna i obciążać pamięć urządzenia.

## Mini threat model (3 zdania)
Nośnik instalacyjny może zostać nadpisany lub wymieniony, dlatego urządzenie blokowe musi być jednoznacznie identyfikowane. Hasła Wi-Fi i dane dostępu nie mogą trafiać do publicznego repozytorium ani logów. Usługa SSH wystawiona do niezaufanej sieci zwiększa powierzchnię ataku i powinna używać kluczy oraz ograniczonego dostępu.

## Demo (30 min)

1. Zimny start płytki, SSH z hosta bez hasła (3 min).
2. `uname -a`, `passwd -S root`, `sshd -T` (3 min).
3. `emerge -pv <pakiet>` z `--getbinpkg` pokazuje pakiety binarne (5 min).
4. `make.conf` / `binrepos.conf` i ta notatka (5 min).
5. Pytania (14 min).

## Pytania „dlaczego tak"

**1. Dlaczego binhost/crossdev, a nie kompilacja na RPi?**

RPi 5 ma 2 GB RAM i kartę/dysk o ograniczonej trwałości zapisu; kompilacja całego systemu trwałaby godzinami, zużywała nośnik i była mniej powtarzalna. Binhost/crossdev buduje raz na mocnym hoście z ustalonymi flagami, a urządzenie tylko instaluje gotowe pakiety.

**2. Kiedy crossdev jest lepszy od binhosta i co z zaufaniem do binarek?**

Crossdev wybieram przy własnych patchach, braku pakietu w binhoście albo gdy muszę kontrolować toolchain; binhost przy standardowych pakietach, bo jest szybszy. Zaufanie do binarek opiera się na podpisach pakietów/repozytorium (GPG) i kontroli własnego binhosta — pakiet bez zweryfikowanego podpisu nie powinien być instalowany.

**3. Co zabezpieczasz, blokując roota po SSH i wyłączając hasła, i przed kim?**

Przed zdalnym zgadywaniem haseł i przejęciem pełnych uprawnień jednym krokiem: logowanie tylko kluczem na konto nie-root, a administracja przez `sudo` zostawia ślad w logach i ogranicza skutki wycieku jednego poświadczenia. Nie chroni to przed atakującym z dostępem fizycznym ani przed kradzieżą klucza SSH z hosta.

## Wnioski i ograniczenia
Skrypt przygotowuje nośnik, ale rzeczywisty boot, firmware, sieć i peryferia wymagają sprawdzenia na konkretnej rewizji płytki.
