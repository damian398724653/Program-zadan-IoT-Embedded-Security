# Implementacje: zadania 06 i 07

Katalogi `task6-ota/` i `task7-pki/` powstały 2026-11-25. Warstwa Yocto jest samodzielna i nie jest jeszcze zintegrowana z głównym buildem (`Yocto.sh`).

## Task 06 — SWUpdate / A-B / rescue
- `task6-ota/meta-rpi5-ota/` — warstwa Yocto, receptury, konfiguracja SWUpdate i layout WIC.
- `task6-ota/tools/` — integracja warstwy, generowanie klucza developerskiego, podpisywanie i testy podpisu oraz model logiki bootowania.
- Klucz prywatny do podpisywania generuj poza repozytorium. Nie commituj katalogu kluczy.

**Status (IN PROGRESS):** `github-pages/verification/stage-06/verify.sh host` daje PASS 10 / FAIL 0 (2026-12-01). Zakres: podpis CMS `sw-description` (SoftHSM), anti-rollback, model bootcount i analiza statyczna warstwy, U-Boot i `sw-description`. Logi są w `github-pages/evidence/stage-06/`. Receptury Yocto i logika U-Boot nie były jeszcze uruchomione na docelowym sprzęcie; model bootowania to symulacja, nie test U-Boot.

## Task 07 — device identity / PKI
- `task7-pki/ca/` — mini-CA OpenSSL.
- `task7-pki/device/` — enrolment, rotacja certyfikatu i demonstracja właściwości klucza przez PKCS#11.
- `task7-pki/services/` — konfiguracja Mosquitto i przykładowe REST API.
- `task7-pki/test/` — test lokalny.

**Status (IN PROGRESS):** `github-pages/verification/stage-07/verify.sh host` daje PASS 16 / FAIL 0 (2026-12-01): CA, mTLS REST/MQTT, ACL, rotacja, rewokacja. Logi są w `github-pages/evidence/stage-07/`. Providerem PKCS#11 jest SoftHSM, więc test nie dowodzi, że klucz powstaje i zostaje w fizycznym TPM. Ścieżka `BACKEND=tpm` wymaga przebiegu na RPi5. Sam TPM przez PKCS#11 jest już potwierdzony w etapie 04.

## Zasady bezpieczeństwa
1. Trzymaj CA key, klucze OTA, hasła i tokeny poza repozytorium.
2. Używaj osobnego katalogu roboczego i testowej CA; nie używaj kluczy developerskich w produkcji.
3. Przed wdrożeniem sprawdź wersje Poky, meta-raspberrypi, meta-swupdate, U-Boot i API receptur.
4. Testuj aktualizację na kopii nośnika i sprawdź odzyskiwanie po przerwaniu zasilania.
5. Nie uznawaj anti-rollback za aktywny bez potwierdzenia działania licznika monotonicznego w TPM NV.


## Relacja do `zadanie-04/artefakty/Yocto.sh`

`Yocto.sh` jest skryptem przygotowania/buildowania Yocto i dostarcza komponenty dla etapów 04–05 oraz profil QEMU OP-TEE używany także przy etapie 08. Nie jest pełnym runnerem OTA ani PKI: implementacje etapów 06 i 07 pozostają odpowiednio w `github-pages/implementation/task6-ota/` i `github-pages/implementation/task7-pki/`. Status każdego kryterium ocenia się na podstawie testu i dowodu, a nie samej obecności warstwy lub skryptu.
