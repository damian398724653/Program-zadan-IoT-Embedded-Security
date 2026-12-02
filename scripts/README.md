# scripts/

Narzędzia uruchamiane z katalogu głównego repozytorium. Pełny opis z profilami i skutkami ubocznymi: strona **Skrypty** w portalu (`docs/scripts/index.md`).

| Skrypt | Gdzie | Etap | Opis |
|---|---|---|---|
| `gentoo-vm.sh` | host Ubuntu | 01 | zależności KVM/libvirt, ISO, tworzenie VM, serwer HTTP, konsola |
| `gentoo-install.sh` | wewnątrz VM (ISO) | 01 | partycjonowanie, Stage 3 (GPG), Portage, kernel EFI stub; **kasuje `DISK`** |
| `gentoo-rpi5-flash.sh` | host Linux | 02–03 | karta microSD z Gentoo ARM64; **kasuje wskazane urządzenie** |
| `Yocto.sh` | host Ubuntu | 04–05 (+08) | warstwy `meta-rpi5-*`, profile `rpi5` / `qemu-tpm` / `qemu-optee`, build, QEMU, flash, `lab-verify` w obrazie |
| `collect-evidence.sh` | VM / RPi5 | 01–07 | diagnostyczny zbiór logów (maskuje MAC i numery seryjne) |
| `pull-evidence.sh` | PC | 04–07 | zgrywa `/data/evidence` z urządzenia przez `scp` |
| `check-secrets.sh` | host / CI | — | blokuje klucze prywatne, tokeny, zaszyte PIN-y |
| `check-verification-ids.sh` | host / CI | — | spójność ID `Sxx-*` między `docs/verification/` a `verification/` |

Implementacje etapów 06 i 07 leżą w `implementation/`, procedury weryfikacji w `verification/`.
