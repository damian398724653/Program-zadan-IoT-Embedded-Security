---
stage: 8
level: SENIOR
group: Rdzeń
state: not-started
---
# 08 · OP-TEE deeper / own Trusted Application

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 08</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">zadanie-04/artefakty/Yocto.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/artefakty/Yocto.sh" target="_blank" rel="noopener">Profil QEMU OP-TEE w Yocto.sh ↗</a></li>
      <li><span class="lab-source-panel__path">github-pages/docs/tasks/08-optee-trusted-app.md</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/github-pages/docs/tasks/08-optee-trusted-app.md" target="_blank" rel="noopener">Opis etapu ↗</a></li>
    </ul>
  </div>
</div>

## Objectives

- Zbudowanie OP-TEE i uruchomienie hello-world TA.
- Wywołania TA ze świata normalnego.
- Operacje kryptograficzne z kluczem przechowywanym w secure world.

## Kryteria ukończenia

- [ ] TA jest zbudowana i wywoływana z normal world.
- [ ] Klucz pozostaje w TEE.
- [ ] Udokumentowano przepływ BL31 → BL32 → U-Boot → Linux.
- [ ] Notatka opisuje model zaufania, ograniczenia i typowe błędy.

<!-- stage-evidence -->

[Notatka projektowa](../engineering-notes/stage-08.md)
