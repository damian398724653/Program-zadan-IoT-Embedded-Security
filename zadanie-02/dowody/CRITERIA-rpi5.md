# Etap 02 · poziom RPI5 · dowody wg kryteriów

Wygenerowano: 2026-12-02T00:46:03Z. Log przebiegu: verify-rpi5-20261202-004528.log

| Kryterium | Stan (ten poziom) | Kontrole | Pliki dowodowe |
|---|---|---|---|
| **C1** System bootuje na płytce | [RĘCZNE] kroki ręczne / ostrzeżenia | S02-R1 PASS; S02-R2 PASS; S02-R3 PASS; S02-R4 PASS; S02-R16 MANUAL | restart-ssh.log, verify-rpi5-19700101-000034.log, verify-rpi5-20261202-003721.log, verify-rpi5-20261202-004528.log |
| **C2** Cross-kompilacja (crossdev lub binhost) zamiast kompilowania wszystkiego na RPi — umie wyjaśnić dlaczego | [PASS] automaty | S02-R12 PASS; S02-R13 PASS; S02-R14 PASS; S02-R15 PASS; S02-R17 PASS | dlaczego-binhost.txt, verify-rpi5-19700101-000034.log, verify-rpi5-20261202-003721.log, verify-rpi5-20261202-004528.log |
| **C3** Dostęp po SSH, konto nie-root, porządek w systemie | [RĘCZNE] kroki ręczne / ostrzeżenia | S02-R5 PASS; S02-R6 PASS; S02-R7 PASS; S02-R8 PASS; S02-R9 PASS; S02-R10 PASS; S02-R11 WARN | restart-ssh.log, verify-rpi5-19700101-000034.log, verify-rpi5-20261202-003721.log, verify-rpi5-20261202-004528.log |

Uwaga: PASS dotyczy tylko kontroli uruchomionych na tym poziomie. Kryterium jest zaliczone, gdy komplet poziomów z planu testów jest na PASS, a kroki ręczne mają zapisane dowody.
