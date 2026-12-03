---
stage: 4
level: CORE
group: Rdzeń
state: success
---
# 04 · Yocto + secure boot (TPM) + TEE + PKCS#11

!!! success "SUCCESS · RPi5 + TPM: PASS 11 / FAIL 0 · OP-TEE xtest (QEMU ARMv8): 0 błędów · [dowody](../evidence/stage-04.md)"

**Repo:** [`zadanie-04/`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/zadanie-04) · [`artefakty/Yocto.sh`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/artefakty/Yocto.sh) · [`github-pages/implementation/README.md`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/github-pages/implementation/README.md)  
**Strony:** [Weryfikacja](../verification/stage-04.md) · [Dowody](../evidence/stage-04.md) · [Notatka](../engineering-notes/stage-04.md)

## Jak to działa

- Yocto `scarthgap`, kernel `linux-raspberrypi` 6.6, maszyna `raspberrypi5`, host Ubuntu 24.04. TPM: LetsTrust Infineon SLB9672 na SPI.
- `zadanie-04/artefakty/Yocto.sh` z profilami `rpi5`, `qemu-tpm` i `qemu-optee` generuje warstwy, buduje obraz, uruchamia QEMU i nagrywa kartę. W obrazie jest polecenie `lab-verify`.
- `measured-boot.service` mierzy rozruch do PCR, a `pcr-map` pokazuje, które zdarzenie zmieniło który PCR.

!!! warning "Zakres: pomiar z userspace, bez secure boot"
    Firmware RPi5 nie zapisuje pomiarów do TPM (PCR przed pomiarem = 0, S04-R7). Pliki z `/boot` mierzy usługa po starcie systemu, więc to nie jest pełny measured boot z korzeniem zaufania w firmware. Secure boot (blokowanie niepodpisanego kodu) nie jest włączony: PCR7 zawiera deklarację `secure boot state: disabled`. Nazwa etapu pochodzi z programu zadań.

```text
# NA PC: build-rpi5/conf/local.conf (konfiguracja builda Yocto)
RPI_KERNEL_DEVICETREE_OVERLAYS:append = " overlays/bcm2712d0.dtbo overlays/tpm-slb9670.dtbo"
# NA RPI5: /boot/config.txt (kolejność ma znaczenie)
dtoverlay=bcm2712d0
dtoverlay=tpm-slb9670
```

Uwagi wdrożeniowe:

- Pierwszy moduł TPM był uszkodzony (`tpm_tis_spi … -110`, brak `/dev/tpm0`). Problem usunęła wymiana modułu.
- Po zmianie DT trzeba odciąć zasilanie na 10–15 s, bo sam `reboot` nie resetuje TPM.
- `tpm2_ptool` potrzebuje w obrazie `python3-tpm2-pytss`.

## Kryteria ukończenia

- [x] Warstwy są rozdzielone (`meta-rpi5-bsp` / `-distro` / `-apps`, generuje je `zadanie-04/artefakty/Yocto.sh`); obraz działa na RPi5 i w QEMU ARMv8 (profil `qemu-optee`).
- [ ] Log powtarzalnego builda (porównanie manifestów) i startu obrazu `qemu-tpm` w QEMU ARM64 (`verify.sh host` i `vm` dla etapu 04). **Brak w repo.**
- [x] Pomiar rozruchu (z userspace) rejestruje PCR 0–7: S04-R6 … R9 PASS, powtarzalność w 3 zimnych startach ([pcr-snapshots.txt](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/pcr-snapshots.txt)).
- [x] tpm2-tools i tpm2-pkcs11 generują klucz i podpisują: S04-R11 PASS ([pkcs11-tpm.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/pkcs11-tpm.log)).
- [x] OP-TEE w QEMU ARMv8: `xtest` 0 błędów ([xtest.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/xtest.log)), PKCS#11 TA przez OpenSC ([pkcs11-optee.log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/dowody/pkcs11-optee.log)).
- [x] Notatka wyjaśnia różnice i role TPM oraz TEE. Zobacz [notatkę 04](../engineering-notes/stage-04.md).

<!-- stage-evidence -->

