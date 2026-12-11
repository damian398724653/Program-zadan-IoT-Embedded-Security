---
stage: 12
level: PRODUCTION
group: Produkcja
state: not-started
---
# 12 · CI/CD

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 12</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">.github/workflows/ci.yml</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/.github/workflows/ci.yml" target="_blank" rel="noopener">Workflow CI ↗</a></li>
      <li><span class="lab-source-panel__path">.github/workflows/documentation.yml</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/.github/workflows/documentation.yml" target="_blank" rel="noopener">Workflow publikacji dokumentacji ↗</a></li>
    </ul>
  </div>
</div>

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

[Notatka projektowa](../engineering-notes/stage-12.md)
