# Changelog

## 2026-12-03 (6): czytelne nazwy logów i kryteria przy dowodach

- Logi przebiegów w `zadanie-01…05/dowody/` mają nazwy `<poziom>-<rola>-<czas>.log` (np. `rpi5-glowny-010453.log`) zamiast `verify-<poziom>-<data>-<czas>.log`; czas z oryginalnej nazwy zostaje, bo odwołują się do niej `CRITERIA-*.md` i treść logów. Nazwy plików scenariuszy (`positive.log`, `toggle-i2c-…`) bez zmian, bo używają ich skrypty.
- `dowody/README.md`: przy każdym pliku kryterium (C1…), którego dotyczy.

## 2026-12-03 (5): opisane pliki dowodów

- `zadanie-NN/dowody/README.md`: każdy plik dowodu opisany osobno (co to za przebieg, wynik, który jest głównym dowodem).
- README: usunięte uwagi o przeglądaniu logów przed commitem i sekcja „Bezpieczeństwo repo”; krótsze sekcje Struktura i Dowody.
- README zadań: bez wiersza tabeli plików, który dublował tabelę folderów.

## 2026-12-03 (4): wszystko poza zadaniami w `github-pages/`, krótsze notatki

- `verification/`, `scripts/`, `implementation/` i `evidence/` przeniesione do `github-pages/`. W katalogu głównym zostały foldery `zadanie-01…05`, `github-pages/` i pliki repo (README, CHANGELOG, Makefile, `.github/`).
- Biblioteka weryfikacji sama rozpoznaje układ: w repo `github-pages/verification/`, na urządzeniu `/usr/share/embedded-lab/verification/` (bez zmian). W skryptach zmienione tylko ścieżki.
- Notatki 01–05 napisane krócej, w pierwszej osobie i tylko w zakresie kryteriów programu: treść wymagana przez kryteria etapu, decyzje, rozważone alternatywy i mini threat model w 3 zdaniach. Usunięte słowniczki pojęć i pytania „dlaczego tak”.
- Notatka 05: opis re-sealingu zgodny z kodem (`luks-tpm-unlock` awansuje `next` → `current`, `luks-tpm-reseal --now` po recovery).

## 2026-12-03 (3): folder `github-pages/`

- Źródła portalu (`docs/`, `hooks/`, `mkdocs.yml`, `requirements.txt`) przeniesione do `github-pages/` z krótkim README. Build: `mkdocs build --strict -f github-pages/mkdocs.yml` (CI, workflow Pages, `make docs`); strona nadal trafia do `site/`.
- README: usunięty „Szybki start” (podgląd portalu jest w `github-pages/README.md`, `make all` i zależności testów w `scripts/README.md`).
- W skryptach i README zmienione tylko ścieżki do `github-pages/docs/`.

## 2026-12-03 (2): układ `zadanie-NN/` dla zadań 01–05

- Każde zakończone zadanie (01–05) ma folder `zadanie-NN/` z `artefakty/` (skrypty zadania), `weryfikacja/` (`verify.sh` i skrypty pomocnicze), `dowody/` (logi, `CRITERIA-*.md`), `notatka.md` i `README.md` (kryteria → dowody). Pliki przeniesione przez `git mv`, historia zachowana.
- Skrypty wspólne dla dwóch zadań są w obu folderach jako identyczne kopie (`gentoo-rpi5-flash.sh`: 02 i 03, `Yocto.sh`: 04 i 05). Nowy `scripts/check-copies.sh` (w `make verify-lint`) pilnuje identyczności.
- W skryptach zmienione tylko ścieżki. `verification/` zostaje wspólną biblioteką (`lib.sh`, `lib-tpm.sh`, `run-all.sh`, `status.sh`). Układ na urządzeniu (`/usr/share/embedded-lab/verification/stage-NN/`, `/data/evidence/stage-NN/`) bez zmian.
- Etapy 06 i 07 (w toku) zostają w dotychczasowym układzie: `implementation/`, `verification/stage-06…07/`, `evidence/stage-06…07/`, `docs/engineering-notes/stage-06…07.md`. Biblioteka, `Yocto.sh`, `check-verification-ids.sh` i portal obsługują oba układy.
- Portal: notatki 01–05 wstawiane z `zadanie-NN/notatka.md` (ta sama treść na GitHubie i na stronie), tabele dowodów linkują do `zadanie-NN/dowody/`.
- `evidence/README.md` usunięty; nazewnictwo i zasady dowodów są w głównym README.
- Poprawione błędy kontroli (logi w repo powstały przed poprawkami, ich wyniki się nie zmieniają):
  - S02-R17 dawał PASS, gdy brakowało pliku notatki; teraz FAIL.
  - S03-R13: filtr `firmware.*direct` nie pasował do komunikatu „Direct firmware load”; teraz `direct firmware load`.
  - `pcr-snapshot.sh` dopisywał drugi zapis z tego samego rozruchu (ten sam `boot_id`) i raportował go jako powtarzalny start; teraz odmawia.

