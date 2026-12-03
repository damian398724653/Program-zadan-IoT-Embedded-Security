# IoT / Embedded Security Lab

Autor: **Damian Reclaf**

[![CI](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/ci.yml/badge.svg)](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/ci.yml)
[![Docs](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/documentation.yml/badge.svg)](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/)

Laboratorium Linux / IoT / Embedded Security na Raspberry Pi 5 z TPM 2.0: Gentoo (VM i RPi5), peryferia, Yocto z pomiarem rozruchu do TPM, OP-TEE i PKCS#11, szyfrowanie LUKS z kluczem w TPM. Każdy wynik ma log w `evidence/`.

**Dla weryfikującego:** każde zadanie ma własny folder z kryteriami, dowodami, poleceniami do samodzielnego sprawdzenia i znanymi ograniczeniami: [`zadanie-01`](zadanie-01/) · [`zadanie-02`](zadanie-02/) · [`zadanie-03`](zadanie-03/) · [`zadanie-04`](zadanie-04/) · [`zadanie-05`](zadanie-05/).

**Portal:** <https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/>

## Stan

| Etap | Zakres | Status | Dowód |
|---|---|---|---|
| 01 | Gentoo na VM, własny kernel | `SUCCESS` | VM: PASS 14 / FAIL 0 · [`evidence/stage-01`](evidence/stage-01/) |
| 02 | Gentoo na Raspberry Pi 5 | `SUCCESS` | RPi5: PASS 15 / FAIL 0, binhost · [`evidence/stage-02`](evidence/stage-02/) |
| 03 | Peryferia RPi5 | `SUCCESS` | 10 peryferiów, I2C przełączone przez DT · [`evidence/stage-03`](evidence/stage-03/) |
| 04 | Yocto + pomiar rozruchu do TPM (z userspace) + OP-TEE + PKCS#11 | `SUCCESS` | RPi5 + TPM: PASS 11 / FAIL 0; xtest 0 błędów; brak logu powtarzalnego builda · [`evidence/stage-04`](evidence/stage-04/) |
| 05 | LUKS2 + TPM sealing | `SUCCESS` | RPi5: unlock / odmowa / recovery / re-seal · [`evidence/stage-05`](evidence/stage-05/) |
| 06 | Podpisane OTA (SWUpdate, A/B) | `IN PROGRESS` | HOST: PASS 10 / FAIL 0; brak testu na sprzęcie |
| 07 | Tożsamość urządzenia i PKI | `IN PROGRESS` | HOST (SoftHSM): PASS 16 / FAIL 0; brak `BACKEND=tpm` |
| 08–13 | OP-TEE TA, AWS IoT, sieć, SBOM, CI/CD, i.MX8M | `NOT STARTED` | — |

## Struktura

```text
zadanie-01 … 05/     punkt wejścia dla weryfikującego: kryteria, dowody, polecenia, ograniczenia
docs/                portal MkDocs (etapy, weryfikacja, dowody, notatki)
evidence/stage-NN/   logi z VM, RPi5, QEMU i hosta
verification/        verify.sh [host|vm|rpi5] dla etapów 01–07 (na obrazie Yocto: lab-verify)
scripts/             Gentoo VM, Gentoo RPi5, Yocto.sh, kontrole repo
implementation/      kod etapów 06 (OTA, SWUpdate) i 07 (PKI, mTLS)
hooks/stages.py      statusy, pasek postępu i tabele dowodów generowane przy buildzie
```

## Szybki start

```bash
python3 -m venv .venv && source .venv/bin/activate
python3 -m pip install -r requirements.txt
python3 -m mkdocs serve        # podgląd portalu
make all                       # lint, sekrety, testy, build --strict (to samo robi CI)
```

Do `make test` potrzebne są (Ubuntu 24.04): `softhsm2 opensc libengine-pkcs11-openssl mosquitto mosquitto-clients shellcheck`.

Instrukcje etapów są na stronach w portalu: [01](docs/tasks/01-gentoo-vm.md) · [02](docs/tasks/02-gentoo-raspberry-pi.md) · [03](docs/tasks/03-peripherals.md) · [04](docs/tasks/04-yocto-secure-boot.md) · [05](docs/tasks/05-luks-tpm.md).

## Bezpieczeństwo repo

Nie commituj kluczy prywatnych, tokenów SoftHSM, plików `user-pin`, obrazów (`*.wic`, `*.img`) ani logów z danymi identyfikującymi. `.gitignore` i `make secrets` (także w CI) to pilnują.
