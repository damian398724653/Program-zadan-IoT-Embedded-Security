---
stage: 5
level: CORE
group: Rdzeń
state: success
---
# 05 · LUKS + TPM sealing

!!! success "SUCCESS · RPi5 + TPM: PASS 12 / FAIL 0 · HOST (swtpm): PASS 16 / FAIL 0 · [dowody](../evidence/stage-05.md)"

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 05</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">zadanie-05/artefakty/Yocto.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-05/artefakty/Yocto.sh" target="_blank" rel="noopener">Yocto.sh – LUKS/TPM provisioning i resealing ↗</a></li>
    </ul>
  </div>
</div>

## Jak to działa

| Polecenie | Co robi |
|---|---|
| `luks-tpm-provision` | jednorazowo: LUKS2 na partycji danych, klucz w TPM pod PCR 0,1,4,5,7, passphrase recovery (**kasuje partycję**) |
| `luks-tpm-unlock` | przy starcie: odblokowuje `/data` albo zgłasza `LOCKED` |
| `luks-tpm-recover` | odblokowanie passphrase |
| `luks-tpm-update prepare` | przed aktualizacją: re-seal pod przewidywane PCR (slot `next`) |
| `luks-tpm-reseal --now` | re-seal po zweryfikowanej, zamierzonej zmianie |

Wszystko dostarcza `zadanie-05/artefakty/Yocto.sh` (profil `rpi5`). Pomiar robi `measured-boot.service` z etapu 04.

## Kryteria ukończenia

Procedura: [Weryfikacja etapu 05](../verification/stage-05.md).

- [x] Automatyczne odblokowanie działa wyłącznie przy niezmienionych plikach rozruchowych z `/boot` (granice modelu: [notatka 05](../engineering-notes/stage-05.md#mini-threat-model-3-zdania)): S05-R7/R8, [positive.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-05/dowody/positive.log), S05-H4 … H6.
- [x] Modyfikacja stanu powoduje odmowę; recovery przez passphrase działa: S05-R13 PASS, [negative-cmdline.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-05/dowody/negative-cmdline.log), [recovery.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-05/dowody/recovery.log), S05-H7 … H10.
- [x] Procedura aktualizacji obejmuje re-sealing pod nowe PCR: [update.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-05/dowody/update.log), odmowa z niezaufanego stanu w [update-refused-untrusted.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-05/dowody/update-refused-untrusted.log), S05-H11 … H15.

<!-- stage-evidence -->

[Notatka projektowa](../engineering-notes/stage-05.md)
