# Notatka · etap 05 · LUKS + TPM sealing

**W skrócie:** partycja `/data` jest zaszyfrowana. Klucz trzyma TPM i oddaje go tylko wtedy, gdy pliki startowe są takie jak przy pieczętowaniu. Po zmianie kernela albo konfiguracji dysk zostaje zamknięty, a otworzyć go można hasłem awaryjnym.

## Pojęcia

- **LUKS**: standard szyfrowania partycji w Linuksie. Ma kilka „slotów”, czyli różnych sposobów otwarcia tego samego dysku.
- **Sealing (pieczętowanie)**: TPM zapisuje klucz razem z warunkiem „oddaj tylko, gdy PCR mają te wartości”.
- **Polityka PCR**: lista rejestrów, które muszą się zgadzać. Tu PCR 0, 1, 4, 5 i 7.

## Decyzje

- **Dwa sloty LUKS**: TPM (automatycznie przy starcie) i hasło awaryjne (recovery), bo bez hasła awaria TPM oznaczałaby utratę danych.
- **Polityka PCR 0,1,4,5,7**, bo obejmuje płytkę, `config.txt`/DT, kernel, `cmdline.txt` i stan Secure Boot. PCR 2, 3 i 6 na RPi5 są puste, więc nic by nie dodały.
- **Aktualizacja z ponownym pieczętowaniem**: przed restartem liczę, jakie PCR da nowy kernel, i pieczętuję klucz także pod te wartości (slot `next`). Stary slot zostaje na wypadek powrotu do poprzedniej wersji.

## Alternatywy

- **Klucz w pliku na dysku**: odrzucone, bo każdy, kto skopiuje kartę, ma też klucz.
- **Polityka podpisana przez producenta (`PolicyAuthorize`)**: wygodniejsze aktualizacje wielu urządzeń. Pomysł na później.

## Mini threat model (3 zdania)

Na `/data` leżą klucze, certyfikaty i konfiguracja, więc kradzież karty nie może ich ujawnić. Złodziej może skopiować kartę albo podmienić kernel lub `cmdline.txt`, żeby dysk otworzył się sam. Polityka PCR blokuje to, ale słabe hasło awaryjne albo atakujący z rootem (pomiar jest w userspace) to ryzyko, które zostaje.

## Pytania „dlaczego tak”

**Co się stanie, jak TPM padnie albo zostanie wyczyszczony?** Klucza z TPM już nie ma, więc dysk otworzy tylko hasło awaryjne. Dlatego jest obowiązkowe i trzymane poza urządzeniem.

**Po co pieczętować klucz przed restartem?** Po aktualizacji PCR będą inne i TPM by odmówił. Slot `next` jest przygotowany pod nowe wartości, więc system odblokuje się sam. W `update.log` wszystkie PCR mają wynik `ZGODNE`.

**Jak sprawdziłeś odmowę bez psucia płytki?** Komendą `tpm2_pcrextend` zmieniłem wartość PCR5 w TPM, bez ruszania plików na karcie. TPM odmówił, a restart wszystko przywrócił. Prawdziwą zmianę kernela i `cmdline.txt` sprawdziłem na programowym TPM (swtpm).
