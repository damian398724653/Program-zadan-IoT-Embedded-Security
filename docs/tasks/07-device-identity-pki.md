---
stage: 7
level: CORE
group: Rdzeń
state: in-progress
---
# 07 · Tożsamość urządzenia i PKI

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 07</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">implementation/task7-pki/</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/implementation/task7-pki/" target="_blank" rel="noopener">Mini-CA, enrollment, rotacja i mTLS ↗</a></li>
      <li><span class="lab-source-panel__path">implementation/task7-pki/test/local-test.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/implementation/task7-pki/test/local-test.sh" target="_blank" rel="noopener">Test lokalny PKI ↗</a></li>
    </ul>
  </div>
</div>

## Implementation

Kod: `implementation/task7-pki/` (log testu: `evidence/stage-07/local-test-softhsm-2026-11-25.log`).
- `ca/ca.sh` — mini-CA OpenSSL.
- `device/enroll.sh` — enrolment/CSR przez PKCS#11.
- `device/prove-key-in-tpm.sh` — demonstracja atrybutów klucza i testu podpisu.
- `device/rotate.sh` — rotacja certyfikatu.
- `services/mosquitto.conf`, `services/acl` — broker MQTT z mTLS.
- `services/rest_api.py` — przykładowy endpoint REST z mTLS; tożsamość = CN certyfikatu klienta, weryfikacja CRL, przeładowanie certów i CRL sygnałem SIGHUP bez restartu.
- `test/local-test.sh` — test lokalny.

## Przepływ

1. Urządzenie generuje klucz przez PKCS#11 i tworzy CSR.
2. Mini-CA podpisuje CSR i wydaje certyfikat urządzenia.
3. Klient uwierzytelnia się do MQTT i REST przez mTLS.
4. Rotacja wydaje nowy certyfikat i przełącza aktywny certyfikat; stary może pozostać ważny w okresie przejściowym.
5. CA może unieważnić certyfikat i opublikować CRL.

## Backend PKCS#11

Test lokalny (`test/local-test.sh`) używa SoftHSM jako implementacji PKCS#11. To pozwala testować przepływ CA/mTLS/rotacji, ale nie jest dowodem ochrony klucza przez TPM. Ścieżkę `BACKEND=tpm` uruchom na docelowym TPM i zachowaj dowody: generowanie klucza, atrybuty `CKA_SENSITIVE`/`CKA_EXTRACTABLE`, udany podpis i brak możliwości eksportu prywatnego klucza.

## Uwagi praktyczne

- `mosquitto_pub`/`mosquitto_sub` z kluczem w PKCS#11: `--tls-engine pkcs11 --keyform engine --key "pkcs11:token=...;object=...;type=private"` (flaga `--tls-keyform` nie istnieje). `curl`: `--engine pkcs11 --key-type ENG`.
- Skrypty używają providera `pkcs11-provider`, a gdy go brak — silnika libp11. W obrazie Yocto zapewnić `libp11` i/lub `pkcs11-provider`.
- Na urządzeniu wymagany jest `tpm2_ptool` (pakiet narzędzi tpm2-pkcs11 + zależności Pythona) — obecnie brakuje go w obrazie (patrz etap 04).
- `PKI_DIR=/data/pki` i `TPM2_PKCS11_STORE=/data/tpm2_pkcs11` leżą na partycji danych, która przeżywa aktualizacje OTA (etap 06).
- Test lokalny nie sprawdza ACL brokera (publikacja QoS 0 na cudzy temat nie zwraca błędu) — sprawdzić osobno z `mosquitto_sub`.

## Kryteria ukończenia

Procedura i dowody: [Weryfikacja etapu 07](../verification/stage-07.md).

- [ ] Skrypty CA, CSR, mTLS, rotacji i CRL są dostarczone.
- [x] Test lokalny SoftHSM uruchomiony 2026-11-25 (13× PASS: enrollment, mTLS REST i MQTT, rotacja bez nieudanych żądań, odwołanie przez CRL), log w `evidence/stage-07/`. Nie dowodzi ochrony klucza przez TPM.
- [ ] Klucz wygenerowany i utrzymywany w fizycznym TPM; eksport prywatnej części niemożliwy.
- [ ] mTLS MQTT i REST przetestowane z urządzenia.
- [ ] Rotacja certyfikatu bez przerwy potwierdzona testem ciągłym.
- [ ] Unieważniony certyfikat odrzucany przez oba serwisy.

<!-- stage-evidence -->

## Notatka projektowa

[Notatka projektowa — etap 07](../engineering-notes/stage-07.md) — wymagana do odbioru etapu.
