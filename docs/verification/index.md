# Weryfikacja etapów 01–07

Jedna strona, jedna zasada: **etap jest zaliczony dopiero wtedy, gdy każde kryterium z programu ma dowód** i da się je pokazać na żywo w 30 minut. Ta sekcja mówi *jak* to sprawdzić i *co zapisać*.

Kryteria pochodzą z dokumentu *Program zadań – IoT / Embedded Security* (wersja robocza, październik 2026).

## Stan weryfikacji

| Etap | Status | Najważniejszy dowód |
|---|---|---|
| [01 · Gentoo VM](stage-01.md) | <span class="lab-badge lab-badge--success">SUCCESS</span> | VM: PASS 14 / FAIL 0, własny kernel z EFI stub · [logi](../evidence/stage-01.md) |
| [02 · Gentoo RPi5](stage-02.md) | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5: PASS 15 / FAIL 0, binhost, SSH kluczem · [logi](../evidence/stage-02.md) |
| [03 · Peryferia](stage-03.md) | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5: 10 peryferiów, I2C przełączone przez DT · [logi](../evidence/stage-03.md) |
| [04 · Yocto + TPM + TEE](stage-04.md) | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5: PASS 11 / FAIL 0, PKCS#11 na TPM, xtest 0 błędów · [logi](../evidence/stage-04.md) |
| [05 · LUKS + TPM](stage-05.md) | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5: unlock / odmowa / recovery / re-seal · [logi](../evidence/stage-05.md) |
| [06 · Signed OTA](stage-06.md) | <span class="lab-badge lab-badge--in-progress">IN PROGRESS</span> | HOST: PASS 10 / FAIL 0 · [logi](../evidence/stage-06.md) |
| [07 · Tożsamość i PKI](stage-07.md) | <span class="lab-badge lab-badge--in-progress">IN PROGRESS</span> | HOST (SoftHSM): PASS 16 / FAIL 0 · [logi](../evidence/stage-07.md) |

## Kolejność: HOST → VM → RPi5

Testy idą od najtańszych do najdroższych. Błąd łapiemy tam, gdzie naprawa kosztuje najmniej, i **nie dajemy poziomu, który nic nie dowodzi** (np. VM dla peryferiów RPi5).

| Etap | HOST (Ubuntu 24.04) | VM / QEMU | RPi5 |
|---|:---:|:---:|:---:|
| [01 · Gentoo VM](stage-01.md) | statyka + obserwacja VM | **tu zdajesz** | — |
| [02 · Gentoo RPi5](stage-02.md) | zdalny SSH + statyka | — | **tu zdajesz** |
| [03 · Peryferia](stage-03.md) | analiza raportu | — | **tu zdajesz** |
| [04 · Yocto + TPM + TEE](stage-04.md) | warstwy, build | QEMU ARM64 + swtpm (PCR 0–7, OP-TEE) | TPM fizyczny |
| [05 · LUKS + TPM](stage-05.md) | **swtpm: logika PCR/seal/update** | LUKS na obrazie QEMU | LUKS na nośniku testowym |
| [06 · Signed OTA](stage-06.md) | model + podpisy + anti-rollback | A/B, negatywy, power-loss (kill QEMU) | A/B + watchdog + TPM NV |
| [07 · Tożsamość i PKI](stage-07.md) | **pełny przepływ na SoftHSM** | swtpm + tpm2-pkcs11 | klucz w fizycznym TPM |

„—" znaczy: ten poziom nie jest sensowny dla etapu, więc go nie ma (uzasadnienie jest na stronie etapu).

## Jak uruchamiać

```bash
bash verification/stage-NN/verify.sh [host|vm|rpi5]     # poziom wykrywany automatycznie, wymusisz go argumentem
```

Każdy skrypt wypisuje kontrole z **identyfikatorami** `S<etap>-<poziom><nr>`, np. `S05-H7`. Poziom: **H** = host, **V** = VM, **R** = RPi5. Te same ID są w tabelach na stronach etapów, więc na demonstracji mówisz „S05-H7" i wszyscy wiedzą, o który dowód chodzi. Log trafia do `evidence/stage-NN/verify-<poziom>-<czas>.log`.

Wynik każdej kontroli: `PASS`, `FAIL`, `WARN`, `MANUAL` (wymaga człowieka i zapisania dowodu) lub `SKIP`. Etap jest zamknięty dopiero, gdy nie ma `FAIL`, `WARN` ani `MANUAL` bez dowodu.

## Tryb prowadzony i zgrywanie dowodów (Dla Developerów)

