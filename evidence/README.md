# Evidence: logi z testów

Surowe logi z przebiegów `verification/stage-NN/verify.sh` i `lab-verify` oraz dowody kroków ręcznych. Te same pliki portal wkleja na stronach **[Dowody](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/)**, a tabele „Dowody” na stronach etapów generuje automatycznie `hooks/stages.py` z zawartości tego katalogu.

| Etap | Status | Poziom | Wynik | Pliki |
|---|---|---|---|---|
| 01 · Gentoo VM | **SUCCESS** | VM | PASS 14 · FAIL 0 | [stage-01/](stage-01/) |
| 02 · Gentoo RPi5 | **SUCCESS** | RPi5 | PASS 15 · FAIL 0 | [stage-02/](stage-02/) |
| 03 · Peryferia | **SUCCESS** | RPi5 | PASS 14 · FAIL 0 | [stage-03/](stage-03/) |
| 04 · Yocto + TPM + TEE | **SUCCESS** | RPi5 + TPM, QEMU ARMv8 | PASS 11 · FAIL 0, xtest 0 błędów | [stage-04/](stage-04/) |
| 05 · LUKS + TPM | **SUCCESS** | RPi5 + TPM, HOST (swtpm) | PASS 12 · FAIL 0 / PASS 16 · FAIL 0 | [stage-05/](stage-05/) |
| 06 · Signed OTA | IN PROGRESS | HOST | PASS 10 · FAIL 0 | [stage-06/](stage-06/) |
| 07 · PKI / mTLS | IN PROGRESS | HOST (SoftHSM) | PASS 16 · FAIL 0 | [stage-07/](stage-07/) |
| 08–13 | NOT STARTED | — | — | — |

## Nazewnictwo

| Wzorzec | Zawartość |
|---|---|
| `verify-<poziom>-<YYYYMMDD-HHMMSS>.log` | pełny przebieg `verify.sh` (poziom: `host`, `vm`, `rpi5`) |
| `CRITERIA-<poziom>.md` | kryteria programu → kontrole → pliki (generowane przez `verify.sh`) |
| `<scenariusz>.log` | dowód kroku ręcznego, np. `positive.log`, `recovery.log`, `pkcs11-tpm.log` |

## Zasady

- Daty `2025-06-26` i `1970-01-01` w logach z RPi5 pochodzą z niezsynchronizowanego zegara urządzenia (RPi5 bez RTC, przed synchronizacją NTP).
- Z logów usunięto kody kolorów ANSI. Nazwę użytkownika komputera docelowego `scp` zastąpiono `<user>`.
- Przed commitem nowego logu przejrzyj go: PIN-y, hasła, klucze, publiczne IP, numery seryjne. `scripts/collect-evidence.sh` maskuje MAC i numery seryjne, a `make secrets` sprawdza klucze i tokeny.
- Zrzuty ekranu wrzucaj do `docs/evidence/stage-NN/`. Pojawią się automatycznie na stronie etapu.
- Zbieranie: na urządzeniu `lab-verify <N> --guided`, na PC `scripts/pull-evidence.sh <ip>`.
