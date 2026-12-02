# Etap 06 · poziom HOST · dowody wg kryteriów

Wygenerowano: 2026-12-01T23:40:54Z. Log przebiegu: verify-host-20261201-234054.log

| Kryterium | Stan (ten poziom) | Kontrole | Pliki dowodowe |
|---|---|---|---|
| **C1** Urządzenie odrzuca niepodpisany lub przepodpisany złym kluczem artefakt | ✅ automaty PASS | S06-H2 PASS | verify-host-20261201-234054.log |
| **C2** Zerwanie zasilania w połowie update'u → stary slot (bootcount + watchdog w U-Boocie, automatyczny rollback — zademonstrowane) | ✅ automaty PASS | S06-H1 PASS; S06-H7 PASS | verify-host-20261201-234054.log |
| **C3** Anti-rollback: instalacja starszej wersji niż licznik — odmowa | ✅ automaty PASS | S06-H3 PASS; S06-H4 PASS; S06-H5 PASS | verify-host-20261201-234054.log |
| **C4** Dane provisioningu przeżywają upgrade | ✅ automaty PASS | S06-H6 PASS | verify-host-20261201-234054.log |

Uwaga: PASS dotyczy tylko kontroli uruchomionych na tym poziomie. Kryterium jest zaliczone, gdy komplet poziomów z planu testów jest na PASS, a kroki ręczne mają zapisane dowody.
