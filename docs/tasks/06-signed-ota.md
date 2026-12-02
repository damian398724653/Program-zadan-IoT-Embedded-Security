---
stage: 6
level: CORE
group: Rdzeń
state: in-progress
---
# 06 · Podpisane aktualizacje OTA

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 06</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">implementation/task6-ota/</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/implementation/task6-ota/" target="_blank" rel="noopener">Warstwa SWUpdate / A-B / rescue ↗</a></li>
      <li><span class="lab-source-panel__path">implementation/task6-ota/tools/</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/implementation/task6-ota/tools/" target="_blank" rel="noopener">Narzędzia podpisu i testów ↗</a></li>
    </ul>
  </div>
</div>

## Implementation

Kod: `implementation/task6-ota/`. Warstwa `meta-rpi5-ota` zawiera receptury SWUpdate, obraz rescue, konfigurację WIC dla układu A/B oraz narzędzia do podpisywania i testów.

Docelowy układ partycji opisany przez materiały: boot, rootA, rootB, rescue i trwałe data. Aktualizacja ma zapisywać nieaktywny slot, a bootloader ma kontrolować bootcount i przełączać się na poprzedni slot lub rescue. `ota-confirm.service` potwierdza zdrowy start. Licznik anti-rollback ma być utrzymywany w TPM NV i aktualizowany dopiero po potwierdzeniu nowego systemu.

## Podpisy i testy

Narzędzia znajdują się w `implementation/task6-ota/tools/` (logi testów: `evidence/stage-06/`):
- `integrate.sh` — dopięcie warstwy do istniejącego drzewa Poky/build.
- `gen-dev-signing-key.sh` — klucz developerski.
- `sign-sw-description.sh` — podpisanie manifestu przez PKCS#11.
- `test-signing.sh` — testy podpisu i odrzucania zmienionego/niepodpisanego manifestu.
- `model-bootlogic.py` — symulacja logiki bootcount/rollback.

Najpierw uruchom testy podpisu na hoście testowym, następnie zbuduj obrazy Yocto i przetestuj na kopii nośnika. Klucze prywatne trzymaj poza repozytorium.

## Ważne ograniczenia

!!! warning "Nie jest to jeszcze potwierdzony OTA na sprzęcie"
    Test podpisu (`evidence/stage-06/test-signing-2026-11-25.log`, 4× PASS) używa `openssl cms -verify` z kluczem w SoftHSM — nie samego swupdate. Logika bootcount/rollback/rescue jest symulacją w Pythonie (`model-bootlogic`, 5× PASS), nie testem U-Boot. Receptury Yocto i U-Boot nie zostały zbudowane ani uruchomione na RPi5. Nie deklaruj power-loss rollback ani TPM anti-rollback jako zaliczonych przed testem.

## Znane ryzyka i punkty do weryfikacji

- Argumenty `SWUPDATE_SIGN_TOOL` (zakładane: `<wejście> <wyjście>`) — sprawdzić w `swupdate-common.bbclass` używanej wersji meta-swupdate.
- Składnia `bootenv` w `sw-description` wymaga swupdate z scarthgap; starsze wersje używają `uboot`.
- U-Boot 2024.01 (scarthgap) na RPi5 bywa niestabilny; `CONFIG_ENV_IS_IN_FAT` i obsługa watchdoga wymagają potwierdzenia.
- `root=/dev/mmcblk0pN` zakłada kartę SD (przy USB/NVMe zmienić `boot.cmd.in`).
- `ota-counter`: hasło ownera TPM jest puste (do ustawienia w produkcji); po `tpm2_clear` licznik się zeruje.
- Nazwy plików obrazu w `sw-description` i `rootfs-dir` w WIC zakładają obraz `core-image-ota`; dostosować, jeśli używasz własnego obrazu.
- Wymagana kolejność: build, test na QEMU/kopii nośnika, dopiero potem RPi5 (WIC zmienia układ partycji).

Dodatkowo sprawdź interakcję z LUKS: zmiana slotu lub `kernel command line` może zmieniać PCR. Polityka sealing musi uwzględniać ten fakt.

## Kryteria ukończenia

Procedura i dowody: [Weryfikacja etapu 06](../verification/stage-06.md).

- [ ] Warstwa SWUpdate, A/B/rescue, narzędzia podpisu i model rollback są obecne; podpis manifestu przetestowany lokalnie (OpenSSL CMS + SoftHSM), model rollback zasymulowany.
- [ ] Yocto image zbudowany i uruchomiony na QEMU ARM64 / docelowym sprzęcie.
- [ ] SWUpdate odrzuca brakujący, nieprawidłowy i zmodyfikowany podpis.
- [ ] Przerwanie zasilania powoduje powrót do poprzedniego slotu/rescue.
- [ ] TPM NV anti-rollback zweryfikowany na fizycznym TPM.
- [ ] Dane provisioningowe zachowane po aktualizacji.

<!-- stage-evidence -->

## Notatka projektowa

[Notatka projektowa — etap 06](../engineering-notes/stage-06.md) — wymagana do odbioru etapu.
