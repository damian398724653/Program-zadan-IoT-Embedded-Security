# Dowody · zadanie 01 · Gentoo na VM

Kryteria: **C1** własny kernel · **C2** profil i USE · **C3** notatka source-based vs binarne ([notatka](../notatka.md))

| Plik | Kryt. | Co to jest |
|---|---|---|
| `verify-vm-20261201-211734.log` | C1 C2 | **główny dowód:** `verify.sh vm`, PASS 14 / FAIL 0 |
| `snapshot-vm.log` | C2 | `uname -a`, profil, `make.conf`, UEFI |
| `CRITERIA-vm.md` | C1–C3 | kryteria → kontrole → pliki |

Ostrzeżenie `sed` na początku i nieudany `scp` na końcu logu nie wpływają na wynik.

Portal: [Dowody · etap 01](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-01/)
