---
stage: 4
level: CORE
group: Rdzeń
state: success
---
# 04 · Yocto + secure boot (TPM) + TEE + PKCS#11

!!! success "Etap zaliczony · SUCCESS"
    Własny obraz Yocto (warstwy BSP / distro / apps) działa na RPi5 z fizycznym TPM Infineon SLB9672.

    - **Measured boot:** PCR 0–7 są rozszerzane przez `measured-boot.service`. Mapa PCR jest udokumentowana, a wartości są identyczne w **3 startach po odcięciu zasilania**.
    - **PKCS#11 na TPM:** klucz RSA-2048 jest generowany w TPM (`never extractable`), podpis przez PKCS#11 przechodzi weryfikację OpenSSL (`Verified OK`).
    - **OP-TEE:** w QEMU ARMv8 `xtest` daje **136 przypadków / 32263 podtesty / 0 błędów**, a token PKCS#11 TA działa przez OpenSC.
    - **RPi5:** PASS 11 / FAIL 0. Jedyny WARN (S04-R13) dotyczy braku portu OP-TEE na RPi5; program dopuszcza zaliczenie przez QEMU ARMv8.

    Logi: [Dowody · etap 04](../evidence/stage-04.md).

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 04</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">scripts/Yocto.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/Yocto.sh" target="_blank" rel="noopener">Główny skrypt Yocto ↗</a></li>
      <li><span class="lab-source-panel__path">implementation/README.md</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/implementation/README.md" target="_blank" rel="noopener">Opis implementacji ↗</a></li>
    </ul>
  </div>
</div>

## Objectives

- Własny obraz Yocto oraz własna warstwa meta-*.
- Rozdzielenie BSP, distro i warstwy aplikacyjnej.
- Measured boot z TPM; OP-TEE; PKCS#11 dla TPM i TEE.
- LetsTrust TPM Infineon Optiga SLB9672 (SPI) — używany moduł; działa z overlayem `tpm-slb9670` (kompatybilna konfiguracja).

## Requirements

- Host budujący: Ubuntu 24.04 LTS. Yocto: `scarthgap`, kernel `linux-raspberrypi` 6.6.x, maszyna `raspberrypi5`.
- RPi5 + moduł TPM SLB9672 na złączu SPI (piny 17–26 wg producenta), dostęp przez SSH.
- Cel: `/dev/tpm0` i `/dev/tpmrm0` widoczne w obrazie.

## Architecture & Design

Warstwy: `meta-rpi5-bsp` (maszyna, kernel, overlaye), `meta-rpi5-distro` (polityki, dystrybucja), `meta-rpi5-apps` (obraz, narzędzia TPM, PKCS#11). Profile skryptu budującego: `rpi5`, `qemu-tpm`, `qemu-optee`.

## Implementation

Zrealizowane (wg dziennika prac):

- Build obrazu z własnych warstw przez `Yocto.sh` (profil `rpi5`) — obraz bootuje, logowanie działa, sieć statyczna przez systemd-networkd.
- TPM wykryty i działający: `tpm2_getrandom` i `tpm2_pcrread` zwracają poprawne wyniki. Wcześniejszy błąd `tpm_tis_spi ... -110` (brak `/dev/tpm0`) wynikał z uszkodzonego modułu; po wymianie (21.11.2026) urządzenie działa.
- Konfiguracja DT: `RPI_KERNEL_DEVICETREE_OVERLAYS` musi jawnie zawierać `overlays/bcm2712d0.dtbo` i `overlays/tpm-slb9670.dtbo`; w `config.txt` `dtoverlay=bcm2712d0` musi poprzedzać `dtoverlay=tpm-slb9670`. Wariant `tpm-slb9670-10mhz` nie jest budowany przez kernel 6.6.63.

Rozwiązane problemy:

- `tpm2_ptool`: do obrazu dodano `tpm2-pkcs11-tools` oraz `python3-tpm2-pytss` i zależności Pythona. S04-R10 PASS.
- Measured boot: firmware RPi5 nie mierzy rozruchu (S04-R7: baseline PCR = 0). Pomiar wykonuje `measured-boot.service` w userspace. Mapa PCR 0–7 jest generowana przez `pcr-map` (S04-R9).
- OP-TEE: warstwę `meta-xt-rpi5` odrzucono (wymaga stosu Xen/Zephyr/DomD). OP-TEE i PKCS#11 TA zweryfikowano w QEMU ARMv8 (profil `qemu-optee`).

Skrypt `scripts/Yocto.sh` obsługuje etap 04 i mechanizmy etapu 05; opis profili: [Skrypty](../scripts/index.md).

## Configuration

```text
# local.conf (fragment)
RPI_KERNEL_DEVICETREE_OVERLAYS:append = " overlays/bcm2712d0.dtbo overlays/tpm-slb9670.dtbo"

# config.txt na urządzeniu (kolejność ma znaczenie)
dtoverlay=bcm2712d0
dtoverlay=tpm-slb9670
```

## Zasilanie po zmianie DT

Po zmianach w `config.txt`/DT odetnij zasilanie na 10–15 s — zwykły reboot nie resetuje linii 3,3 V ani układu TPM.

## Kryteria ukończenia

Procedura i dowody: [Weryfikacja etapu 04](../verification/stage-04.md).

- [x] Warstwy są rozdzielone (`meta-rpi5-bsp` / `-distro` / `-apps`); obraz działa na RPi5 i w QEMU ARMv8 (profil `qemu-optee`).
- [x] Measured boot rejestruje PCR 0–7: S04-R6 … R9 PASS, powtarzalność w 3 zimnych startach ([pcr-snapshots.txt](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-04/pcr-snapshots.txt)).
- [x] tpm2-tools i tpm2-pkcs11 generują klucz i podpisują: S04-R11 PASS ([pkcs11-tpm.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-04/pkcs11-tpm.log)).
- [x] OP-TEE w QEMU ARMv8: `xtest` 0 błędów ([xtest.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-04/xtest.log)), PKCS#11 TA przez OpenSC ([pkcs11-optee.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/evidence/stage-04/pkcs11-optee.log)).
- [x] Notatka wyjaśnia różnice i role TPM oraz TEE. Zobacz [notatkę 04](../engineering-notes/stage-04.md).

<!-- stage-evidence -->

## Notatka projektowa

[Notatka projektowa — etap 04](../engineering-notes/stage-04.md) — wymagana do odbioru etapu.
