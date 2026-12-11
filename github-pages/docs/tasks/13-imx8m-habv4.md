---
stage: 13
level: INDUSTRIAL
group: Sprzęt przemysłowy
state: not-started
---
# 13 · Final hardware: NXP i.MX8M + HABv4

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 13</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
    </ul>
  </div>
</div>

!!! danger "Fusing SRK jest NIEODWRACALNY"
    Pracuj w trybie **open configuration** aż do pełnej pewności. Tryb **closed** (zapalenie `SEC_CONFIG`) wyłącznie na płytce przeznaczonej na stratę i po review. Przed fusingiem sprawdź, że HAB events są puste na obrazie podpisanym tymi samymi kluczami.

## Objectives

- Konfiguracja HABv4 i SRK.
- CSF oraz podpisany SPL/U-Boot.
- Verified boot w U-Boot z podpisanym FIT (kernel + DTB + initramfs).
- Migracja elementów bezpieczeństwa z Raspberry Pi na i.MX8M.

## Kryteria ukończenia

- [ ] HABv4: wygenerowane SRK, hash w eFuses **w trybie open configuration**, CSF, podpisany SPL/U-Boot; urządzenie raportuje poprawny łańcuch (HAB events puste).
- [ ] U-Boot verified boot: podpisany FIT (kernel + DTB + initramfs); podmieniony komponent = odmowa bootu.
- [ ] Całość z zadań 5–12 **przeniesiona** z RPi na i.MX8M; notatka: różnice RPi vs NXP (czego RPi nie uczy).

<!-- stage-evidence -->

[Notatka projektowa](../engineering-notes/stage-13.md)