`--guided` zamienia kroki ręczne w pytania: skrypt dopytuje o dane (adres SSH, PIN-y, ścieżki `.swu`), prosi o potwierdzenie `t/N` przed każdą zmianą i sam zapisuje dowody. Kroki destrukcyjne (`luks-tpm-provision`) wymagają dodatkowo własnego potwierdzenia; PIN-y nie trafiają do logu.

| Gdzie | Polecenie |
|---|---|
| Etapy 01–03, 06 (repo) | `bash verification/stage-NN/verify.sh <poziom> --guided` |
| Etapy 04–05, 07 na RPi5 (obraz) | `lab-verify <N> --guided` |

Po każdym uruchomieniu skrypt tworzy **`CRITERIA-<poziom>.md`**: tabelę kryteriów programu z wynikiem kontroli i plikami dowodowymi do każdego z nich, i proponuje (t/N) zgranie dowodów na PC przez `scp` (pyta o `użytkownik@ip` PC i katalog docelowy). Zgrywanie bez uruchamiania testów: `lab-verify --export`. Z PC, znając adres urządzenia: `scripts/pull-evidence.sh <ip>`. `--no-export` wyłącza propozycję.

Dwa polecenia na skróty:

| Polecenie | Co robi |
|---|---|
| `lab-verify status` / `bash verification/status.sh` | tabela kryteriów ze wszystkich dotychczasowych przebiegów (✅ / ⏳ / ❌) i lista „co dalej” z gotowym poleceniem |
| `lab-verify all [--guided]` / `bash verification/run-all.sh <poziom> [--guided]` | kolejne etapy jednym poleceniem, na końcu stan i **jedno** zgranie dowodów |

Kroki, które wymagają człowieka (ustne uzasadnienie, demo, okablowanie), zostają `MANUAL`; tryb prowadzony zbiera do nich tylko dowody pomocnicze.

## Dobór poziomów

**Symulacja (HOST / VM) służy tylko do akcji niebezpiecznych** — takich, które mogą zepsuć RPi5 (zmiana kernela i `cmdline.txt`, re-seal, odcięcie zasilania, `luksFormat`). Wszystko inne sprawdzasz od razu na RPi5. Skrypty na RPi5 domyślnie nic nie kasują: czytają stan, a negatywy robią bez ruszania `/boot` i partycji. Każda strona etapu ma na górze **Plan testów** z uzasadnieniem.

## Weryfikacja na urządzeniu (obraz Yocto)

Skrypty z `verification/` są częścią obrazu (receptura `lab-verification`, generowana przez `scripts/Yocto.sh`, dodana do `IMAGE_INSTALL`). Po wgraniu obrazu na RPi5 (lub starcie w QEMU) nic nie kopiujesz.

```bash
ssh root@<ip-rpi5>
lab-verify 5               # poziom wykrywany automatycznie (rpi5 / vm)
lab-verify 6 rpi5          # wymuszony poziom
lab-verify                 # bez argumentów: lista etapów
```

Dotyczy etapów 04–07 (obraz Yocto). Etapy 01–03 to Gentoo — ich `verify.sh` uruchamiasz z repo na VM/RPi5 z Gentoo. Jeśli `lab-verify` nie istnieje, obraz zbudowano starszym `Yocto.sh`: wygeneruj warstwy ponownie i przebuduj obraz.

## Wspólne reguły dowodów

1. **Dowód = plik w `evidence/stage-NN/`**: log polecenia, zrzut konsoli, nagranie. „Działało" bez pliku się nie liczy.
2. **Przed commitem przejrzyj logi** (adresy IP, nazwy hostów, PIN-y). Kolektor `scripts/collect-evidence.sh` redaguje typowe sekrety, ale nie zastępuje przeglądu.
3. **Notatka projektowa w `docs/engineering-notes/stage-NN.md`** jest warunkiem zakończenia etapu: decyzje, rozważone alternatywy, mini threat-model w 3 zdaniach. *Etap bez notatki = etap niezakończony.*
4. **Odbiór = 30 min demonstracji + 2–3 pytania „dlaczego tak"**. Jakość dokumentacji liczy się na równi z działaniem. Każda strona etapu ma gotowy scenariusz demo i pytania.
5. Testy negatywne (odmowa po manipulacji) są ważniejsze od pozytywnych: dowodzą, że zabezpieczenie w ogóle coś robi.

## Strony etapów

[01](stage-01.md) · [02](stage-02.md) · [03](stage-03.md) · [04](stage-04.md) · [05](stage-05.md) · [06](stage-06.md) · [07](stage-07.md)

Etapy 08–13 nie mają jeszcze procedur weryfikacji; ich kryteria są na stronach zadań.
