# Etap 07 · poziom HOST · dowody wg kryteriów

Wygenerowano: 2026-12-01T23:41:05Z. Log przebiegu: verify-host-20261201-234054.log

| Kryterium | Stan (ten poziom) | Kontrole | Pliki dowodowe |
|---|---|---|---|
| **C1** Klucz prywatny nigdy nie opuszcza TPM (umie to udowodnić, nie tylko zadeklarować) | [PASS] automaty | S07-H2 PASS; S07-H3 PASS; S07-H4 PASS; S07-H5 PASS | verify-host-20261201-234054.log |
| **C2** mTLS do brokera MQTT (mosquitto) i do przykładowego REST API, z kluczem klienta przez tpm2-pkcs11 | [PASS] automaty | S07-H6 PASS; S07-H7 PASS; S07-H8 PASS; S07-H9 PASS; S07-H10 PASS | verify-host-20261201-234054.log |
| **C3** Rotacja certyfikatu urządzenia bez przestoju; rewokacja po stronie CA przetestowana | [PASS] automaty | S07-H11 PASS; S07-H12 PASS; S07-H13 PASS; S07-H14 PASS | verify-host-20261201-234054.log |

Uwaga: PASS dotyczy tylko kontroli uruchomionych na tym poziomie. Kryterium jest zaliczone, gdy komplet poziomów z planu testów jest na PASS, a kroki ręczne mają zapisane dowody.
