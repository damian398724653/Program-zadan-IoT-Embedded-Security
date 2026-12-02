# Weryfikacja 07 · Tożsamość urządzenia i PKI

!!! warning "Stan: IN PROGRESS · HOST (SoftHSM) PASS 16 / FAIL 0 (2026-12-01). Brakuje przebiegu z kluczem w fizycznym TPM."
    Logi: [Dowody · etap 07](../evidence/stage-07.md).

## Plan testów

Cały przepływ PKI sprawdzasz na SoftHSM (bez sprzętu), a na RPi5 dowodzisz klucza w fizycznym TPM. VM nic nie dodaje.

| Poziom | Po co | Polecenie |
|---|---|---|
| HOST | **CA, mTLS REST+MQTT, ACL, rotacja, CRL** na SoftHSM | `bash verification/stage-07/verify.sh host` |
| VM | pominięte — swtpm nie dodaje dowodu ponad HOST i RPi5 | — |
| RPi5 | **klucz w fizycznym TPM**, transplant, mTLS z TPM | `lab-verify 7`<br>`/usr/share/embedded-lab/verification/stage-07/verify.sh` |

## Kryteria i dowody

| # | Kryterium | Dowody |
|---|---|---|
| C1 | **Klucz prywatny nigdy nie opuszcza TPM** (umie to udowodnić, nie tylko zadeklarować) | S07-H2 … H5, V4/V5/V9, R4/R5/R9 |
| C2 | **mTLS do brokera MQTT (mosquitto) i do przykładowego REST API**, z kluczem klienta przez `tpm2-pkcs11` | S07-H6 … H10, V10/V11, R10/R11 |
| C3 | **Rotacja certyfikatu urządzenia bez przestoju**; **rewokacja po stronie CA przetestowana** | S07-H11 … H14, V12/V13, R12/R13 |

