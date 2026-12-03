---
stage: 7
level: CORE
group: Rdzeń
state: in-progress
---
# 07 · Tożsamość urządzenia i PKI

**Repo:** [`github-pages/implementation/task7-pki/`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/github-pages/implementation/task7-pki/) · [`github-pages/implementation/task7-pki/test/local-test.sh`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/github-pages/implementation/task7-pki/test/local-test.sh)  
**Strony:** [Weryfikacja](../verification/stage-07.md) · [Dowody](../evidence/stage-07.md) · [Notatka](../engineering-notes/stage-07.md)

## Co jest zrobione

Kod: `github-pages/implementation/task7-pki/`.

- `ca/ca.sh`: mini-CA OpenSSL (certyfikaty 30 dni, CRL).
- `device/`: enrolment (klucz w tokenie PKCS#11, CSR podpisany tym kluczem), rotacja certyfikatu, dowód nieeksportowalności klucza.
- `services/`: Mosquitto z mTLS i ACL po CN oraz REST API z mTLS i CRL (przeładowanie przez SIGHUP).
- `test/local-test.sh`: cały przepływ end-to-end.

Przepływ: klucz w TPM → CSR → CA wydaje certyfikat → mTLS do MQTT i REST → rotacja bez przestoju → odwołanie przez CRL.

!!! warning "Na razie backend SoftHSM"
    Test przechodzi na SoftHSM, więc pokazuje przepływ, ale nie ochronę klucza przez TPM. Brakuje przebiegu z `BACKEND=tpm` na RPi5. Sam TPM przez PKCS#11 działa (etap 04).

## Kryteria ukończenia

- [x] Skrypty CA, CSR, mTLS, rotacji i CRL są dostarczone (`github-pages/implementation/task7-pki/`).
- [x] Przepływ na SoftHSM: PASS 16 / FAIL 0 (enrolment, mTLS REST i MQTT, ACL, rotacja, CRL). Nie dowodzi ochrony klucza przez TPM.
- [ ] Klucz wygenerowany i utrzymywany w fizycznym TPM; eksport prywatnej części niemożliwy.
- [ ] mTLS MQTT i REST przetestowane z urządzenia.
- [ ] Rotacja certyfikatu bez przerwy potwierdzona testem ciągłym.
- [ ] Unieważniony certyfikat odrzucany przez oba serwisy.

<!-- stage-evidence -->

