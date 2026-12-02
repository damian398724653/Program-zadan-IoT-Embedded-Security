# Changelog

## 2026-12-01: etapy 01, 04, 05 zaliczone

- Status **SUCCESS** dla etapów 01 (Gentoo VM), 04 (Yocto + measured boot + OP-TEE + PKCS#11) i 05 (LUKS + TPM sealing). Kryteria są odhaczone i podlinkowane do logów.
- Zakładka **Dowody** w portalu: logi z `evidence/stage-NN/` wklejane automatycznie, mapowanie kryteriów i zamknięcie kroków ręcznych.
- Tryb `--guided` w weryfikacji, `CRITERIA-<poziom>.md` po każdym przebiegu, `lab-verify status` / `all` / `--export`, `scripts/pull-evidence.sh`.
- Logi HOST dla etapów 05–07 (swtpm / SoftHSM).

## 2026-11-30: poprawki po pierwszym `lab-verify` na RPi5

- Obraz Yocto: `tpm2-pkcs11-tools` i `python3-tpm2-pytss` (działający `tpm2_ptool`).
- `luks-tpm-unlock`: status `NOT-PROVISIONED` dla świeżego obrazu.
- Bezpieczny negatyw etapu 05 na RPi5 (`tpm2_pcrextend` PCR5, bez zmian w `/boot`).
- `measured-boot.service`: oczekiwanie na `/dev/tpmrm0` zamiast zależności od jednostki urządzenia (usunięte 90 s opóźnienia).

## 2026-11-28: framework weryfikacji etapów 01–07

- `verification/lib.sh`, `lib-tpm.sh`, `stage-NN/verify.sh [host|vm|rpi5]` z identyfikatorami `S<etap>-<H|V|R><n>`.
- Receptura `lab-verification` w obrazie Yocto (`lab-verify <etap>`).
- `scripts/check-verification-ids.sh`, `make verify-lint`, job CI.
- Statusy etapów z pola `state:` w `docs/tasks/NN-*.md` (`hooks/stages.py`).

## 2026-11-25: implementacje etapów 06 i 07

- `implementation/task6-ota/`: warstwa Yocto SWUpdate, A/B + rescue, podpis CMS, anti-rollback.
- `implementation/task7-pki/`: mini-CA, enrolment z kluczem w PKCS#11, mTLS (REST, MQTT), rotacja, rewokacja.
