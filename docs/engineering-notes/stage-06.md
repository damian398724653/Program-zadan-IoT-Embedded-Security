# Engineering Note 06 — OTA: podpisy, A/B, rollback i anti-rollback

- **Powiązany etap:** Signed OTA
- **Data:** 2026-11-26

## Kontekst i cel

Podpisane aktualizacje (SWUpdate) z układem A/B + rescue, automatycznym rollbackiem po nieudanym starcie i licznikiem anti-rollback.

## Decyzje projektowe

- SWUpdate z podpisem CMS manifestu `sw-description`; artefakty chronione skrótami sha256 z manifestu. Klucz podpisujący w tokenie PKCS#11 (SoftHSM, docelowo TPM), nie na dysku.
- Układ GPT: boot, rootA, rootB, rescue, data. Partycja `data` nie jest dotykana przez aktualizacje (provisioning, store tpm2-pkcs11, certyfikaty).
- U-Boot liczy próby startu (`bootcount` w `uboot.env`); po przekroczeniu limitu wraca do poprzedniego slotu, a bez oczekującej aktualizacji uruchamia rescue. `ota-confirm.service` potwierdza zdrowy start; watchdog systemd resetuje zawieszony system.
- Anti-rollback: monotoniczny licznik w TPM NV, sprawdzany przed instalacją i podnoszony dopiero po potwierdzeniu startu; wartość licznika artefaktu jest w podpisanym manifeście.

## Rozważone alternatywy

Mender zamiast SWUpdate (gotowe A/B i serwer, ale cięższy ekosystem). Anti-rollback przez porównanie wersji (łatwe do ominięcia, brak odporności sprzętowej). Pojedynczy slot z rescue (mniej miejsca, ale brak bezpiecznego rollbacku).

## Mini threat model — 3 zdania

1. **Zasoby i wpływ:** Mechanizm aktualizacji decyduje o tym, jaki kod wykonuje cała flota, więc jego przejęcie daje pełną kontrolę nad urządzeniami.
2. **Aktor zagrożenia i ścieżka ataku:** Atakujący podsuwa fałszywy lub starszy podatny obraz (przez sieć, nośnik lub kompromitację serwera aktualizacji).
3. **Zabezpieczenia i ryzyko resztkowe:** Podpisy CMS, hash artefaktów, licznik w TPM i rollback ograniczają to ryzyko, ale bez zweryfikowanego U-Boot, watchdoga i fizycznego TPM nie można ich uznać za potwierdzone.

## Weryfikacja i dowody

`evidence/stage-06/`: podpis przez PKCS#11 weryfikowany `openssl cms` (poprawny OK, zmieniony/obcy/brak odrzucone) oraz model logiki rollbacku w Pythonie. To nie jest test swupdate ani U-Boot na sprzęcie.

## Demo (30 min)

1. HOST: `verify.sh host` — podpisy i anti-rollback w jednym przebiegu (4 min).
2. VM lub RPi5: `negatives` — trzy odmowy, slot nietknięty (6 min).
3. `positive` → reboot → `confirm` (4 min).
4. Power-loss w trakcie update'u → stary slot (8 min; nagranie + jedna próba na żywo).
5. Rollback po zepsutym userlandzie i anti-rollback (5 min).
6. Pytania (3 min).

## Pytania „dlaczego tak"

**1. Dlaczego podpis weryfikuje urządzenie, a nie tylko pipeline?**

Pipeline może być skompromitowany albo ominięty (ręczne wgranie, atak na kanał dostarczania), a urządzenie jest ostatnim, niezależnym punktem decyzji. Przepodpisanie złym kluczem pozwoliłoby atakującemu wgrać własny obraz, więc urządzenie musi ufać wyłącznie wbudowanemu kluczowi publicznemu.

**2. Co zrobi urządzenie, jeśli nowy slot nigdy nie zawoła `ota-confirm`?**

U-Boot zwiększa `bootcount` przy każdym starcie; po przekroczeniu `bootlimit` przełącza się na poprzedni slot (a w ostateczności rescue). Watchdog restartuje zawieszony system, więc licznik rośnie nawet wtedy, gdy userland się nie uruchomi, a `ota-confirm` zeruje licznik dopiero po potwierdzeniu poprawnego działania.

**3. Czemu licznik anti-rollback trzymasz w TPM NV, a nie w pliku lub `uboot.env`?**

Plik i środowisko U-Boota mogą zostać cofnięte przez atakującego z dostępem do nośnika (przywrócenie starej kopii), a licznik NV w TPM jest monotoniczny i nie da się go zmniejszyć. Dzięki temu instalacja starszej wersji jest odrzucana nawet po odtworzeniu starego systemu plików.

## Wnioski i dalsze działania

Do zrobienia: build, test na QEMU/kopii karty, power-loss, TPM NV counter na fizycznym TPM. Zadbać o spójność polityki PCR (etap 05) ze zmianą slotu.

## Źródła

Dokumentacja SWUpdate i meta-swupdate, U-Boot (bootcount, env), TCG TPM 2.0 NV counters.
