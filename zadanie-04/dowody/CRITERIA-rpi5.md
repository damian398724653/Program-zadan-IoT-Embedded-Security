# Etap 04 · poziom RPI5 · dowody wg kryteriów

Wygenerowano: 2025-06-26T08:56:04Z. Log przebiegu: verify-rpi5-20250626-085521.log

| Kryterium | Stan (ten poziom) | Kontrole | Pliki dowodowe |
|---|---|---|---|
| **C1** Własna warstwa Yocto, czysty podział BSP / distro / aplikacje; obraz buduje się powtarzalnie i odpala też pod QEMU ARM64 | — (nie dotyczy tego poziomu) |  | verify-rpi5-20250626-084453.log, verify-rpi5-20250626-084559.log, verify-rpi5-20250626-085443.log, verify-rpi5-20250626-085521.log |
| **C2** Measured boot: kolejne etapy rozszerzają PCR-y; umie pokazać i objaśnić mapę PCR 0–7 | [PASS] automaty | S04-R6 PASS; S04-R7 PASS; S04-R8 PASS; S04-R9 PASS | pcr-snapshots.txt, verify-rpi5-20250626-084453.log, verify-rpi5-20250626-084559.log, verify-rpi5-20250626-085443.log, verify-rpi5-20250626-085521.log |
| **C3** tpm2-tools + tpm2-pkcs11: klucz w TPM, podpis przez PKCS#11 | [RĘCZNE] kroki ręczne / ostrzeżenia | S04-R11 MANUAL | pkcs11-tpm.log, verify-rpi5-20250626-084453.log, verify-rpi5-20250626-084559.log, verify-rpi5-20250626-085443.log, verify-rpi5-20250626-085521.log |
| **C4** OP-TEE (RPi lub QEMU ARMv8): xtest przechodzi; PKCS#11 TA spięte z libp11/OpenSC | [RĘCZNE] kroki ręczne / ostrzeżenia | S04-R13 WARN | verify-rpi5-20250626-084453.log, verify-rpi5-20250626-084559.log, verify-rpi5-20250626-085443.log, verify-rpi5-20250626-085521.log |
| **C5** Notatka: TPM vs TEE — co chroni przed czym, kiedy który | — (nie dotyczy tego poziomu) |  | verify-rpi5-20250626-084453.log, verify-rpi5-20250626-084559.log, verify-rpi5-20250626-085443.log, verify-rpi5-20250626-085521.log |

Uwaga: PASS dotyczy tylko kontroli uruchomionych na tym poziomie. Kryterium jest zaliczone, gdy komplet poziomów z planu testów jest na PASS, a kroki ręczne mają zapisane dowody.
