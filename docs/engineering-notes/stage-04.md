# Engineering Note 04 — Yocto security architecture: TPM vs TEE

- **Powiązany etap:** Yocto, TPM, TEE i PKCS#11
- **Data:** 2026-11-26

## Kontekst i cel

Obraz Yocto dla RPi5 z własnymi warstwami (BSP/distro/apps), TPM 2.0 (SLB9672 po SPI), docelowo OP-TEE i PKCS#11 nad TPM oraz TEE.

## Decyzje projektowe

- Podział na `meta-rpi5-bsp`, `meta-rpi5-distro`, `meta-rpi5-apps` — hardware i kernel oddzielone od polityk i aplikacji.
- TPM dla kluczy związanych z platformą i stanem rozruchu (pomiary w PCR, sealing, klucze nieeksportowalne); TEE dla kodu wykonywanego w izolowanym świecie (Trusted Applications).
- PKCS#11 jako wspólny interfejs: `tpm2-pkcs11` dla TPM, a dla TEE PKCS#11 TA używane przez libp11/OpenSC.

**Różnica TPM vs TEE.** TPM to osobny układ o ustalonym zestawie operacji (klucze, PCR, polityki, NV), odporny na kompromitację systemu operacyjnego, ale nie wykonuje własnego kodu. TEE (OP-TEE na ARM TrustZone) uruchamia dowolny kod w Secure World na tym samym SoC: jest elastyczne i szybkie, ale zależy od poprawności firmware i izolacji SoC, a nie od oddzielnego układu.

## Mapa PCR 0–7 (tabela referencyjna)

| PCR | Zawartość | Na RPi5 (userspace `measured-boot`) | Na QEMU/UEFI |
|---|---|---|---|
| 0 | Firmware / kod rozruchu | EEPROM bootloadera (wersja) | firmware OVMF |
| 1 | Konfiguracja firmware | `config.txt`, overlaye | zmienne konfiguracji |
| 2 | Kod rozszerzeń (option ROM) | nieużywany | drivery UEFI |
| 3 | Konfiguracja rozszerzeń | nieużywany | konfiguracja driverów |
| 4 | Bootloader / kernel | kernel image | boot manager / bootloader |
| 5 | Konfiguracja bootloadera | `cmdline.txt` | GPT, konfiguracja bootloadera |
| 6 | Zależne od platformy | nieużywany | zdarzenia wake/platforma |
| 7 | Secure Boot | brak UEFI Secure Boot → nie dotyczy | stan klucza SB (PK/KEK/db) |

Ograniczenie: na RPi5 pomiary robi userspace, więc root może odtworzyć wartości (patrz weryfikacja 05, S05-H16); pełny measured boot z logiem TCG pokazujemy na QEMU/UEFI.

## Rozważone alternatywy

Kernel i overlaye z `meta-raspberrypi` bez własnej warstwy BSP (prostsze, mniej powtarzalne). Warstwa `meta-xt-rpi5` dla OP-TEE odrzucona: wymaga pełnego stosu Xen/Zephyr/DomD. TEE w QEMU ARMv8 jako zapasowa ścieżka, gdy port OP-TEE na RPi5 okaże się niedojrzały.

## Mini threat model — 3 zdania

1. **Zasoby i wpływ:** Klucze urządzenia i integralność łańcucha rozruchu decydują o zaufaniu do całej floty, a ich wyciek umożliwia podszycie się pod urządzenie.
2. **Aktor zagrożenia i ścieżka ataku:** Atakujący z dostępem do systemu plików lub konta root może próbować wyciągnąć klucze z dysku lub zmodyfikować rozruch.
3. **Zabezpieczenia i ryzyko resztkowe:** Izolacja TPM i nieeksportowalne klucze ograniczają skutki kompromitacji systemu, ale nie chronią przed błędami konfiguracji PCR ani atakami fizycznymi na magistralę SPI.

## Weryfikacja i dowody

Wszystkie kryteria mają dowody: [Dowody · etap 04](../evidence/stage-04.md).

- RPi5 + TPM: S04-R1 … R12 PASS (TPM, mapa PCR 0–7, `tpm2_ptool`, podpis PKCS#11 kluczem z TPM, powtarzalność PCR w 3 zimnych startach).
- QEMU ARMv8: OP-TEE 4.1, `xtest` regression+pkcs11 dało 136 przypadków i 0 błędów; PKCS#11 TA przez OpenSC.
- S04-R13 (WARN): brak portu OP-TEE dla RPi5 to świadoma decyzja (patrz alternatywy).

## Demo (30 min)

1. `verify.sh vm`: PCR 0–7, event log i omówienie mapy (8 min).
2. Podpis przez PKCS#11 z kluczem w TPM (4 min).
3. `xtest` w QEMU i PKCS#11 TA (5 min).
4. RPi5: `pcr-snapshot.sh` po restarcie i zmiana `cmdline.txt` → inny PCR5 (5 min).
5. Struktura warstw: `bitbake-layers show-layers` (3 min).
6. Pytania (5 min).

## Pytania „dlaczego tak"

**1. Co chroni TPM, a co TEE — przed jakim atakującym i kiedy wybrać które?**

TPM to osobny układ: przechowuje klucze i pomiary (PCR), pieczętuje sekrety pod stan systemu i chroni je przed atakującym, który przejął OS, ale nie wykonuje naszego kodu. TEE (OP-TEE) to izolowany świat procesora, w którym uruchamiamy własny zaufany kod (TA) i trzymamy logikę/klucze z dala od systemu głównego, ale współdzieli on SoC, więc słabiej broni przed atakiem fizycznym. TPM wybieram do pomiarów, sealingu i tożsamości sprzętowej, TEE gdy potrzebuję własnej zaufanej logiki.

**2. Dlaczego na RPi5 nie ma „prawdziwego" measured boot z PCR 0–7?**

Firmware RPi nie rozszerza PCR w TPM, więc pomiary wykonuje usługa w userspace po starcie systemu. Root może więc odtworzyć zaufane skróty i podstawić je do PCR (pokazuje to test S05-H16), przez co PCR nie dowodzą nienaruszonego rozruchu przed startem OS. Pełny measured boot (z logiem TCG) pokazujemy na QEMU/UEFI.

**3. Dlaczego podział BSP / distro / aplikacje?**

Każda warstwa ma inny cykl zmian i właściciela: BSP zależy od sprzętu, distro od polityk bezpieczeństwa, aplikacje od produktu. Przy jednej warstwie zmiana płytki wymagałaby przepisywania polityk, a aktualizacja aplikacji dotykałaby konfiguracji kernela; rozdział daje powtarzalny build i łatwe przeniesienie na inny sprzęt (np. i.MX8M w etapie 13).

## Wnioski i dalsze działania

- Moduł TPM okazał się uszkodzony (objaw: `tpm_tis_spi` -110). Przed głębokim debugowaniem DT warto sprawdzić sprzęt na drugim egzemplarzu.
- `tpm2_ptool` wymaga w obrazie nie tylko `tpm2-pkcs11-tools`, ale też `python3-tpm2-pytss` i zależności. Sama obecność binarki nie wystarcza, dlatego kontrola uruchamia `tpm2_ptool --help`.
- Pomiar w userspace wymaga czystego startu: PCR zerują się dopiero po odcięciu zasilania, nie po `reboot`.
- Dalej: OP-TEE na sprzęcie z dojrzałym portem (i.MX8M, etap 13) i własna TA (etap 08).

## Źródła

Dokumentacja TCG TPM 2.0, tpm2-pkcs11, OP-TEE, meta-raspberrypi, Infineon SLB9672.
