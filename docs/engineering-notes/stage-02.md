# Notatka · etap 02 · Gentoo na Raspberry Pi 5

**W skrócie:** Gentoo działa na prawdziwym Raspberry Pi 5. Prawie wszystkie pakiety (332 z 341) przyszły jako gotowe binarki z binhosta, więc płytka niczego nie musiała kompilować.

## Pojęcia

- **Binhost**: serwer z gotowymi, skompilowanymi pakietami Gentoo. Portage pobiera binarkę zamiast budować pakiet.
- **crossdev**: narzędzie, które buduje na PC kompilator dla innej architektury (tu ARM64). PC kompiluje, płytka tylko instaluje.

## Decyzje

- **System przygotowany na PC i nagrany na kartę**, bo na PC jest szybciej i bezpieczniej niż instalacja na płytce.
- **Binhost zamiast kompilacji na płytce**, bo RPi5 ma 2 GB RAM i kartę SD: kompilacja trwałaby godzinami i zużywała kartę.
- **Logowanie po SSH tylko kluczem i tylko na zwykłe konto**, root jest zablokowany. Administracja idzie przez `sudo`.
- **Tylko niezbędne usługi** (sieć, SSH, synchronizacja czasu), bo każda usługa to dodatkowa rzecz do zabezpieczenia.

## Alternatywy

- **crossdev**: większa kontrola (własne flagi i patche), ale trzeba utrzymywać własny kompilator. Wybrałbym go przy pakietach, których nie ma w binhoście.
- **Kompilacja na płytce**: najprostsza, ale bardzo wolna i męcząca dla karty SD.

## Mini threat model (3 zdania)

Pomyłka przy wyborze dysku może skasować dysk komputera, dlatego instalator każe jawnie potwierdzić urządzenie. Hasło do WiFi i klucze nie mogą trafić do repozytorium ani logów. SSH jest główną furtką do płytki, więc wpuszcza tylko klucze i tylko jedno konto.

## Pytania „dlaczego tak”

**Dlaczego nie kompilujesz na RPi?** Za mało RAM-u, wolna karta, która się zużywa przy ciągłym zapisie, i brak powtarzalności. Na PC buduje się raz, tymi samymi ustawieniami.

**Skąd wiesz, że binarki są zaufane?** Pakiety z binhosta są podpisane kluczem GPG Gentoo. Portage odrzuca pakiet bez poprawnego podpisu.

**Co daje zablokowanie roota i haseł?** Nikt nie może zgadywać hasła ani zalogować się od razu jako administrator. Nie chroni to jednak przed kradzieżą klucza SSH z mojego komputera.
