# IoT / Embedded Security Lab

Autor: **Damian Reclaf**

[![CI](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/ci.yml/badge.svg)](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/ci.yml)
[![Docs](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/documentation.yml/badge.svg)](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/)

Laboratorium Linux / IoT / Embedded Security na Raspberry Pi 5 z TPM 2.0: Gentoo (VM i RPi5), peryferia, Yocto z pomiarem rozruchu do TPM, OP-TEE i PKCS#11, LUKS z kluczem w TPM.

**Dla weryfikującego:** każde zadanie ma własny folder, a jego `README.md` mapuje kryteria programu na dowody: [`zadanie-01`](zadanie-01/) · [`zadanie-02`](zadanie-02/) · [`zadanie-03`](zadanie-03/) · [`zadanie-04`](zadanie-04/) · [`zadanie-05`](zadanie-05/). Wszystko inne (portal, wspólna biblioteka weryfikacji, kontrole repo, etapy 06–07 w toku) jest w [`github-pages/`](github-pages/).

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

```text
zadanie-NN/
├── README.md        kryteria programu → dowody, fragmenty logów, polecenia, ograniczenia dowodów
├── artefakty/       skrypty zadania (instalatory Gentoo, Yocto.sh)
├── weryfikacja/     verify.sh [host|vm|rpi5] i skrypty pomocnicze
├── dowody/          logi z VM, RPi5, QEMU i hosta, CRITERIA-<poziom>.md
└── notatka.md       notatka projektowa (decyzje, alternatywy, threat model)

github-pages/        portal, wspólna biblioteka weryfikacji, kontrole repo, etapy 06–07 (opis w github-pages/README.md)
```

`gentoo-rpi5-flash.sh` (zadania 02 i 03) i `Yocto.sh` (04 i 05) leżą w obu folderach jako identyczne kopie; CI sprawdza, że się nie różnią.

## Dowody

Logi przebiegów `verify.sh` mają nazwy `<poziom>-<rola>-<czas>.log` (np. `rpi5-glowny-010453.log`), `CRITERIA-<poziom>.md` mapuje kryteria na kontrole, a pozostałe pliki to dowody kroków ręcznych. `zadanie-NN/dowody/README.md` opisuje każdy plik i podaje, do którego kryterium należy.

- Daty `2025-06-26` i `1970-01-01` pochodzą z zegara RPi5 przed synchronizacją NTP (płytka nie ma RTC z baterią).
- Z logów usunięto kody kolorów ANSI, a nazwę użytkownika w poleceniu `scp` zastąpiono `<user>`. Ścieżki w treści logów (`evidence/stage-NN/…`, `verification/stage-NN/…`) to układ repo sprzed przeniesienia do `zadanie-NN/`.
