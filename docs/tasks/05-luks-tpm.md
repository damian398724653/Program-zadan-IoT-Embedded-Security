---
stage: 5
level: CORE
group: Rdzeń
state: success
---
# 05 · LUKS + TPM sealing

!!! success "Etap zaliczony · SUCCESS"
    Partycja `/data` jest zaszyfrowana LUKS2 (`aes-xts-plain64`, 512 bit). Klucz jest zapieczętowany w fizycznym TPM pod polityką **PCR 0,1,4,5,7**.

    - **Pozytyw:** `UNLOCKED(current)` bez hasła.
    - **Negatyw:** zmiana pomiaru PCR5 daje `LOCKED`.
    - **Recovery:** odblokowanie passphrase.
    - **Aktualizacja:** polityka `next` z przewidywanymi PCR (wszystkie `ZGODNE`).
    - **Licznik DA:** 0.

    RPi5: PASS 12 / FAIL 0; kroki ręczne mają osobne logi. Pełny scenariusz z nowym kernelem: HOST (swtpm) PASS 16 / FAIL 0.
    Logi: [Dowody · etap 05](../evidence/stage-05.md).

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 05</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">scripts/Yocto.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/Yocto.sh" target="_blank" rel="noopener">Yocto.sh – LUKS/TPM provisioning i resealing ↗</a></li>
    </ul>
  </div>
</div>

## Objectives

- Konfiguracja dm-crypt i LUKS.
- Powiązanie klucza z TPM i polityką PCR.
- Procedura aktualizacji i odzyskiwania dostępu.

## Implementation

Profil `rpi5` skryptu `Yocto.sh`, zweryfikowany na fizycznym RPi5 z TPM:

- Partycja danych jest szyfrowana LUKS2; klucz zapieczętowany w TPM pod polityką PCR 0, 1, 4, 5, 7 (`luks-tpm-provision`), z passphrase odzyskiwania w osobnym slocie.
- RPi5 nie mierzy rozruchu we własnym firmware, więc `measured-boot.service` rozszerza PCR z userspace (kernel → PCR4, `cmdline.txt` → PCR5, `config.txt`/overlay → PCR1).
- Test odmowy: zmiana pomiaru PCR5 daje `LOCKED`; odzyskanie dostępu przez passphrase.
- Aktualizacja z re-sealingiem: `luks-tpm-update` przygotowuje politykę `next`, po restarcie odblokowanie idzie przez `next`.
- Licznik DA TPM jest sprawdzany przed i po testach negatywnych.

Uwaga projektowa: slot A/B i `kernel command line` z etapu 06 zmieniają PCR — polityka musi to uwzględniać (PCR niezależne od slotu albo re-sealing po aktualizacji).

## Kryteria ukończenia

Procedura i dowody: [Weryfikacja etapu 05](../verification/stage-05.md).

- [x] Automatyczne odblokowanie działa wyłącznie przy niezmienionym łańcuchu bootowania: S05-R7/R8, [positive.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/positive.log), S05-H4 … H6.
- [x] Modyfikacja stanu powoduje odmowę; recovery przez passphrase działa: S05-R13 PASS, [negative-cmdline.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/negative-cmdline.log), [recovery.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/recovery.log), S05-H7 … H10.
- [x] Procedura aktualizacji obejmuje re-sealing pod nowe PCR: [update.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/update.log), odmowa z niezaufanego stanu w [update-refused-untrusted.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-05/update-refused-untrusted.log), S05-H11 … H15.

<!-- stage-evidence -->

## Notatka projektowa

[Notatka projektowa — etap 05](../engineering-notes/stage-05.md) — wymagana do odbioru etapu.
