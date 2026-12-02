# scripts/

| Skrypt | Gdzie | Etap | Opis |
|---|---|---|---|
| `gentoo-vm.sh` | host Ubuntu | 01 | KVM/libvirt, ISO, tworzenie VM, serwer HTTP dla instalatora |
| `gentoo-install.sh` | w VM (z ISO) | 01 | partycje, Stage 3 (GPG), Portage, kernel EFI stub; **kasuje `DISK`** |
| `gentoo-rpi5-flash.sh` | host Linux | 02–03 | karta microSD z Gentoo ARM64 + `peripherals-test.sh`, `periph-toggle.sh`; **kasuje urządzenie** |
| `Yocto.sh` | host Ubuntu | 04–05 | warstwy `meta-rpi5-*`, profile `rpi5` / `qemu-tpm` / `qemu-optee`, build, QEMU, flash |
| `check-secrets.sh` | host / CI | — | blokuje klucze prywatne, tokeny i zaszyte PIN-y |
| `check-verification-ids.sh` | host / CI | — | ID kontroli w `docs/verification/` ⇔ `verification/` |
