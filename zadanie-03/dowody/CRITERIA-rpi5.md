# Etap 03 · poziom RPI5 · dowody wg kryteriów

Wygenerowano: 2026-12-02T01:05:34Z. Log przebiegu: verify-rpi5-20261202-010453.log

| Kryterium | Stan (ten poziom) | Kontrole | Pliki dowodowe |
|---|---|---|---|
| **C1** Lista peryferiów z dowodem działania każdego (log/test) | [PASS] automaty | S03-R1 PASS; S03-R2 PASS; S03-R3 PASS; S03-R4 PASS; S03-R5 PASS; S03-R6 PASS; S03-R7 PASS; S03-R8 PASS; S03-R9 PASS; S03-R10 PASS; S03-R15 PASS | functional-proof.log, verify-rpi5-20261202-004807.log, verify-rpi5-20261202-005311.log, verify-rpi5-20261202-005556.log, verify-rpi5-20261202-005825.log, verify-rpi5-20261202-010210.log, verify-rpi5-20261202-010453.log |
| **C2** Dla min. dwóch rozumie sterownik i wpis w Device Tree | [PASS] automaty | S03-R11 PASS; S03-R12 PASS | verify-rpi5-20261202-004807.log, verify-rpi5-20261202-005311.log, verify-rpi5-20261202-005556.log, verify-rpi5-20261202-005825.log, verify-rpi5-20261202-010210.log, verify-rpi5-20261202-010453.log |
| **C3** Jedno peryferium celowo wyłączone i włączone z powrotem przez zmianę DT/konfiguracji kernela (nie raspi-config) | [RĘCZNE] kroki ręczne / ostrzeżenia | S03-R14 MANUAL | toggle-i2c-20261202-005342, verify-rpi5-20261202-004807.log, verify-rpi5-20261202-005311.log, verify-rpi5-20261202-005556.log, verify-rpi5-20261202-005825.log, verify-rpi5-20261202-010210.log, verify-rpi5-20261202-010453.log |

Uwaga: PASS dotyczy tylko kontroli uruchomionych na tym poziomie. Kryterium jest zaliczone, gdy komplet poziomów z planu testów jest na PASS, a kroki ręczne mają zapisane dowody.
