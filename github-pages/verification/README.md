# Verification toolkit

Wspólna biblioteka weryfikacji etapów 01–07. Skrypty etapów 01–05 leżą w `zadanie-NN/weryfikacja/`, a etapów w toku (06, 07) w `github-pages/verification/stage-NN/`. Opis, oczekiwane wyniki i procedura demo: `github-pages/docs/verification/` (strona „Weryfikacja" w serwisie).

- `lib.sh`, `lib-tpm.sh` — wspólny framework (ID `S<etap>-<H|V|R><n>`; H=host, V=VM/QEMU, R=RPi5).
- `run-all.sh`, `status.sh` — przebieg wszystkich etapów i zestawienie kryteriów.
- `zadanie-NN/weryfikacja/verify.sh [host|vm|rpi5]` — automatyczne kontrole etapu; kod wyjścia ≠ 0 tylko przy FAIL.
- `github-pages/scripts/check-verification-ids.sh` — spójność ID w dokumentacji i skryptach.

Dowody w repo trafiają do `zadanie-NN/dowody/` (etapy 06, 07: `github-pages/evidence/stage-NN/`). Na obrazie Yocto (`lab-verify`) skrypty leżą w `/usr/share/embedded-lab/verification/{lib.sh,stage-NN/}`, a dowody w `/data/evidence/stage-NN/`.

Wynik „AUTOMATY OK" z krokami ręcznymi to jeszcze nie zaliczenie. Etap zamyka komplet dowodów do kroków ręcznych w `zadanie-NN/dowody/` (patrz portal → Dowody) oraz demo na żywo. Zaliczone: 01–05 (ograniczenia dowodów: `zadanie-NN/README.md`).
