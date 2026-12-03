# Weryfikacja etapów 01–07

Etap jest zaliczony, gdy każde kryterium z programu ma dowód (log w `zadanie-NN/dowody/`) i da się je pokazać na żywo.

## Zamysł

Weryfikacja odpowiada na jedno pytanie: czy kryterium z programu jest spełnione i czy można to udowodnić. Przyjęte zasady:

1. **Kryterium → kontrola → dowód.** Każde kryterium programu ma przypisane kontrole z identyfikatorami, a każda kontrola zostawia ślad w logu. Po przebiegu skrypt sam tworzy `CRITERIA-<poziom>.md`, czyli mapę kryteriów, kontroli i plików dowodowych.
2. **Sprawdzanie stanu zamiast deklaracji.** Kontrola bada rzeczywisty stan systemu, np. czy plik uruchamiany przez UEFI jest identyczny z własnym jądrem albo czy TPM odmawia klucza po zmianie PCR. Nie wystarcza stwierdzenie, że coś zostało zrobione.
3. **Od najtańszego poziomu do sprzętu.** HOST (PC) → VM/QEMU → RPi5. Błąd wychodzi tam, gdzie jego naprawa kosztuje najmniej.
4. **Bezpieczeństwo sprzętu.** Na RPi5 skrypty tylko czytają stan. Operacje ryzykowne (zmiana jądra lub `cmdline.txt`, formatowanie, odcięcie zasilania w trakcie aktualizacji) są wykonywane w symulacji.
5. **Jawne kroki ręczne.** Wszystko, czego nie da się zautomatyzować, ma status `MANUAL`. Tryb `--guided` prowadzi przez taki krok i sam zapisuje dowód.
6. **Jedna wersja skryptów.** Te same skrypty działają z repozytorium i z obrazu Yocto (`lab-verify`). Identyfikatory w dokumentacji i w skryptach muszą być zgodne, co sprawdza CI (`check-verification-ids.sh`).

Przepływ dowodów:

```text
verify.sh / lab-verify  →  zadanie-NN/dowody/*.log + CRITERIA-<poziom>.md  →  (scp na PC)  →  repozytorium
repozytorium  →  build portalu: tabela „Dowody” na stronie etapu + logi wklejone w zakładce Dowody
```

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

## Gdzie co testuję

Najpierw tam, gdzie tanio (HOST), potem VM/QEMU, na końcu RPi5. Na hoście i w VM symuluję tylko rzeczy, które mogłyby zepsuć płytkę: zmianę kernela i `cmdline.txt`, re-seal, odcięcie zasilania, `luksFormat`. Resztę sprawdzam od razu na RPi5.

| Etap | HOST (Ubuntu 24.04) | VM / QEMU | RPi5 |
|---|:---:|:---:|:---:|
| [01 · Gentoo VM](stage-01.md) | statyka + obserwacja VM | **tu zdajesz** | — |
| [02 · Gentoo RPi5](stage-02.md) | zdalny SSH + statyka | — | **tu zdajesz** |
| [03 · Peryferia](stage-03.md) | analiza raportu | — | **tu zdajesz** |
| [04 · Yocto + TPM + TEE](stage-04.md) | warstwy, build | QEMU ARM64 + swtpm (PCR 0–7, OP-TEE) | TPM fizyczny |
| [05 · LUKS + TPM](stage-05.md) | **swtpm: logika PCR/seal/update** | LUKS na obrazie QEMU | LUKS na nośniku testowym |
| [06 · Signed OTA](stage-06.md) | model + podpisy + anti-rollback | A/B, negatywy, power-loss (kill QEMU) | A/B + watchdog + TPM NV |
| [07 · Tożsamość i PKI](stage-07.md) | **pełny przepływ na SoftHSM** | swtpm + tpm2-pkcs11 | klucz w fizycznym TPM |

„—" znaczy, że ten poziom nic by nie dowiódł.

## Jak uruchamiać

```bash
# NA PC albo NA RPI5 z Gentoo (katalog repo): etapy 01–03 i poziom host
bash zadanie-NN/weryfikacja/verify.sh [host|vm|rpi5] [--guided]
# etapy w toku (06, 07): bash github-pages/verification/stage-NN/verify.sh …, dowody w github-pages/evidence/stage-NN/

# NA RPI5 lub w QEMU z obrazem Yocto: etapy 04–07 (skrypty są w obrazie)
lab-verify <N> [--guided]
lab-verify status          # podsumowanie: co zaliczone, co zostało
```

- Każda kontrola ma ID `S<etap>-<H|V|R><nr>` (host / VM / RPi5), np. `S05-H7`. Te same ID są w tabelach na stronach etapów.
- Wynik: `PASS`, `FAIL`, `WARN`, `MANUAL` (krok dla człowieka) albo `SKIP`. Log trafia do `zadanie-NN/dowody/verify-<poziom>-<czas>.log`, a `CRITERIA-<poziom>.md` mapuje kryteria na kontrole.
- `--guided` zamienia kroki ręczne w pytania `t/N` i sam zapisuje dowody. PIN-y nie trafiają do logu.
- Na RPi5 skrypty niczego nie kasują: tylko czytają stan, a testy negatywne robią bez ruszania `/boot` i partycji.

Przed commitem przejrzyj logi (IP, nazwy hostów, PIN-y). `make secrets` sprawdza, czy w repo nie ma kluczy i tokenów.
