# Engineering Note 07 — Tożsamość urządzenia: TPM, PKI i mTLS

- **Powiązany etap:** Device identity & PKI
- **Data:** 2026-11-26

## Kontekst i cel

Klucz tożsamości urządzenia generowany w TPM, CSR z urządzenia, własna mini-CA, mTLS do MQTT i REST, rotacja certyfikatu bez przestoju i odwołanie.

## Decyzje projektowe

- Klucz ECC P-256 tworzony w tokenie PKCS#11 (`tpm2-pkcs11` na urządzeniu); prywatna część jest nieeksportowalna, CSR podpisywany kluczem z tokenu (dowód posiadania).
- Mini-CA na OpenSSL z krótkimi certyfikatami urządzeń (30 dni) i CRL; serwery przeładowują CRL i certyfikaty sygnałem SIGHUP.
- Rotacja: nowy klucz i CSR, podpisanie, atomowa zmiana symlinków; stary certyfikat pozostaje ważny w okresie przejściowym, więc połączenia nie są przerywane.
- Tożsamość klienta = CN certyfikatu, ACL brokera ogranicza temat do `devices/<CN>/#`.

## Rozważone alternatywy

step-ca zamiast OpenSSL (więcej automatyzacji ACME, większy koszt wdrożenia). OCSP zamiast CRL (mniejsze opóźnienie odwołania, wymaga responder). Klucz w TEE zamiast TPM (zależne od etapu 08).

## Mini threat model — 3 zdania

1. **Zasoby i wpływ:** Klucz prywatny urządzenia jest jego tożsamością, więc jego kradzież pozwala podszyć się pod urządzenie wobec brokera i API.
2. **Aktor zagrożenia i ścieżka ataku:** Atakujący z dostępem root na urządzeniu próbuje skopiować klucz z dysku lub użyć go zdalnie.
3. **Zabezpieczenia i ryzyko resztkowe:** Klucz w TPM i krótkie certyfikaty z CRL ograniczają skutki kradzieży, ale okno między odwołaniem a przeładowaniem CRL oraz brak testu na fizycznym TPM pozostają ryzykiem resztkowym.

## Weryfikacja i dowody

`evidence/stage-07/local-test-softhsm-2026-11-25.log`: 13× PASS (SoftHSM): enrollment, mTLS REST i MQTT, rotacja bez nieudanych żądań, odwołanie odrzucane przez oba serwisy. Test ACL brokera (MQTT v5, QoS 1): własny temat `RC:0/16`, cudzy `RC:135`. Rewokacja (CRL) i rotacja przetestowane na SoftHSM. Kluczowy dowód z fizycznego TPM (`BACKEND=tpm`, `prove-key-in-tpm.sh`) jeszcze nie wykonano.

## Demo (30 min)

1. HOST: `verify.sh host` — 16 kontroli (5 min).
2. Certyfikat: `openssl x509 -text` — EKU, ważność, wystawca (3 min).
3. RPi5: `prove-key-in-tpm.sh` + transplant (7 min).
4. mTLS do mosquitto i REST z kluczem w TPM (5 min).
5. Rotacja przy ruchu i rewokacja (7 min).
6. Pytania (3 min).

## Pytania „dlaczego tak"

**1. Dlaczego CSR generujesz na urządzeniu, a nie w CA?**

Bo klucz prywatny powstaje w TPM i nigdy go nie opuszcza — do CA trafia tylko CSR z kluczem publicznym i podpisem dowodzącym posiadania klucza. CA widzi klucz publiczny i tożsamość (CN), ale nigdy materiał klucza prywatnego.

**2. Jak udowodnisz, że klucz nie opuszcza TPM i czemu `NEVER_EXTRACTABLE` to za mało?**

Atrybut to tylko deklaracja w store PKCS#11, więc dowód składa się z trzech warstw: atrybuty (`SENSITIVE`, `NEVER_EXTRACTABLE`), brak materiału klucza w systemie plików z odmową odczytu `CKA_VALUE` oraz test transplantacji — skopiowanie całego store na inny TPM nie pozwala podpisać, bo klucz jest związany z seedem konkretnego układu.

**3. Jak rewokacja trafia do usług i jakie jest okno, w którym odwołany cert jeszcze działa?**

CA publikuje CRL, a mosquitto i serwer REST ładują go (po odświeżeniu/reloadzie), więc cert działa do czasu odświeżenia CRL — to okno trzeba opisać i skrócić (częste CRL lub OCSP). Rotację bez przestoju robię dwoma certyfikatami: nowy jest przełączany (`current.crt`) zanim stary wygaśnie, a długo żyjące połączenia MQTT przechodzą na nowy cert przy najbliższym reconnect.

## Wnioski i dalsze działania

SoftHSM potwierdza przepływ PKI, nie ochronę klucza sprzętem. Domknąć: test na TPM, ACL brokera, rotacja przy długo żyjących połączeniach MQTT, ustawienie haseł TPM.

## Źródła

RFC 5280 (X.509/CRL), PKCS#11 v2.40, tpm2-pkcs11, dokumentacja Mosquitto TLS.
