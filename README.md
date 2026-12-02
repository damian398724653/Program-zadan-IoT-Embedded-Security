# IoT / Embedded Security Lab

Twórca projektu: **Damian Reclaf**.

[![CI](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/ci.yml/badge.svg)](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/ci.yml)
[![Docs](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/actions/workflows/documentation.yml/badge.svg)](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/)

Repozytorium dokumentuje i automatyzuje laboratorium Linux / IoT / Embedded Security. Zawiera:

- portal MkDocs;
- skrypty instalacyjne Gentoo (VM i Raspberry Pi 5);
- obraz Yocto z TPM 2.0, measured boot, LUKS i OP-TEE;
- warstwę podpisanych aktualizacji OTA (SWUpdate);
- tożsamość urządzenia (PKI/mTLS na TPM/PKCS#11).

Każdy wynik jest poparty logiem w `evidence/`.

**Portal:** <https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/> · **Dowody:** <https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/>

> **Uwaga o statusie:** obecność skryptu lub konfiguracji nie oznacza zaliczenia zadania. Etapy `IN PROGRESS` wymagają wykonania na docelowym sprzęcie i dołączenia logów. Nie przechowuj w repozytorium haseł, kluczy prywatnych, tokenów ani danych provisioningowych.

## Aktualny stan prac

Statusy: `SUCCESS` · `IN PROGRESS` · `NOT STARTED`. Źródło prawdy: pole `state:` na początku `docs/tasks/NN-*.md` — pasek postępu na portalu liczy się z niego automatycznie.

| Etap | Zakres | Status | Dowód |
|---|---|---|---|
| 01 | Gentoo na VM, własny kernel | ✅ `SUCCESS` | VM: PASS 14 / FAIL 0 · [`evidence/stage-01`](evidence/stage-01/) |
| 02 | Gentoo na Raspberry Pi 5 | ✅ `SUCCESS` | RPi5: PASS 15 / FAIL 0, binhost · [`evidence/stage-02`](evidence/stage-02/) |
| 03 | Peryferia RPi5 | ✅ `SUCCESS` | 10 peryferiów, I2C przełączone przez DT · [`evidence/stage-03`](evidence/stage-03/) |
| 04 | Yocto + measured boot (TPM) + OP-TEE + PKCS#11 | ✅ `SUCCESS` | RPi5 + TPM: PASS 11 / FAIL 0; xtest 0 błędów · [`evidence/stage-04`](evidence/stage-04/) |
| 05 | LUKS2 + TPM sealing | ✅ `SUCCESS` | RPi5: unlock / odmowa / recovery / re-seal · [`evidence/stage-05`](evidence/stage-05/) |
| 06 | Podpisane OTA (SWUpdate, A/B) | ⏳ `IN PROGRESS` | HOST: PASS 10 / FAIL 0; brak testu na sprzęcie |
| 07 | Tożsamość urządzenia i PKI | ⏳ `IN PROGRESS` | HOST (SoftHSM): PASS 16 / FAIL 0; brak `BACKEND=tpm` |
| 08–13 | OP-TEE TA, AWS IoT, sieć, SBOM, CI/CD, i.MX8M | `NOT STARTED` | — |

Najważniejsze informacje: [Dowody](docs/evidence/index.md) · [Weryfikacja](docs/verification/index.md) · [Skrypty](scripts/README.md) · [Mapa ścieżki](docs/roadmap/index.md) · [Architektura](docs/architecture.md).

## Szybki start

### Dokumentacja
Wymagany Python 3.10+ (polecenie `python3`).

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install -r requirements.txt
python3 -m mkdocs serve
```

Budowanie: `python3 -m mkdocs build --strict` (lub `make docs`).

### Testy lokalne i kontrola jakości
Wymagane pakiety (Ubuntu 24.04): `softhsm2 opensc libengine-pkcs11-openssl mosquitto mosquitto-clients shellcheck curl`.

```bash
make lint      # shellcheck wszystkich skryptów
make verify-lint # składnia procedur verification 01–07
make secrets   # brak kluczy prywatnych, tokenów i zaszytych PIN-ów
make test      # podpis OTA, model rollbacku, PKI/mTLS (SoftHSM)
make all       # wszystko + dokumentacja
```

Te same kroki wykonuje CI (`.github/workflows/ci.yml`). Testy używają SoftHSM zamiast TPM — potwierdzają przepływ, nie ochronę sprzętową klucza.

### Etap 01 — Gentoo VM (Ubuntu 24.04 host)
Skrypty znajdują się w `scripts/`.

```bash
chmod +x scripts/gentoo-vm.sh scripts/gentoo-install.sh
./scripts/gentoo-vm.sh deps
./scripts/gentoo-vm.sh iso
./scripts/gentoo-vm.sh create
# w drugim terminalu:
./scripts/gentoo-vm.sh serve
# w oknie VM, uruchomionym z Gentoo minimal ISO jako root:
curl -O http://192.168.122.1:8000/gentoo-install.sh
bash gentoo-install.sh
# po zakończeniu instalacji:
./scripts/gentoo-vm.sh finish
./scripts/gentoo-vm.sh viewer
```

Domyślne parametry VM: 6 GiB RAM, 4 vCPU, dysk 40 GiB. Skrypt instalacyjny domyślnie kasuje `/dev/vda` w VM. Sprawdź `DISK` przed uruchomieniem. Hasło jest pobierane interaktywnie; nie przekazuj go w historii powłoki. Instalacja przebudowuje `@world` i może trwać długo; `SKIP_WORLD=1` pomija ten krok.

### Etap 02/03 — Raspberry Pi 5
`scripts/gentoo-rpi5-flash.sh` przygotowuje kartę microSD z Gentoo ARM64. Uruchamiaj wyłącznie na hoście Linux i po jednoznacznym sprawdzeniu urządzenia blokowego.

```bash
lsblk -o NAME,SIZE,MODEL,TRAN
sudo ./scripts/gentoo-rpi5-flash.sh /dev/sdX
```

**Cała zawartość wskazanego urządzenia zostanie usunięta.** Przed uruchomieniem sprawdź model, rozmiar i ścieżkę. Szczegóły opcji sieci, SSH i binhost opisano w [etapie 02](docs/tasks/02-gentoo-raspberry-pi.md).

### Etapy 04–07 — Yocto, LUKS/TPM, OTA, PKI
Główny skrypt Yocto znajduje się w `scripts/Yocto.sh` i wspiera przede wszystkim etapy 04–05 (Yocto, TPM/TEE/PKCS#11, LUKS/TPM). Etap 06 ma osobną implementację w `implementation/task6-ota/`, a etap 07 w `implementation/task7-pki/`. Skrypt Yocto nie zastępuje tych dwóch implementacji. Zobacz [Bibliotekę skryptów](docs/scripts/index.md), `implementation/README.md` i strony etapów.

### Zbieranie dowodów
Na urządzeniu: `sudo scripts/collect-evidence.sh <01..07>` zapisuje log do `evidence/stage-NN/` (maskuje MAC i numery seryjne). Przejrzyj plik przed commitem.

## Struktura

```text
.
├── docs/                    portal MkDocs
│   ├── tasks/               13 etapów; pole `state:` = źródło prawdy statusu
│   ├── verification/        procedury i kryteria etapów 01–07
│   ├── evidence/            strony „Dowody” (logi wklejane z evidence/) + zrzuty ekranu
│   ├── engineering-notes/   notatki projektowe 01–07 (decyzje, alternatywy, threat model)
│   ├── architecture.md      łańcuch zaufania i status każdej warstwy
│   └── scripts/, roadmap/, stylesheets/, javascripts/, assets/
├── evidence/stage-NN/       surowe logi z VM / RPi5 / QEMU / HOST (bez sekretów)
├── verification/            verify.sh [host|vm|rpi5] dla etapów 01–07 (+ lab-verify w obrazie)
├── scripts/                 Gentoo, Yocto.sh, zbieranie dowodów, kontrole repo
├── implementation/          task6-ota (warstwa Yocto + SWUpdate), task7-pki (CA, mTLS)
├── hooks/stages.py          statusy, pasek postępu, tabele dowodów generowane przy buildzie
├── templates/               szablon notatki projektowej (dla kolejnych etapów)
├── .github/workflows/       ci.yml (lint, sekrety, testy, docs), documentation.yml (GitHub Pages)
├── Makefile                 make docs | lint | verify-lint | secrets | test | all
└── CHANGELOG.md             historia zmian
```

## Bezpieczeństwo repozytorium

- Nie commituj: kluczy prywatnych (`*.key`, `*.pem` z kluczem), katalogów tokenów SoftHSM, plików `user-pin`, obrazów (`*.wic`, `*.img`) ani logów z danymi identyfikującymi. `scripts/check-secrets.sh` i CI to wychwytują.
- `.gitignore` już wyklucza klucze, tokeny, obrazy i katalogi buildów Yocto.
- Klucz podpisujący OTA i klucz CA trzymaj w tokenie sprzętowym (TPM/HSM); klucze developerskie z SoftHSM nie nadają się do produkcji.

## Weryfikacja etapów

`verification/stage-NN/verify.sh [host|vm|rpi5]` (etapy 01–07). W obrazie Yocto skrypty są pod `/usr/share/embedded-lab/verification/`, uruchamiane przez `lab-verify <1-7>`. Procedury i kryteria: [Weryfikacja](docs/verification/index.md).

## Publikacja GitHub Pages

1. Wypchnij repozytorium na gałąź `main` (linki „VIEW ↗” w portalu wskazują na `blob/main/…`).
2. **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. Workflow `.github/workflows/documentation.yml` zbuduje (`mkdocs build --strict`) i opublikuje portal; adres: patrz `site_url` w `mkdocs.yml`.
