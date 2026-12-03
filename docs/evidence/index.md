# Dowody

Logi z przebiegów weryfikacji, wklejane z `zadanie-NN/dowody/`. Zamysł: strona pokazuje surowy wynik skryptu, a nie jego opis. Każde stwierdzenie na stronach etapów da się sprawdzić w logu.

| Etap | Status | Poziom testów | Wynik automatów | Strona |
|---|---|---|---|---|
| 01 · Gentoo VM | <span class="lab-badge lab-badge--success">SUCCESS</span> | VM (KVM) | PASS 14 · FAIL 0 | [Dowody 01](stage-01.md) |
| 02 · Gentoo RPi5 | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5 | PASS 15 · FAIL 0 | [Dowody 02](stage-02.md) |
| 03 · Peryferia | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5 | PASS 14 · FAIL 0 | [Dowody 03](stage-03.md) |
| 04 · Yocto + TPM + TEE | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5 + fizyczny TPM, QEMU ARMv8 (OP-TEE) | PASS 11 · FAIL 0 · xtest 0 błędów | [Dowody 04](stage-04.md) |
| 05 · LUKS + TPM | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5 + fizyczny TPM, HOST (swtpm) | PASS 12 · FAIL 0 / PASS 16 · FAIL 0 | [Dowody 05](stage-05.md) |
| 06 · Signed OTA | <span class="lab-badge lab-badge--in-progress">IN PROGRESS</span> | HOST (SoftHSM, model) | PASS 10 · FAIL 0 | [Dowody 06](stage-06.md) |
| 07 · Tożsamość i PKI | <span class="lab-badge lab-badge--in-progress">IN PROGRESS</span> | HOST (SoftHSM) | PASS 16 · FAIL 0 | [Dowody 07](stage-07.md) |

Etapy 08–13 nie mają jeszcze zapisanych logów.

Identyfikatory kontroli `S<etap>-<H|V|R><nr>` (host / VM / RPi5) są opisane w [Weryfikacji](../verification/index.md). Kroki `MANUAL` z przebiegów mają osobne pliki dowodowe, wymienione na stronach etapów.

Daty `2025-06-26` (etapy 04 i 05) i `1970-01-01` (jeden log etapu 02) pochodzą z zegara RPi5, który nie był jeszcze zsynchronizowany. RPi5 nie ma zegara RTC z baterią, więc po zimnym starcie do synchronizacji NTP zegar pokazuje datę domyślną lub ostatnio zapisaną. Faktyczną kolejność prac pokazuje historia commitów i `CHANGELOG.md`. Z logów usunięto kody kolorów ANSI.

Pliki `CRITERIA-*.md` są generowane automatycznie z **jednego** przebiegu. Jeśli krok ręczny zamknięto w innym przebiegu lub osobnym skrypcie, plik nadal pokazuje go jako `[RĘCZNE]`. Rozstrzyga tabela „Zamknięcie kroków ręcznych” na stronie etapu.
