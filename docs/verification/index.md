# Weryfikacja etapów 01–07

Etap jest zaliczony, gdy każde kryterium z programu ma dowód (log w `evidence/stage-NN/`) i da się je pokazać na żywo.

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
bash verification/stage-NN/verify.sh [host|vm|rpi5] [--guided]   # z repo (etapy 01–03, host)
lab-verify <N> [--guided]                                         # na obrazie Yocto (etapy 04–07)
lab-verify status                                                 # co już zaliczone, co dalej
```

- Każda kontrola ma ID `S<etap>-<H|V|R><nr>` (host / VM / RPi5), np. `S05-H7`. Te same ID są w tabelach na stronach etapów.
- Wynik: `PASS`, `FAIL`, `WARN`, `MANUAL` (krok dla człowieka) albo `SKIP`. Log trafia do `evidence/stage-NN/verify-<poziom>-<czas>.log`, a `CRITERIA-<poziom>.md` mapuje kryteria na kontrole.
- `--guided` zamienia kroki ręczne w pytania `t/N` i sam zapisuje dowody. PIN-y nie trafiają do logu.
- Na RPi5 skrypty niczego nie kasują: tylko czytają stan, a testy negatywne robią bez ruszania `/boot` i partycji.

Przed commitem przejrzyj logi (IP, nazwy hostów, PIN-y). `make secrets` sprawdza, czy w repo nie ma kluczy i tokenów.
