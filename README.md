# IoT / Embedded Security Lab

Autor: **Damian Reclaf**

[![CI](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/ci.yml/badge.svg)](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/ci.yml)
[![Docs](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/documentation.yml/badge.svg)](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/)

Laboratorium Linux / IoT / Embedded Security na Raspberry Pi 5 z TPM 2.0: Gentoo (VM i RPi5), peryferia, Yocto z pomiarem rozruchu do TPM, OP-TEE i PKCS#11, szyfrowanie LUKS z kluczem w TPM. Każdy wynik ma log w folderze zadania (`zadanie-NN/dowody/`).

**Dla weryfikującego:** każde zadanie ma własny folder z artefaktami, procedurą weryfikacji, dowodami i notatką, a jego `README.md` mapuje kryteria programu na dowody: [`zadanie-01`](zadanie-01/) · [`zadanie-02`](zadanie-02/) · [`zadanie-03`](zadanie-03/) · [`zadanie-04`](zadanie-04/) · [`zadanie-05`](zadanie-05/). Wszystko poza zadaniami (portal, wspólna biblioteka weryfikacji, kontrole repo, etapy 06–07 w toku) jest w folderze [`github-pages/`](github-pages/).

**Portal:** <https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/>

## Stan

| Etap | Zakres | Status | Dowód |
|---|---|---|---|
| 01 | Gentoo na VM, własny kernel | `SUCCESS` | VM: PASS 14 / FAIL 0 · [`zadanie-01/dowody`](zadanie-01/dowody/) |
| 02 | Gentoo na Raspberry Pi 5 | `SUCCESS` | RPi5: PASS 15 / FAIL 0, binhost · [`zadanie-02/dowody`](zadanie-02/dowody/) |
| 03 | Peryferia RPi5 | `SUCCESS` | 10 peryferiów, I2C przełączone przez DT · [`zadanie-03/dowody`](zadanie-03/dowody/) |
| 04 | Yocto + pomiar rozruchu do TPM (z userspace) + OP-TEE + PKCS#11 | `SUCCESS` | RPi5 + TPM: PASS 11 / FAIL 0; xtest 0 błędów; brak logu powtarzalnego builda · [`zadanie-04/dowody`](zadanie-04/dowody/) |
| 05 | LUKS2 + TPM sealing | `SUCCESS` | RPi5: unlock / odmowa / recovery / re-seal · [`zadanie-05/dowody`](zadanie-05/dowody/) |
| 06 | Podpisane OTA (SWUpdate, A/B) | `IN PROGRESS` | HOST: PASS 10 / FAIL 0; brak testu na sprzęcie |
| 07 | Tożsamość urządzenia i PKI | `IN PROGRESS` | HOST (SoftHSM): PASS 16 / FAIL 0; brak `BACKEND=tpm` |
| 08–13 | OP-TEE TA, AWS IoT, sieć, SBOM, CI/CD, i.MX8M | `NOT STARTED` | — |

## Struktura

Każde zakończone zadanie (01–05) ma własny folder z kompletem plików:

```text
zadanie-NN/
├── README.md        kryteria programu → dowody, fragmenty logów, polecenia, ograniczenia dowodów
├── artefakty/       skrypty zadania (instalatory Gentoo, Yocto.sh)
├── weryfikacja/     verify.sh [host|vm|rpi5] i skrypty pomocnicze
├── dowody/          logi z VM, RPi5, QEMU i hosta, CRITERIA-<poziom>.md
└── notatka.md       notatka projektowa (decyzje, alternatywy, threat model)

github-pages/
├── docs/, hooks/, mkdocs.yml   portal MkDocs (strony etapów, procedury weryfikacji, statusy)
├── verification/    wspólna biblioteka weryfikacji (lib.sh, lib-tpm.sh, run-all.sh, status.sh)
│                    oraz stage-06/, stage-07/ (etapy w toku)
├── evidence/        stage-06/, stage-07/: dowody etapów w toku
├── implementation/  kod etapów w toku: task6-ota (OTA, SWUpdate), task7-pki (PKI, mTLS)
└── scripts/         kontrole repo (sekrety, spójność ID, identyczność kopii), uruchamiane przez make i CI
```

Skrypty wspólne dla dwóch zadań leżą w obu folderach jako identyczne kopie: `gentoo-rpi5-flash.sh` w `zadanie-02` i `zadanie-03`, `Yocto.sh` w `zadanie-04` i `zadanie-05`. `make verify-lint` (także w CI) sprawdza, że kopie są identyczne.

## Dowody: nazewnictwo i zasady

| Wzorzec w `zadanie-NN/dowody/` | Zawartość |
|---|---|
| `verify-<poziom>-<YYYYMMDD-HHMMSS>.log` | pełny przebieg `verify.sh` (poziom: `host`, `vm`, `rpi5`) |
| `CRITERIA-<poziom>.md` | kryteria programu → kontrole → pliki (generowane z jednego przebiegu) |
| `<scenariusz>.log` | dowód kroku ręcznego, np. `positive.log`, `recovery.log`, `pkcs11-tpm.log` |

- Daty `2025-06-26` i `1970-01-01` w logach z RPi5 pochodzą z niezsynchronizowanego zegara urządzenia (RPi5 bez RTC z baterią, przed synchronizacją NTP).
- Z logów usunięto kody kolorów ANSI. Nazwę użytkownika komputera docelowego `scp` zastąpiono `<user>`.
- Logi zapisano przed przeniesieniem plików do folderów `zadanie-NN/`, więc ścieżki w ich treści (`evidence/stage-NN/…`, `verification/stage-NN/…`) to dawny układ repo.
- Przed commitem nowego logu przejrzyj go: PIN-y, hasła, klucze, publiczne IP, MAC, numery seryjne. `make secrets` sprawdza klucze i tokeny.

## Bezpieczeństwo repo

Nie commituj kluczy prywatnych, tokenów SoftHSM, plików `user-pin`, obrazów (`*.wic`, `*.img`) ani logów z danymi identyfikującymi. `.gitignore` i `make secrets` (także w CI) to pilnują.
