# Etap 01 · poziom VM · dowody wg kryteriów

Wygenerowano: 2026-12-01T21:18:38Z. Log przebiegu: verify-vm-20261201-211734.log

| Kryterium | Stan (ten poziom) | Kontrole | Pliki dowodowe |
|---|---|---|---|
| **C1** System bootuje się z własnoręcznie skompilowanego kernela | ✅ automaty PASS | S01-V3 PASS; S01-V4 PASS; S01-V5 PASS; S01-V6 PASS; S01-V7 PASS | snapshot-vm.log, verify-vm-20261201-211734.log |
| **C2** Świadomy wybór profilu i USE flags (umie uzasadnić) | ✅ automaty PASS | S01-V2 PASS; S01-V8 PASS; S01-V9 PASS; S01-V10 PASS; S01-V11 PASS | snapshot-vm.log, verify-vm-20261201-211734.log |
| **C3** Notatka: source-based vs binarne i co z tego dla embedded | — (nie dotyczy tego poziomu) |  | verify-vm-20261201-211734.log |

Uwaga: PASS dotyczy tylko kontroli uruchomionych na tym poziomie. Kryterium jest zaliczone, gdy komplet poziomów z planu testów jest na PASS, a kroki ręczne mają zapisane dowody.
