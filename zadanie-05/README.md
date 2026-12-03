# Zadanie 05 · LUKS2 + klucz zapieczętowany w TPM

**Status:** `SUCCESS` · **poziom testów:** RPi5 + fizyczny TPM; HOST (swtpm) dla zmiany kernela i aktualizacji

Portal: [etap](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/tasks/05-luks-tpm/) · [weryfikacja](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/verification/stage-05/) · [dowody](https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/evidence/stage-05/) · [notatka](notatka.md)

Ten folder to punkt wejścia dla weryfikującego. Wszystko poniżej da się sprawdzić na GitHubie: fragmenty logów są skopiowane dosłownie z plików w [`dowody/`](dowody/), a każdy link prowadzi do pliku źródłowego.

| Folder / plik | Zawartość |
|---|---|
| [`artefakty/`](artefakty/) | `Yocto.sh` (identyczna kopia z zadania 04; receptura `luks-tpm`) |
| [`weryfikacja/`](weryfikacja/) | `verify.sh` i skrypty pomocnicze (wspólna biblioteka: [`github-pages/verification/`](../github-pages/verification/)) |
| [`dowody/`](dowody/) | logi przebiegów, `CRITERIA-<poziom>.md`, dowody kroków ręcznych |
| [`notatka.md`](notatka.md) | notatka projektowa (ta sama treść co na portalu) |

## Kryteria programu → dowody

| # | Kryterium | Dowód | Gdzie w logu |
|---|---|---|---|
| C1 | Partycja otwiera się automatycznie wyłącznie przy nienaruszonym łańcuchu bootowania | [`verify-rpi5-20250626-111638.log`](dowody/verify-rpi5-20250626-111638.log), [`positive.log`](dowody/positive.log) | S05-R2 … R9 PASS (LUKS2, 2 sloty, polityka `sha256:0,1,4,5,7`); `UNLOCKED(current)`, `/data` zamontowane |
| C2 | Po manipulacji (zmiana kernela/konfiguracji): odmowa + ścieżka recovery z passphrase | ten sam log, [`negative-cmdline.log`](dowody/negative-cmdline.log), [`recovery.log`](dowody/recovery.log), [`verify-host-20261201-234046.log`](dowody/verify-host-20261201-234046.log) | S05-R13 PASS (po `tpm2_pcrextend` PCR5 unseal odmawia); recovery passphrase; zmiana kernela/cmdline na swtpm: S05-H7 … H10 |
| C3 | Scenariusz aktualizacji: nowe PCR → re-sealing wpisany w procedurę update’u, opisany w notatce | [`update.log`](dowody/update.log), [`update-refused-untrusted.log`](dowody/update-refused-untrusted.log), log HOST | `next.*` pod przewidywane PCR, wszystkie `ZGODNE`; odmowa z niezaufanego stanu; S05-H11 … H15 PASS |

## Fragmenty logów (dosłownie)

**Wynik kontroli na RPi5** · [`verify-rpi5-20250626-111638.log`](dowody/verify-rpi5-20250626-111638.log)

