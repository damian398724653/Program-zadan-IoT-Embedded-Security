# Evidence · etap 01 · Gentoo VM: SUCCESS

| Plik | Co dowodzi |
|---|---|
| `verify-vm-20261201-211734.log` | przebieg VM: PASS 14 / FAIL 0 (własny kernel, UEFI, profil, USE, OpenRC, sieć) |
| `CRITERIA-vm.md` | kryteria C1–C3 → kontrole → pliki |
| `snapshot-vm.log` | S01-V15: `uname -a`, profil, `make.conf`, UEFI |

Na końcu logu VM jest nieudana próba zgrania dowodów przez `scp` (`Permission denied`), a na początku ostrzeżenie `sed`, bo skrypt uruchomiono poza katalogiem repo. Nie wpływa to na wynik kontroli. Poziom HOST (S01-H1 … H9) nie był uruchomiony.

Portal: [Dowody · etap 01](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-01/)
