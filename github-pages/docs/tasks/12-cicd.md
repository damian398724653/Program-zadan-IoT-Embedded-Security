---
stage: 12
level: PRODUCTION
group: Produkcja
state: not-started
---
# 12 · CI/CD

**Repo:** [`.github/workflows/ci.yml`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/.github/workflows/ci.yml) · [`.github/workflows/documentation.yml`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/.github/workflows/documentation.yml)

## Objectives

- Pipeline w GitHub Actions lub Azure DevOps.
- Budowanie Yocto z cache/sstate.
- Testy smoke w QEMU.
- Podpisywanie (klucze poza repo i poza agentem) i publikacja OTA.

## Kryteria ukończenia

- [ ] Pipeline (commit → obraz → test → podpis → OTA) buduje Yocto z cache/sstate (build nie trwa wieczności) i wykonuje smoke-test w QEMU.
- [ ] Klucze podpisujące **nie leżą w repozytorium ani na agencie** budującym (podpis przez zaufany krok/HSM/KMS lub oddzielny, chroniony runner).
- [ ] Artefakt OTA jest podpisany i publikowany; zmiana w warstwie automatycznie daje nową, podpisaną wersję możliwą do wdrożenia przez zad. 6/9.
- [ ] Zmiana warstwy automatycznie prowadzi do podpisanej wersji wdrażalnej, z wykorzystaniem etapów 06 i 09.

<!-- stage-evidence -->

