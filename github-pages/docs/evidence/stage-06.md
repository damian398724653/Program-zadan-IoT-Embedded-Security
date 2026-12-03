# Dowody · etap 06 · Signed OTA

<span class="lab-badge lab-badge--in-progress">IN PROGRESS</span> · poziom **HOST** · PASS 10 / FAIL 0 / MANUAL 1

!!! warning "Zakres dowodu"
    Wszystkie kontrole HOST przechodzą: podpis CMS (SoftHSM), model logiki A/B + bootcount + rollback w Pythonie, anti-rollback i statyczna analiza warstwy Yocto, U-Boot i `sw-description`. **Brakuje** testu SWUpdate i U-Boot na VM/RPi5 (A/B, power-loss, watchdog, licznik w TPM NV). Dlatego etap pozostaje IN PROGRESS, a `[PASS]` w `CRITERIA-host.md` (np. C2 „zerwanie zasilania”, C4 „dane provisioningu”) oznacza tylko model i analizę statyczną, a nie test na urządzeniu.

## Kryteria → kontrole (HOST)

--8<-- "github-pages/evidence/stage-06/CRITERIA-host.md:5:10"

## Logi

??? success "verify-host-20261201-234054.log: przebieg HOST"
    ```text
    --8<-- "github-pages/evidence/stage-06/verify-host-20261201-234054.log"
    ```

??? note "test-signing-2026-11-25.log · model-bootlogic-2026-11-25.log"
    ```text
    --8<-- "github-pages/evidence/stage-06/test-signing-2026-11-25.log"
    ```
    ```text
    --8<-- "github-pages/evidence/stage-06/model-bootlogic-2026-11-25.log"
    ```