```text
PASS   S05-R1   cryptsetup i tpm2-tools w obrazie
PASS   S05-R7   status odblokowania (UNLOCKED = TPM otworzył; LOCKED = odmowa; NOT-PROVISIONED = świeży obraz)
PASS   S05-R2   partycja danych jest LUKS2
PASS   S05-R3   ≥2 sloty LUKS (TPM + passphrase recovery)
PASS   S05-R4   zapieczętowany klucz: current.{pub,priv,sel}
PASS   S05-R8   mapowanie i montowanie /data
PASS   S05-R9   luks-tpm-update status: przewidywane vs żywe PCR
PASS   S05-R5   polityka PCR (które PCR są w sealingu)
PASS   S05-R6   measured-boot wykonany w tym rozruchu (events.log, pcr-after)
PASS   S05-R10  licznik DA (lockout) = 0 - po serii testów odmowy sprawdź
PASS   S05-R11  PCR baseline = 0 (czysty start przed pomiarem; inaczej PCR nie będą powtarzalne)
MANUAL S05-R12  POZYTYW: reboot bez zmian -> /run/luks-tpm.status = UNLOCKED i /data zamontowane bez pytania o hasło
PASS   S05-R13  NEGATYW (bezpieczny): po 'tpm2_pcrextend' PCR5 unseal odmawia; /boot i dane nietknięte; PCR wracają po reboocie
MANUAL S05-R14  RECOVERY: w stanie LOCKED luks-tpm-recover (passphrase) -> /data otwarte (re-seal ćwicz na HOST/VM)
MANUAL S05-R15  UPDATE (bez wgrywania kernela): luks-tpm-update prepare --boot-dir /boot, potem luks-tpm-update status = ZGODNE; pełny scenariusz z nowym kernelem jest symulowany na HOST (S05-H11…H15)
MANUAL S05-R16  po serii negatywów: tpm2_getcap properties-variable | grep LOCKOUT; w razie blokady tpm2_dictionarylockout --clear-lockout
PASS=12  FAIL=0  WARN=0  MANUAL=4  SKIP=0
```

**Pozytyw** · [`positive.log`](dowody/positive.log)

```text
UNLOCKED(current)
TARGET SOURCE                 FSTYPE OPTIONS
/data  /dev/mapper/securedata ext4   rw,relatime
```

**Odmowa (komunikat luks-tpm-unlock)** · [`negative-cmdline.log`](dowody/negative-cmdline.log)

```text
luks-tpm: ODMOWA - lancuch bootowania inny niz zapieczetowany (zmiana kernela/konfiguracji?).
luks-tpm: Partycja pozostaje ZASZYFROWANA. Recovery: luks-tpm-recover (passphrase),
luks-tpm: po weryfikacji, ze zmiana jest zamierzona: luks-tpm-reseal --now
LOCKED: polityka PCR niespelniona
```

**Recovery** · [`recovery.log`](dowody/recovery.log)

```text
luks-tpm: odblokowano passphrase; zamontowano /data
luks-tpm: Jesli zmiana lancucha bootu jest ZAMIERZONA i zweryfikowana: luks-tpm-reseal --now
```

**Aktualizacja: przewidywane vs żywe PCR** · [`update.log`](dowody/update.log)

```text
current: jest (selekcja: sha256:0,1,4,5,7)
next: jest (selekcja: sha256:0,1,4,5,7)
PCR 0: ZGODNE
PCR 1: ZGODNE
PCR 4: ZGODNE
PCR 5: ZGODNE
PCR 7: ZGODNE
```

**HOST (swtpm): podsumowanie** · [`verify-host-20261201-234046.log`](dowody/verify-host-20261201-234046.log)

```text
PASS   S05-H1   swtpm startuje czysto: PCR 0-7 = 0 (tak wygląda start bez żadnych pomiarów)
PASS   S05-H2   measured-boot zapisał ≥7 zdarzeń w events.log
PASS   S05-H2b  measured-boot rozszerzył PCR 0,1,4,5,7 (różne od zera)
PASS   S05-H3   seal: klucz zapieczętowany pod polityką PCR 0,1,4,5,7
PASS   S05-H4   auto-unlock w stanie zaufanym: odpieczętowany klucz == oryginał
PASS   S05-H5   ten sam stan po ponownym starcie => identyczne PCR
PASS   S05-H6   ten sam stan po ponownym starcie => unseal działa
PASS   S05-H7   zmiana cmdline.txt => PCR5 inny => odmowa unseal
PASS   S05-H8   zmiana kernela => PCR4 inny => odmowa unseal
PASS   S05-H9   zmiana config.txt/overlay => PCR1 inny => odmowa unseal
PASS   S05-H10  powrót do stanu zaufanego => auto-unlock znów działa
PASS   S05-H11  luks-tpm-update prepare tworzy next.{pub,priv,sel}
PASS   S05-H12  start z NOWYM kernelem: stara polityka (current) odmawia
PASS   S05-H13  start z NOWYM kernelem: nowa polityka (next) odblokowuje ten SAM klucz
PASS   S05-H14  przewidziane PCR == żywe PCR (luks-tpm-update status: ZGODNE)
PASS   S05-H15  rollback kernela: current nadal działa, bez ponownego sealingu
WARN   S05-H16  pomiar w userspace NIE jest odporny na kod z uprawnieniami roota (pełny measured boot = firmware/UEFI, etap 04)
PASS=16  FAIL=0  WARN=1  MANUAL=0  SKIP=0
```

