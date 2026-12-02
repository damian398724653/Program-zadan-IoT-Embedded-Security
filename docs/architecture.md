# Architektura i granice zaufania

<div class="lab-kicker">SYSTEM VIEW // TRUST CHAIN // WHAT IS PROVEN AND WHAT IS NOT</div>

Strona łączy etapy 04–07 w jeden obraz: skąd bierze się zaufanie do urządzenia, co chroni dane, jak bezpiecznie wymieniać oprogramowanie i jak urządzenie dowodzi swojej tożsamości. Przy każdym elemencie podano **status weryfikacji** zgodny z [Weryfikacją](verification/index.md) i [Dowodami](evidence/index.md).

## Warstwy zaufania

| Warstwa | Mechanizm | Etap | Status |
|---|---|---|---|
| Sprzętowy korzeń kluczy | TPM 2.0 (SLB9672, SPI) | 04 | ✅ RPi5: `/dev/tpmrm0`, PKCS#11, klucz nieeksportowalny |
| Pomiar rozruchu (PCR 0–7) | `measured-boot.service` (userspace) | 04 | ✅ RPi5: mapa PCR, powtarzalność w 3 zimnych startach |
| Izolowane wykonanie | OP-TEE / TrustZone | 04, 08 | ✅ QEMU ARMv8: `xtest` 0 błędów, PKCS#11 TA · RPi5: brak portu |
| Szyfrowanie danych | LUKS2, klucz w TPM pod polityką PCR 0,1,4,5,7 | 05 | ✅ RPi5: auto-unlock, odmowa, recovery, re-sealing |
| Aktualizacje | SWUpdate, podpis CMS, A/B + rescue | 06 | ⏳ HOST: podpis i model PASS; brak testu SWUpdate/U-Boot na sprzęcie |
| Anti-rollback | licznik NV w TPM | 06 | ⏳ HOST: logika PASS; niesprawdzony na TPM NV |
| Tożsamość urządzenia | klucz w TPM (PKCS#11), mini-CA, mTLS | 07 | ⏳ HOST (SoftHSM): 16 × PASS; brak przebiegu `BACKEND=tpm` |

## Łańcuch rozruchu i dane w spoczynku

```mermaid
flowchart TD
    FW["Firmware RPi5 (EEPROM + start.elf)"] --> UB["U-Boot (boot.scr, bootcount)"]
    UB -->|"slot A/B/rescue"| K["Kernel + DT + cmdline"]
    K --> SD["systemd"]
    SD --> OC["ota-confirm.service"]
    SD --> LK["luks-tpm-provision / unseal"]
    TPM[("TPM 2.0\nPCR, NV, klucze")]
    LK -- "unseal pod polityką PCR" --> TPM
    LK --> DATA["/data (LUKS2)"]
    OC -- "licznik anti-rollback" --> TPM
    DATA --> PKI["store tpm2-pkcs11, certyfikaty"]
    DATA --> PROV["dane provisioningowe"]
```

### Kto mierzy rozruch? (problem rozwiązany)

Firmware Raspberry Pi **nie rozszerza PCR w module TPM** na SPI. Potwierdza to kontrola S04-R7: baseline PCR przed pomiarem = 0. To tłumaczyło pierwotnie nieudany test odmowy LUKS. Wybrane rozwiązanie:

1. **Pomiar w userspace** (`measured-boot.service`, wdrożony): model platformy → PCR0, `config.txt`/DTB/overlaye → PCR1, kernel → PCR4, `cmdline.txt` → PCR5, deklaracja stanu Secure Boot → PCR7. Polityka LUKS opiera się na PCR 0,1,4,5,7. Po wdrożeniu odmowa działa (S05-R13 PASS na RPi5, S05-H7 … H9 na swtpm).
2. **Ryzyko resztkowe:** root może odtworzyć zaufane pomiary (S05-H16, świadomy WARN). Na platformie z mierzącym firmware (UEFI, HABv4 w etapie 13) łańcuch zaczyna się przed systemem.
3. **Alternatywy na przyszłość:** IMA (PCR 10) dla integralności plików po starcie; QEMU ARM64 + edk2 dla pełnego measured boot z logiem TCG.

## Cykl życia aktualizacji (U-Boot)

Odwzorowanie `boot.cmd.in`; zachowanie zasymulowane w `implementation/task6-ota/tools/model-bootlogic.py` (nie testowane w U-Boot).

```mermaid
stateDiagram-v2
    [*] --> Boot
    Boot --> Count: bootcount++
    Count --> SlotAB: bootcount <= limit
    Count --> Rollback: bootcount > limit i upgrade_available=1
    Count --> Rescue: bootcount > limit i brak aktualizacji
    Rollback --> SlotAB: przełącz na poprzedni slot, upgrade_available=0
    SlotAB --> Confirm: start systemu zdrowy
    SlotAB --> Boot: awaria lub watchdog reset
    Confirm --> [*]: bootcount=0, licznik TPM podniesiony
    Rescue --> [*]: tryb naprawy, bez potwierdzania
```

Kluczowe niezmienniki: stan (`bootcount`) jest zapisywany **przed** startem kernela; licznik anti-rollback rośnie dopiero po potwierdzeniu zdrowego startu; partycja `/data` nie jest ruszana przez aktualizację.

## Tożsamość urządzenia i mTLS

```mermaid
sequenceDiagram
    participant D as Urządzenie
    participant T as TPM (PKCS#11)
    participant CA as Mini-CA (host)
    participant S as Broker MQTT / REST API
    D->>T: generuj klucz ECC P-256 (nieeksportowalny)
    D->>T: podpisz CSR
    D->>CA: CSR
    CA-->>D: certyfikat (30 dni)
    D->>S: mTLS, klucz w TPM podpisuje handshake
    S->>S: ACL wg CN, sprawdzenie CRL
    Note over D,CA: rotacja: nowy klucz i CSR, atomowa zmiana symlinku, stary cert ważny do wygaśnięcia
    CA-->>S: ca.crl po odwołaniu (SIGHUP, bez restartu)
```

## Granice zaufania i ryzyka resztkowe

- **Host budujący i klucz podpisujący OTA** są najwyższą wartością: kompromitacja = kontrola nad flotą. Klucz musi leżeć w tokenie sprzętowym (TPM/HSM), a nie w SoftHSM, poza środowiskiem deweloperskim.
- **Fizyczny dostęp** do RPi: magistralę SPI do TPM da się podsłuchać, a pomiar w userspace nie chroni przed atakującym z rootem lub z możliwością podmiany karty i pomiarów. Odblokowanie LUKS jest powiązane ze stanem plików rozruchowych, ale nie z niezmiennym firmware.
- **Passphrase odzyskiwania** jest obejściem polityki PCR — przechowywać osobno od urządzenia.
- **Hasło ownera TPM** jest dziś puste (`ota-counter`); w produkcji ustawić je i trzymać poza obrazem.
- **Testy HOST PKI/OTA** (SoftHSM) potwierdzają przepływ, nie ochronę sprzętową klucza. Ochronę sprzętową klucza na TPM potwierdza etap 04 (PKCS#11, `never extractable`).
