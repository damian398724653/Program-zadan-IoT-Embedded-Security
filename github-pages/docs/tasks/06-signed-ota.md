---
stage: 6
level: CORE
group: Rdzeń
state: in-progress
---
# 06 · Podpisane aktualizacje OTA

**Repo:** [`github-pages/implementation/task6-ota/`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/github-pages/implementation/task6-ota/) · [`github-pages/implementation/task6-ota/tools/`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/github-pages/implementation/task6-ota/tools/)  
**Strony:** [Weryfikacja](../verification/stage-06.md) · [Dowody](../evidence/stage-06.md) · [Notatka](../engineering-notes/stage-06.md)

## Co jest zrobione

Kod: `github-pages/implementation/task6-ota/`.

- Warstwa `meta-rpi5-ota`: SWUpdate, układ partycji boot / rootA / rootB / rescue / data (WIC), U-Boot z bootcount i watchdogiem, `ota-confirm.service`, licznik anti-rollback w TPM NV.
- `tools/`: klucz developerski, podpis `sw-description` przez PKCS#11, test podpisów, model logiki A/B w Pythonie.

!!! warning "Na razie tylko testy na hoście"
    Podpisy działają przez `openssl cms` z kluczem w SoftHSM, a rollback jest symulacją w Pythonie. Obraz z SWUpdate i U-Boot nie był jeszcze uruchomiony na QEMU ani RPi5. Pamiętaj też, że zmiana slotu lub `cmdline` zmienia PCR, więc aktualizacja musi robić re-seal LUKS (etap 05).

## Kryteria ukończenia

- [x] Warstwa SWUpdate, A/B/rescue, narzędzia podpisu i model rollback są obecne; podpis manifestu przetestowany lokalnie (OpenSSL CMS + SoftHSM), model rollback zasymulowany.
- [ ] Yocto image zbudowany i uruchomiony na QEMU ARM64 / docelowym sprzęcie.
- [ ] SWUpdate odrzuca brakujący, nieprawidłowy i zmodyfikowany podpis.
- [ ] Przerwanie zasilania powoduje powrót do poprzedniego slotu/rescue.
- [ ] TPM NV anti-rollback zweryfikowany na fizycznym TPM.
- [ ] Dane provisioningowe zachowane po aktualizacji.

<!-- stage-evidence -->

