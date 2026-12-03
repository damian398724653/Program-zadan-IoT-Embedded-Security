# Notatka · etap 07 · Tożsamość urządzenia i PKI

**Podsumowanie:** zbudowano przepływ tożsamości urządzenia: klucz w tokenie PKCS#11, CSR podpisany tym kluczem, własna mini-CA, mTLS do brokera MQTT i REST API, rotacja certyfikatu bez przestoju i odwołanie przez CRL. Przepływ przechodzi na SoftHSM (HOST: PASS 16 / FAIL 0). Przebiegu z kluczem w fizycznym TPM (`BACKEND=tpm`) jeszcze nie wykonano.

## Pojęcia

- **CSR (Certificate Signing Request)**: wniosek o certyfikat z kluczem publicznym, podpisany kluczem prywatnym (dowód posiadania klucza).
- **mTLS (mutual TLS)**: TLS, w którym certyfikat pokazuje także klient. Serwer uwierzytelnia urządzenie po certyfikacie.
- **CRL (Certificate Revocation List)**: lista odwołanych certyfikatów publikowana przez CA.
- **SoftHSM**: programowy token PKCS#11 do testów. Pokazuje przepływ, ale nie chroni klucza sprzętowo.

## Decyzje

- **Klucz ECC P-256 generowany w tokenie** (`enroll.sh`, `--keypairgen --key-type EC:prime256v1`). Prywatna część jest nieeksportowalna, a CSR podpisuje token.
- **Mini-CA na OpenSSL**: certyfikaty urządzeń ważne 30 dni, CRL. Serwer REST przeładowuje certyfikaty i CRL sygnałem `SIGHUP`.
- **Rotacja**: nowy klucz i CSR, podpis CA, atomowa zmiana symlinku. Stary certyfikat działa do przełączenia, więc żądania nie są przerywane (test: 0 nieudanych żądań).
- **Tożsamość = CN certyfikatu**: ACL brokera ogranicza publikację do `devices/<CN>/#`.

## Rozważone alternatywy

- **step-ca**: więcej automatyzacji (ACME), większy koszt wdrożenia.
- **OCSP zamiast CRL**: krótsze okno odwołania, ale wymaga respondera.
- **Klucz w TEE zamiast TPM**: zależy od etapu 08.

## Mini threat model (3 zdania)

Klucz prywatny urządzenia jest jego tożsamością, więc jego kradzież pozwala podszyć się pod urządzenie wobec brokera i API. Atakujący z uprawnieniami root na urządzeniu może próbować skopiować klucz lub używać go zdalnie. Klucz nieeksportowalny i krótkie certyfikaty z CRL ograniczają skutki, a ryzykiem resztkowym są okno między odwołaniem a przeładowaniem CRL oraz brak testu na fizycznym TPM.

## Pytania „dlaczego tak"

**Dlaczego CSR powstaje na urządzeniu?** Klucz prywatny powstaje w tokenie i go nie opuszcza. Do CA trafia tylko CSR z kluczem publicznym.

**Jak wykazać, że klucz nie opuszcza tokenu?** `prove-key-in-tpm.sh` sprawdza atrybuty `CKA_SENSITIVE` i `CKA_NEVER_EXTRACTABLE`, potwierdza odmowę odczytu `CKA_VALUE` i weryfikuje podpis kluczem z certyfikatu. Atrybuty to deklaracja tokenu, więc na SoftHSM nie dowodzą ochrony sprzętowej. Mocniejszy dowód (przebieg na TPM, próba użycia store na innym TPM) jest do wykonania.

**Jak działa rewokacja i jakie jest okno?** CA publikuje CRL, a mosquitto i REST odrzucają odwołany certyfikat po przeładowaniu CRL. Do tego momentu certyfikat działa. Okno skraca częstsze publikowanie CRL albo OCSP.

**Uwagi wdrożeniowe:** do zrobienia: `BACKEND=tpm` na RPi5, rotacja przy długo żyjących połączeniach MQTT, hasła hierarchii TPM.