## Pliki

| Plik | Rola |
|---|---|
| [`weryfikacja/verify.sh`](weryfikacja/verify.sh) | procedura weryfikacji (poziomy `host`, `vm`, `rpi5`) |
| [`weryfikacja/host-swtpm-test.sh`](weryfikacja/host-swtpm-test.sh) | 16 scenariuszy PCR / seal / update na swtpm (bez sprzętu) |
| [`artefakty/Yocto.sh`](artefakty/Yocto.sh) | kopia skryptu z zadania 04; `luks-tpm-provision`, `-unlock`, `-recover`, `-reseal`, `-update` (receptura `luks-tpm`) |
| [`dowody/`](dowody/) | dowody |
| [`github-pages/docs/verification/stage-05.md`](../github-pages/docs/verification/stage-05.md) | opis każdej kontroli i oczekiwanego wyniku |

## Jak sprawdzić samodzielnie

Na GitHubie: logikę seal/unseal (`seal_key`, `unseal_key`) i przewidywania PCR (`predict_pcrs`) znajdziesz w [`artefakty/Yocto.sh`](artefakty/Yocto.sh). Scenariusze HOST są w [`weryfikacja/host-swtpm-test.sh`](weryfikacja/host-swtpm-test.sh).

Na żywo, bez sprzętu (Ubuntu 24.04, wymaga `swtpm`, `tpm2-tools`, `cryptsetup`):

```bash
bash zadanie-05/weryfikacja/verify.sh host
```

```bash
# NA RPI5 (obraz z Yocto.sh)
lab-verify 5
```

## Ograniczenia dowodów

- Ścieżki w treści logów (`evidence/stage-NN/…`, `verification/stage-NN/…`) to układ repo sprzed przeniesienia plików do `zadanie-NN/`.
- **Granice modelu bezpieczeństwa.** Polityka PCR obejmuje pliki z `/boot` (config, DT, kernel, cmdline). Rootfs nie jest zaszyfrowany ani mierzony, więc zmiana rootfs na nośniku (np. skryptu odblokowania) nie zmienia PCR. Po odblokowaniu PCR nie są dodatkowo rozszerzane, więc proces z uprawnieniami root może ponownie wykonać unseal (S05-R13 sam robi unseal po starcie). Opis: [notatka 05](notatka.md#mini-threat-model-3-zdania).
- `positive.log`, `negative-cmdline.log` i `recovery.log` nie mają nagłówka z datą i poleceniem, więc nie da się z nich odczytać, kiedy i w którym przebiegu powstały.
- Test S05-R13 na sprzęcie to `tpm2_pcrextend` PCR5 (bez zmiany plików). `negative-cmdline.log` zawiera komunikat `luks-tpm-unlock` w stanie odmowy. Rzeczywistą zmianę kernela i `cmdline.txt` sprawdzono na swtpm (S05-H7 … H10).
- `recovery.log` to wyjście `luks-tpm-recover`, a nie `cryptsetup --test-passphrase` opisanego w procedurze S05-R14.
- S05-R12, R14, R15 i R16 są w logu RPi5 jako `MANUAL`. Zamykają je osobne pliki z tabeli powyżej.
- Daty `2025-06-26` pochodzą z niezsynchronizowanego zegara RPi5.
