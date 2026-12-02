# Notatka · etap 05 · LUKS + TPM sealing

**Podsumowanie:** partycja `/data` jest zaszyfrowana LUKS2. Klucz jest zapieczętowany w TPM i zwalniany wyłącznie przy niezmienionych plikach rozruchowych. Po zmianie jądra lub konfiguracji partycja pozostaje zablokowana, a dostęp zapewnia hasło awaryjne.

## Pojęcia

- **LUKS**: standard szyfrowania partycji w Linuksie. Obsługuje wiele slotów kluczy, czyli niezależnych metod odblokowania tego samego wolumenu.
- **Sealing (pieczętowanie)**: zapis klucza w TPM z warunkiem jego zwolnienia wyłącznie przy określonych wartościach PCR.
- **Polityka PCR**: zestaw rejestrów, których wartości muszą się zgadzać. Tu PCR 0, 1, 4, 5 i 7.

## Decyzje

- **Dwa sloty LUKS**: TPM (automatyczne odblokowanie) oraz hasło awaryjne (recovery), ponieważ awaria TPM bez hasła oznaczałaby utratę danych.
- **Polityka PCR 0,1,4,5,7**: obejmuje platformę, `config.txt`/DT, jądro, `cmdline.txt` i stan Secure Boot. PCR 2, 3 i 6 są na RPi 5 nieużywane.
- **Aktualizacja z ponownym pieczętowaniem**: przed restartem wyznaczane są przewidywane wartości PCR dla nowej wersji, a klucz jest pieczętowany także pod nie (slot `next`). Dotychczasowy slot pozostaje na potrzeby wycofania aktualizacji.

## Rozważone alternatywy

- **Klucz w pliku na nośniku**: odrzucone, ponieważ kopia nośnika zawierałaby również klucz.
- **Polityka autoryzowana podpisem (`PolicyAuthorize`)**: ułatwia aktualizacje floty urządzeń. Kierunek dalszego rozwoju.

## Mini threat model (3 zdania)

Partycja `/data` przechowuje klucze, certyfikaty i konfigurację, których kradzież nośnika nie może ujawnić. Atakujący z fizycznym dostępem może skopiować nośnik lub podmienić jądro albo `cmdline.txt`, aby wymusić automatyczne odblokowanie. Polityka PCR uniemożliwia taki atak, a ryzyko resztkowe stanowią słabe hasło awaryjne oraz pomiar w przestrzeni użytkownika.

## Pytania „dlaczego tak”

**Co w przypadku awarii lub wyczyszczenia TPM?** Klucz zapieczętowany w TPM przestaje być dostępny, więc wolumen odblokowuje wyłącznie hasło awaryjne. Dlatego jest ono obowiązkowe i przechowywane poza urządzeniem.

**Dlaczego pieczętowanie odbywa się przed restartem?** Po aktualizacji wartości PCR ulegną zmianie i dotychczasowa polityka odmówiłaby zwolnienia klucza. Slot `next` jest przygotowany pod nowe wartości, co zapewnia automatyczne odblokowanie. `update.log` potwierdza zgodność wszystkich PCR (`ZGODNE`).

**Jak zweryfikowano odmowę bez ingerencji w nośnik?** Polecenie `tpm2_pcrextend` zmieniło wartość PCR5 w TPM bez modyfikacji plików. TPM odmówił zwolnienia klucza, a restart przywrócił stan wyjściowy. Rzeczywistą zmianę jądra i `cmdline.txt` zweryfikowano na programowym TPM (swtpm).
