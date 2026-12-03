# github-pages/scripts/

Kontrole repozytorium (uruchamia je `make` i CI). Skrypty zadań leżą w folderach zadań:

| Zadanie | Artefakty |
|---|---|
| 01 | `zadanie-01/artefakty/gentoo-vm.sh` (host Ubuntu: KVM/libvirt, ISO, VM), `gentoo-install.sh` (w VM; **kasuje `DISK`**) |
| 02–03 | `zadanie-02/artefakty/gentoo-rpi5-flash.sh` (kopia w `zadanie-03/artefakty/`): karta microSD z Gentoo ARM64 + narzędzia peryferiów; **kasuje urządzenie** |
| 04–05 | `zadanie-04/artefakty/Yocto.sh` (kopia w `zadanie-05/artefakty/`): warstwy `meta-rpi5-*`, profile `rpi5` / `qemu-tpm` / `qemu-optee`, build, QEMU, flash |
| 06 (w toku) | `github-pages/implementation/task6-ota/`: warstwa `meta-rpi5-ota`, narzędzia podpisu i testów |
| 07 (w toku) | `github-pages/implementation/task7-pki/`: mini-CA, enrolment, usługi mTLS, test lokalny |

| Skrypt | Gdzie | Opis |
|---|---|---|
| `check-secrets.sh` | host / CI | blokuje klucze prywatne, tokeny i zaszyte PIN-y |
| `check-verification-ids.sh` | host / CI | ID kontroli w `github-pages/docs/verification/` ⇔ `zadanie-NN/weryfikacja/` (etapy w toku: `github-pages/verification/stage-NN/`) |
| `check-copies.sh` | host / CI | kopie skryptów wspólnych dla dwóch zadań są identyczne |

`make all` uruchamia to samo co CI: shellcheck, kontrole powyżej, testy etapów 06–07 i build portalu (`--strict`). Do `make test` potrzebne są (Ubuntu 24.04): `softhsm2 opensc libengine-pkcs11-openssl mosquitto mosquitto-clients shellcheck`.
