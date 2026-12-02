# Notatka · etap 02 · Gentoo na Raspberry Pi 5

**Podsumowanie:** Gentoo ARM64 działa na fizycznym Raspberry Pi 5. 332 z 341 pakietów zainstalowano jako gotowe binaria z binhosta, więc kompilacja na urządzeniu nie była potrzebna.

## Pojęcia

- **Binhost**: repozytorium skompilowanych pakietów Gentoo. Portage pobiera gotowy pakiet zamiast budować go lokalnie.
- **crossdev**: narzędzie budujące na hoście kompilator skrośny dla innej architektury (tu ARM64). Kompilacja odbywa się na hoście, a urządzenie jedynie instaluje wynik.

## Decyzje

- **Przygotowanie systemu na hoście i zapis na kartę microSD**: szybsze i bezpieczniejsze niż instalacja bezpośrednio na urządzeniu.
- **Binhost zamiast kompilacji na urządzeniu**: RPi 5 dysponuje 2 GB RAM i kartą SD o ograniczonej trwałości, więc kompilacja trwałaby wiele godzin i zużywała nośnik.
- **SSH wyłącznie z kluczem i na konto nie-root**: konto root jest zablokowane, a administracja odbywa się przez `sudo`.
- **Minimalny zestaw usług** (sieć, SSH, synchronizacja czasu): każda dodatkowa usługa zwiększa powierzchnię ataku.

## Rozważone alternatywy

- **crossdev**: pełna kontrola nad flagami i poprawkami kosztem utrzymania własnego toolchainu. Uzasadniony dla pakietów niedostępnych w binhoście.
- **Kompilacja natywna na urządzeniu**: najprostsza koncepcyjnie, ale bardzo czasochłonna i obciążająca nośnik.

## Mini threat model (3 zdania)

Błędny wybór urządzenia blokowego może usunąć dane z dysku hosta, dlatego instalator wymaga jego jawnego potwierdzenia. Hasła WiFi i klucze nie mogą trafiać do repozytorium ani logów. Usługa SSH stanowi główny punkt dostępu do urządzenia, dlatego akceptuje wyłącznie klucze i jedno, wskazane konto.

## Pytania „dlaczego tak”

**Dlaczego pakiety nie są kompilowane na RPi 5?** Ograniczona pamięć RAM, powolny i zużywający się nośnik oraz brak powtarzalności. Na hoście pakiet buduje się raz, z jednolitą konfiguracją i toolchainem.

**Na jakiej podstawie binaria są zaufane?** Pakiety binhosta są podpisane kluczem GPG Gentoo, a Portage odrzuca pakiety bez poprawnego podpisu.

**Co zapewnia blokada konta root i haseł w SSH?** Eliminuje ataki słownikowe na hasła i bezpośrednie logowanie z uprawnieniami administratora. Nie chroni natomiast przed przejęciem klucza SSH z komputera administratora.
