# Dowody · etap 07 · Tożsamość urządzenia i PKI

<span class="lab-badge lab-badge--in-progress">IN PROGRESS</span> · poziom **HOST** · PASS 16 / FAIL 0 / MANUAL 1

!!! warning "Zakres dowodu"
    Pełny przepływ działa z kluczem w tokenie PKCS#11: mini-CA, CSR z urządzenia, mTLS do REST i MQTT, ACL, rotacja bez przestoju, rewokacja (CRL). Backendem jest **SoftHSM, nie TPM**. Brakuje przebiegu `BACKEND=tpm` na RPi5, który pokaże, że klucz powstaje i pozostaje w fizycznym TPM. Dlatego `[PASS]` przy C1 („klucz nigdy nie opuszcza TPM”) w `CRITERIA-host.md` dotyczy tokenu SoftHSM, a nie TPM.

## Kryteria → kontrole (HOST)

--8<-- "github-pages/evidence/stage-07/CRITERIA-host.md:5:9"

## Logi

??? success "verify-host-20261201-234054.log: przebieg HOST"
    ```text
    --8<-- "github-pages/evidence/stage-07/verify-host-20261201-234054.log"
    ```

??? note "local-test-softhsm-2026-11-25.log: wcześniejszy przebieg end-to-end"
    ```text
    --8<-- "github-pages/evidence/stage-07/local-test-softhsm-2026-11-25.log"
    ```
