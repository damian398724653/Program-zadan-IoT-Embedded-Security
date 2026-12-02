# Dowody

<div class="lab-kicker">EVIDENCE // LOGS // WHAT WAS ACTUALLY RUN</div>

Ta sekcja zawiera **surowe logi** z przebiegów weryfikacji, wklejone bezpośrednio z katalogu `evidence/stage-NN/` w repozytorium. Każda strona etapu ma podsumowanie, mapowanie kryteriów na kontrole i pełne logi w zwijanych panelach.

| Etap | Status | Poziom testów | Wynik automatów | Strona |
|---|---|---|---|---|
| 01 · Gentoo VM | <span class="lab-badge lab-badge--success">SUCCESS</span> | VM (KVM) | PASS 14 · FAIL 0 | [Dowody 01](stage-01.md) |
| 04 · Yocto + TPM + TEE | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5 + fizyczny TPM, QEMU ARMv8 (OP-TEE) | PASS 11 · FAIL 0 · xtest 0 błędów | [Dowody 04](stage-04.md) |
| 05 · LUKS + TPM | <span class="lab-badge lab-badge--success">SUCCESS</span> | RPi5 + fizyczny TPM, HOST (swtpm) | PASS 12 · FAIL 0 / PASS 16 · FAIL 0 | [Dowody 05](stage-05.md) |
| 06 · Signed OTA | <span class="lab-badge lab-badge--in-progress">IN PROGRESS</span> | HOST (SoftHSM, model) | PASS 10 · FAIL 0 | [Dowody 06](stage-06.md) |
| 07 · Tożsamość i PKI | <span class="lab-badge lab-badge--in-progress">IN PROGRESS</span> | HOST (SoftHSM) | PASS 16 · FAIL 0 | [Dowody 07](stage-07.md) |

Etapy 02, 03 i 08–13 nie mają jeszcze zapisanych logów.

## Jak czytać logi

- Każda kontrola ma identyfikator `S<etap>-<poziom><nr>`: **H** to host, **V** to VM, **R** to RPi5. Te same ID występują na stronach [Weryfikacji](../verification/index.md).
- `MANUAL` w logu przebiegu oznacza krok wymagający człowieka. Etap uznajemy za zamknięty, gdy każdy taki krok ma **osobny plik z dowodem** albo PASS w kolejnym przebiegu w trybie `--guided`. Na stronach etapów jest tabela „Zamknięcie kroków ręcznych”.
- Komunikat `WYNIK: AUTOMATY OK, ale są kroki ręczne…` drukuje skrypt na końcu **każdego** przebiegu, w którym wystąpił krok ręczny. Nie oznacza on błędu.

!!! note "Daty w logach z RPi5"
    Logi z Raspberry Pi 5 (etapy 04–05) mają znacznik `2025-06-26`. Pochodzi on z zegara urządzenia, które w chwili testu nie miało zsynchronizowanego czasu: RPi5 nie podtrzymuje zegara bez baterii RTC i bez NTP. Testy wykonano po wymianie modułu TPM (21.11.2026, patrz etap 04).

!!! info "Co zostało zredagowane"
    Z logów usunięto kody kolorów terminala (ANSI). Nazwę użytkownika komputera, na który zgrywano dowody, zastąpiono `<user>`. Treść wyników nie była zmieniana.
