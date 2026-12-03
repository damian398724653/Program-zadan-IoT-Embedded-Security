# Dowody · etap 01 · Gentoo VM

<span class="lab-badge lab-badge--success">SUCCESS</span> · poziom **VM** · 2026-12-01 · PASS 14 / FAIL 0 / MANUAL 1

!!! success "Co udowodniono"
    - Gentoo uruchamia się z **własnego kernela** `6.18.63-gentoo-gentoo-lab` (sufiks `LOCALVERSION`).
    - Firmware UEFI ładuje **ten sam plik**, który zbudowano: `BOOTX64.EFI == /boot/vmlinuz-$(uname -r)`.
    - Profil to dokładnie `default/linux/amd64/23.0`, USE ma komentarz uzasadniający, a `@world` jest spójny z USE.
    - Działają OpenRC (`sshd`, `dhcpcd`) i sieć.

!!! warning "Ograniczenia dowodów"
    - Na początku logu jest ostrzeżenie `sed: can't read /home/lab/scripts/gentoo-vm.sh`, bo skrypt uruchomiono w gościu poza katalogiem repo. Na końcu jest nieudana próba zgrania dowodów przez `scp` (`Permission denied`). Żadne z nich nie wpływa na wynik kontroli.
    - Poziom HOST (S01-H1 … H9, w tym S01-H8 dla notatki, czyli kryterium C3) nie był uruchomiony, dlatego `CRITERIA-vm.md` pokazuje C3 jako „nie dotyczy tego poziomu”. Notatka jest w [notatce 01](../engineering-notes/stage-01.md).

## Zamknięcie kroków ręcznych

| ID | Krok | Dowód |
|---|---|---|
| S01-V15 | Snapshot konsoli po starcie (`uname -a`, `eselect profile show`, USE) | [`snapshot-vm.log`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-01/dowody/snapshot-vm.log). Uzasadnienie „dlaczego” jest w [notatce 01](../engineering-notes/stage-01.md) i omawiane na demo. |

## Kryteria → kontrole

--8<-- "zadanie-01/dowody/CRITERIA-vm.md:5:9"

## Logi

??? success "snapshot-vm.log: stan systemu"
    ```text
    --8<-- "zadanie-01/dowody/snapshot-vm.log"
    ```

??? success "verify-vm-20261201-211734.log: pełny przebieg weryfikacji"
    ```text
    --8<-- "zadanie-01/dowody/verify-vm-20261201-211734.log"
    ```
