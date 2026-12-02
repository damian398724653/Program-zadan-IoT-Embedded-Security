# Verification toolkit

Skrypty weryfikacyjne dla etapów 01–07. Opis, oczekiwane wyniki i procedura demo: `docs/verification/` (strona „Weryfikacja" w serwisie).

- `lib.sh`, `lib-tpm.sh` — wspólny framework (ID `S<etap>-<H|V|R><n>`; H=host, V=VM/QEMU, R=RPi5).
- `stage-NN/verify.sh [host|vm|rpi5]` — automatyczne kontrole; kod wyjścia ≠ 0 tylko przy FAIL.
- `scripts/check-verification-ids.sh` — spójność ID w dokumentacji i skryptach.
- `scripts/collect-evidence.sh` — zbieranie logów na VM/RPi5.

Wynik „AUTOMATY OK" z krokami ręcznymi to jeszcze nie zaliczenie. Etap zamyka komplet dowodów do kroków ręcznych w `evidence/stage-NN/` (patrz portal → Dowody) oraz demo na żywo. Zaliczone: 01, 04, 05.
