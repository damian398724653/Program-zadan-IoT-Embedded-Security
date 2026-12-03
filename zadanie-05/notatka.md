# Notatka · etap 05 · LUKS + TPM sealing

**Podsumowanie:** partycja `/data` jest zaszyfrowana LUKS2. Klucz jest zapieczętowany w TPM i zwalniany wyłącznie przy niezmienionych plikach rozruchowych. Po zmianie jądra lub konfiguracji partycja pozostaje zablokowana, a dostęp zapewnia hasło awaryjne.

## Pojęcia

- **dm-crypt**: mechanizm jądra Linux do szyfrowania urządzeń blokowych (partycji) w locie.
- **LUKS2 (Linux Unified Key Setup, wersja 2)**: standardowy format zaszyfrowanej partycji oparty na dm-crypt. Dane są szyfrowane jednym kluczem głównym, a **sloty kluczy** przechowują ten klucz zabezpieczony różnymi metodami (np. hasłem albo sekretem z TPM). Każdy slot niezależnie otwiera ten sam wolumen.
- **AES-XTS**: tryb szyfrowania AES przeznaczony do dysków. Użyto `aes-xts-plain64` z kluczem 512 bitów (2 × 256).
- **Sealing (pieczętowanie)**: zapis sekretu w TPM z polityką, która określa, kiedy TPM może go oddać. **Unseal** to próba odzyskania sekretu. Przy niespełnionej polityce TPM zwraca błąd `policy check failed`.
- **Polityka PCR**: warunek, że wskazane rejestry PCR mają określone wartości. Tu PCR 0, 1, 4, 5 i 7.
- **Licznik DA (Dictionary Attack lockout)**: zabezpieczenie TPM przed zgadywaniem. Po zbyt wielu nieudanych autoryzacjach TPM czasowo blokuje operacje.
- **swtpm (software TPM)**: programowy emulator TPM 2.0 do testów na PC, bez ryzyka dla sprzętu.
- **Re-sealing**: ponowne zapieczętowanie klucza pod nowe wartości PCR, np. po aktualizacji jądra.

## Decyzje

- **Dwa sloty LUKS**: TPM (automatyczne odblokowanie) oraz hasło awaryjne (recovery), ponieważ awaria TPM bez hasła oznaczałaby utratę danych.
- **Polityka PCR 0,1,4,5,7**: obejmuje platformę, `config.txt`/DT, jądro, `cmdline.txt` i stan Secure Boot. PCR 2, 3 i 6 są na RPi 5 nieużywane.
- **Aktualizacja z ponownym pieczętowaniem**: przed restartem wyznaczane są przewidywane wartości PCR dla nowej wersji, a klucz jest pieczętowany także pod nie (slot `next`). Dotychczasowy slot pozostaje na potrzeby wycofania aktualizacji.

## Rozważone alternatywy

- **Klucz w pliku na nośniku**: odrzucone, ponieważ kopia nośnika zawierałaby również klucz.
- **Polityka autoryzowana podpisem (`PolicyAuthorize`)**: ułatwia aktualizacje floty urządzeń. Kierunek dalszego rozwoju.

## Mini threat model (3 zdania)

Partycja `/data` przechowuje klucze, certyfikaty i konfigurację, których kradzież nośnika nie może ujawnić. Atakujący z fizycznym dostępem może skopiować nośnik lub podmienić jądro, `config.txt` albo `cmdline.txt`, aby wymusić automatyczne odblokowanie. Polityka PCR blokuje podmianę plików z `/boot` i kopię nośnika na innym urządzeniu, ale nie chroni przed zmianą niezaszyfrowanego i niemierzonego rootfs (np. skryptu odblokowania) ani przed procesem z uprawnieniami root po starcie, bo PCR nie są „zamykane” po odblokowaniu i unseal można powtórzyć.

**Ryzyko resztkowe i kierunek:** słabe hasło awaryjne; pomiar w userspace; rootfs poza pomiarem; brak rozszerzenia PCR po odblokowaniu. Kierunek: extend PCR po odblokowaniu, rootfs tylko do odczytu z dm-verity, firmware mierzące rozruch (etap 13).

## Pytania „dlaczego tak”

**Co w przypadku awarii lub wyczyszczenia TPM?** Klucz zapieczętowany w TPM przestaje być dostępny, więc wolumen odblokowuje wyłącznie hasło awaryjne. Dlatego jest ono obowiązkowe i przechowywane poza urządzeniem.

**Dlaczego pieczętowanie odbywa się przed restartem?** Po aktualizacji wartości PCR ulegną zmianie i dotychczasowa polityka odmówiłaby zwolnienia klucza. Slot `next` jest przygotowany pod nowe wartości, co zapewnia automatyczne odblokowanie. `update.log` potwierdza zgodność wszystkich PCR (`ZGODNE`).

**Jak zweryfikowano odmowę bez ingerencji w nośnik?** Polecenie `tpm2_pcrextend` zmieniło wartość PCR5 w TPM bez modyfikacji plików. TPM odmówił zwolnienia klucza, a restart przywrócił stan wyjściowy. Rzeczywistą zmianę jądra i `cmdline.txt` zweryfikowano na programowym TPM (swtpm).