## 2026-12-03: spójność dowodów i foldery zadań

- Foldery `zadanie-01` … `zadanie-05`: punkt wejścia dla weryfikującego na GitHubie. Kryteria programu → dowody, dosłowne fragmenty logów, pliki, polecenia do samodzielnej weryfikacji, ograniczenia dowodów. Skrypty i logi bez zmian.
- Strony dowodów i README w `evidence/`: opisane ograniczenia (log restartu jako root, kroki ręczne zamknięte w różnych przebiegach, `CRITERIA-*.md` z pojedynczego przebiegu, logi bez nagłówka, 4 wpisy PCR z 3 rozruchów, wyliczenie urządzeń zamiast testu działania, daty z zegara RPi5).
- Etap 04: kryterium powtarzalnego builda odznaczone (brak logu), opis „pomiar rozruchu z userspace, bez secure boot”.
- Notatka 05: model zagrożeń zgodny z implementacją (rootfs poza pomiarem, unseal możliwy po starcie).
- Notatki 06 i 07 przywrócone (puste szablony powodowały FAIL S06-H10 i S07-H16 przy ponownym uruchomieniu `verify.sh host`).
- Etapy 06 i 07: odhaczone kryteria już wykonane; zastrzeżenie, że `[PASS]` w `CRITERIA-host.md` dotyczy modelu / SoftHSM.
- Poprawiona martwa kotwica w stronie etapu 01.

## 2026-12-02 (2): porządki

- Krótsze strony etapów 01–07, notatki 01–05, Weryfikacja, Skrypty, Architektura i README.
- Notatki 06–13 jako puste szablony.
- Usunięte: `collect-evidence.sh`, `pull-evidence.sh`, miejsca na zrzuty ekranu, sekcja o publikacji GitHub Pages, opcjonalne testy negatywne na stronach weryfikacji.

## 2026-12-02: etapy 02 i 03 zaliczone

- Logi z Raspberry Pi 5: etap 02 (PASS 15, binhost, SSH kluczem, twardy restart), etap 03 (10 peryferiów, I2C wyłączone i włączone przez DT). MAC i numer seryjny zamaskowane.
- `toggle-test.sh`: I2C sprawdzane przez `/dev/i2c-1` (wcześniej każda magistrala `/dev/i2c-*`, w tym DDC HDMI, dawała fałszywy FAIL).
- `peripherals-test.sh` (w `gentoo-rpi5-flash.sh`): wykrywa interfejs przewodowy (`eth0`/`end0`/`enp*`), I2C po `i2c-1`, 3 skany WiFi dla 5 GHz.
- Etap 02: S02-R11 działa bez `vcgencmd`; S02-R17 sprawdza notatkę zamiast prosić o wpisanie tekstu.

## 2026-12-01: etapy 01, 04, 05 zaliczone

- Status **SUCCESS** dla etapów 01 (Gentoo VM), 04 (Yocto + measured boot + OP-TEE + PKCS#11) i 05 (LUKS + TPM sealing). Kryteria są odhaczone i podlinkowane do logów.
- Zakładka **Dowody** w portalu: logi z `evidence/stage-NN/` wklejane automatycznie, mapowanie kryteriów i zamknięcie kroków ręcznych.
- Tryb `--guided` w weryfikacji, `CRITERIA-<poziom>.md` po każdym przebiegu, `lab-verify status` / `all` / `--export`, `scripts/pull-evidence.sh`.
- Logi HOST dla etapów 05–07 (swtpm / SoftHSM).

## 2026-11-30: poprawki po pierwszym `lab-verify` na RPi5

- Obraz Yocto: `tpm2-pkcs11-tools` i `python3-tpm2-pytss` (działający `tpm2_ptool`).
- `luks-tpm-unlock`: status `NOT-PROVISIONED` dla świeżego obrazu.
- Bezpieczny negatyw etapu 05 na RPi5 (`tpm2_pcrextend` PCR5, bez zmian w `/boot`).
- `measured-boot.service`: oczekiwanie na `/dev/tpmrm0` zamiast zależności od jednostki urządzenia (usunięte 90 s opóźnienia).

## 2026-11-28: framework weryfikacji etapów 01–07

- `verification/lib.sh`, `lib-tpm.sh`, `stage-NN/verify.sh [host|vm|rpi5]` z identyfikatorami `S<etap>-<H|V|R><n>`.
- Receptura `lab-verification` w obrazie Yocto (`lab-verify <etap>`).
- `scripts/check-verification-ids.sh`, `make verify-lint`, job CI.
- Statusy etapów z pola `state:` w `docs/tasks/NN-*.md` (`hooks/stages.py`).

## 2026-11-25: implementacje etapów 06 i 07

- `implementation/task6-ota/`: warstwa Yocto SWUpdate, A/B + rescue, podpis CMS, anti-rollback.
- `implementation/task7-pki/`: mini-CA, enrolment z kluczem w PKCS#11, mTLS (REST, MQTT), rotacja, rewokacja.