??? abstract "Poziom 1 — HOST (SoftHSM)"
    SoftHSM zachowuje się jak token PKCS#11, więc **cały przepływ PKI jest realnie testowany**. Nie dowodzi to ochrony sprzętowej klucza (to V/R).

    | ID | Co dowodzi | Oczekiwany wynik |
    |---|---|---|
    | S07-H1 | CSR z „urządzenia" → cert podpisany przez nasze CA | `openssl verify` OK |
    | S07-H2 | Klucz `CKA_SENSITIVE` | PASS |
    | S07-H3 | Klucz `CKA_NEVER_EXTRACTABLE` | PASS |
    | S07-H4 | **Odczyt wartości klucza (`CKA_VALUE`) odrzucony** | błąd tokena |
    | S07-H5 | Podpis z tokena weryfikuje się kluczem z certyfikatu | OK |
    | S07-H6 | mTLS REST: klient z kluczem w PKCS#11 uwierzytelniony | JSON z CN urządzenia |
    | S07-H7 | REST bez certyfikatu klienta | odrzucone |
    | S07-H8 | mTLS MQTT: publish na własny temat | CONNACK 0 |
    | S07-H9 | **ACL**: własny temat dozwolony | `RC:0/16` |
    | S07-H10 | **ACL**: cudzy temat odrzucony | `RC:135` (Not authorized) — wymaga MQTT v5 + QoS 1, bo v3.1.1 odrzuca po cichu |
    | S07-H11 | **Rotacja** bez przestoju | 0 nieudanych żądań w trakcie przełączenia |
    | S07-H12 | Nowy cert po rotacji działa | PASS |
    | S07-H13 | **Rewokacja** → REST | odwołany cert odrzucony |
    | S07-H14 | **Rewokacja** → MQTT | odwołany cert odrzucony |
    | S07-H15 | `local-test.sh` jako całość | `OK` |
    | S07-H16 | Notatka (dowód „klucz nie opuszcza", rotacja, rewokacja, threat model) | PASS |
    | S07-H17 | Demo | [Notatka → Demo](../engineering-notes/stage-07.md#demo-30-min) |

??? abstract "Poziom 2 — VM (QEMU)"
    Uruchom: `bash verification/stage-07/verify.sh vm`

    `BACKEND=tpm`. Poziom V używa `swtpm` + `tpm2-pkcs11` (ten sam kod, TPM programowy), poziom R — układu Infineon.

    | ID | Co dowodzi | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S07-V1 | TPM dostępny | `ls /dev/tpmrm0` | istnieje |
    | S07-V2 | Moduł PKCS#11 | `tpm2_ptool`, `libtpm2_pkcs11.so` | obecne |
    | S07-V3 | PKI na partycji `/data` | `current.crt`, `current.key-label` | istnieją (przeżyją OTA) |
    | S07-V4 | **Brak klucza PEM** | `grep -rl 'PRIVATE KEY' $PKI_DIR $TPM2_PKCS11_STORE` | **nic** |
    | S07-V5 | **Dowód nieeksportowalności** | `device/prove-key-in-tpm.sh` | atrybuty SENSITIVE / NEVER_EXTRACTABLE, odczyt odmówiony, podpis działa |
    | S07-V6 | Cert zgodny z CA | `openssl verify -CAfile ca.crt current.crt` | OK |
    | S07-V7 | Profil certyfikatu | `openssl V509 -noout -ext extendedKeyUsage …` | `clientAuth`, krótka ważność, klucz EC P-256 |
    | S07-V8 | Licznik DA | `tpm2_getcap properties-variable` | 0 (WARN) |
    | S07-V9 | **TRANSPLANT** (mocny dowód) | skopiuj store `tpm2_pkcs11` na INNY TPM/swtpm, spróbuj podpisu | **musi się nie udać** — klucz jest związany z seedem tego TPM, sam plik store nic nie daje |
    | S07-V10 | **mTLS MQTT z TPM** | `mosquitto_pub --tls-engine pkcs11 -V mqttv5 -q 1 -d …` | CONNACK 0; cudzy temat `RC:135` |
    | S07-V11 | **mTLS REST z TPM** | `curl --engine pkcs11 --key "pkcs11:…" --cert current.crt …` | 200; bez certu odrzucone |
    | S07-V12 | **Rotacja** | `device/rotate.sh` przy pętli żądań | 0 błędów, `current.crt` przełączony |
    | S07-V13 | **Rewokacja** | `ca.sh revoke <serial>` → CRL na usługach | stary cert odrzucony, nowy działa |

??? abstract "Poziom 3 — RPi5"
    Uruchom: `lab-verify 7` (skrypt: `/usr/share/embedded-lab/verification/stage-07/verify.sh`)

    | ID | Co dowodzi | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S07-R1 | TPM dostępny | `ls /dev/tpmrm0` | istnieje |
    | S07-R2 | Moduł PKCS#11 | `tpm2_ptool`, `libtpm2_pkcs11.so` | obecne |
    | S07-R3 | PKI na partycji `/data` | `current.crt`, `current.key-label` | istnieją (przeżyją OTA) |
    | S07-R4 | **Brak klucza PEM** | `grep -rl 'PRIVATE KEY' $PKI_DIR $TPM2_PKCS11_STORE` | **nic** |
    | S07-R5 | **Dowód nieeksportowalności** | `device/prove-key-in-tpm.sh` | atrybuty SENSITIVE / NEVER_EXTRACTABLE, odczyt odmówiony, podpis działa |
    | S07-R6 | Cert zgodny z CA | `openssl verify -CAfile ca.crt current.crt` | OK |
    | S07-R7 | Profil certyfikatu | `openssl R509 -noout -ext extendedKeyUsage …` | `clientAuth`, krótka ważność, klucz EC P-256 |
    | S07-R8 | Licznik DA | `tpm2_getcap properties-variable` | 0 (WARN) |
    | S07-R9 | **TRANSPLANT** (mocny dowód) | skopiuj store `tpm2_pkcs11` na INNY TPM/swtpm, spróbuj podpisu | **musi się nie udać** — klucz jest związany z seedem tego TPM, sam plik store nic nie daje |
    | S07-R10 | **mTLS MQTT z TPM** | `mosquitto_pub --tls-engine pkcs11 -V mqttv5 -q 1 -d …` | CONNACK 0; cudzy temat `RC:135` |
    | S07-R11 | **mTLS REST z TPM** | `curl --engine pkcs11 --key "pkcs11:…" --cert current.crt …` | 200; bez certu odrzucone |
    | S07-R12 | **Rotacja** | `device/rotate.sh` przy pętli żądań | 0 błędów, `current.crt` przełączony |
    | S07-R13 | **Rewokacja** | `ca.sh revoke <serial>` → CRL na usługach | stary cert odrzucony, nowy działa |

    !!! note "Jak „udowodnić", a nie zadeklarować (C1)"
        Trzy warstwy dowodu, od najsłabszej do najmocniejszej: (1) **atrybuty** klucza (`CKA_SENSITIVE`, `CKA_NEVER_EXTRACTABLE`); (2) **brak materiału** — w systemie plików nie ma PEM-a, a odczyt `CKA_VALUE` kończy się błędem; (3) **transplant** — skopiowanie całego store na inny TPM nie pozwala podpisać. Warstwa 3 jest tą, której nie da się „obejść deklaracją" i którą warto pokazać na demo.

??? abstract "Testy negatywne"
    - Cert bez wpisu w ACL (inny CN): publish na obcy temat → `RC:135` (S07-H10).
    - Cert odwołany przez CA: obie usługi odrzucają **po odświeżeniu CRL** (czas propagacji opisz w notatce).
    - Cert wygasły: odrzucony.
