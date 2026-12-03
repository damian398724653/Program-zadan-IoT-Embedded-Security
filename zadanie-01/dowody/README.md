# Dowody · zadanie 01 · Gentoo na VM

Kryteria: **C1** własny kernel · **C2** profil i USE · **C3** notatka source-based vs binarne ([notatka](../notatka.md))

| Plik | Kryt. | Co to jest |
|---|---|---|
| `vm-glowny-211734.log` | C1 C2 | **główny dowód:** `verify.sh vm`, PASS 14 / FAIL 0 |
| `snapshot-vm.log` | C2 | `uname -a`, profil, `make.conf`, UEFI |
| `CRITERIA-vm.md` | C1–C3 | kryteria → kontrole → pliki |

Końcówka nazwy logu przebiegu to czas z oryginalnej nazwy `verify-<poziom>-<data>-<czas>.log`, do której odwołuje się `CRITERIA-*.md` i treść logów. Ostrzeżenie `sed` na początku i nieudany `scp` na końcu logu nie wpływają na wynik.

Portal: [Dowody · etap 01](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-01/)
