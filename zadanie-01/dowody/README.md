# Dowody · zadanie 01 · Gentoo na VM

| Plik | Co to jest |
|---|---|
| `verify-vm-20261201-211734.log` | **główny dowód:** przebieg `verify.sh vm` w gościu Gentoo, PASS 14 / FAIL 0 (własny kernel, UEFI, profil, USE, OpenRC, sieć) |
| `snapshot-vm.log` | zrzut systemu (S01-V15): `uname -a`, wersja Gentoo, profil, `make.conf`, UEFI |
| `CRITERIA-vm.md` | kryteria C1–C3 → kontrole → pliki, wygenerowane z przebiegu `211734` |

Na początku logu VM jest ostrzeżenie `sed` (skrypt uruchomiony poza katalogiem repo), a na końcu nieudana próba zgrania dowodów przez `scp`. Nie wpływa to na wynik kontroli.

Portal: [Dowody · etap 01](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-01/)
