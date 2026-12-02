# Architektura

Jak etapy 04 i 05 składają się w jedno urządzenie: skąd się bierze zaufanie i co chroni dane.

## Łańcuch rozruchu i dane

```mermaid
flowchart TD
    subgraph NM["Bez pomiaru: firmware RPi5 nie rozszerza PCR (baseline = 0, S04-R7)"]
        FW["Firmware RPi5 (EEPROM)"] --> K["Kernel + DT + cmdline.txt"]
    end
    K --> SD["systemd"]
    SD --> MB["1. measured-boot.service<br/>mierzy pliki z /boot"]
    MB --> UL["2. luks-tpm-unlock<br/>(After=measured-boot)"]
    MB -- "PCR0 model · PCR1 config.txt, DT · PCR4 kernel · PCR5 cmdline · PCR7 stan SB" --> TPM[("TPM 2.0 SLB9672 (SPI)")]
    UL -- "unseal pod polityką PCR 0,1,4,5,7" --> TPM
    UL -->|"PCR zgodne"| DATA["/data (LUKS2) odblokowane"]
    UL -->|"PCR inne"| LOCK["LOCKED, dane zaszyfrowane<br/>recovery: passphrase"]
```

Kolejność jest wymuszona w systemd: odblokowanie startuje dopiero po pomiarze. Zmiana kernela, `cmdline.txt` albo `config.txt` zmienia PCR, więc TPM nie odda klucza.

| Warstwa | Mechanizm | Etap | Stan |
|---|---|---|---|
| Klucze sprzętowe | TPM 2.0, PKCS#11 (`tpm2-pkcs11`), klucz nieeksportowalny | 04 | ✅ RPi5 |
| Pomiar rozruchu | `measured-boot.service` → PCR 0,1,4,5,7 | 04 | ✅ RPi5, powtarzalny w 3 zimnych startach |
| Izolowane wykonanie | OP-TEE + PKCS#11 TA | 04 | ✅ QEMU ARMv8 (brak portu dla RPi5) |
| Dane w spoczynku | LUKS2, klucz w TPM pod polityką PCR, re-seal przy aktualizacji | 05 | ✅ RPi5 |
| Aktualizacje OTA, tożsamość (mTLS) | SWUpdate A/B, mini-CA | 06–07 | ⏳ testy tylko na hoście |

## Granice i ryzyka

- **Firmware RPi5 nie mierzy rozruchu.** Pomiar zaczyna się w userspace, więc atakujący z rootem może odtworzyć „dobre” PCR. Prawdziwy measured boot wymaga mierzącego firmware (UEFI, HABv4 w etapie 13).
- **Magistrala SPI do TPM** jest dostępna fizycznie i da się ją podsłuchać.
- **Hasło recovery LUKS** omija politykę PCR, więc trzeba je trzymać poza urządzeniem.
