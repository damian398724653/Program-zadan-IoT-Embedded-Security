# Notatka · etap 04 · Yocto, TPM, TEE, PKCS#11

## Decyzje

- **Trzy warstwy**: `meta-rpi5-bsp` (maszyna, kernel, overlaye), `meta-rpi5-distro` (polityki), `meta-rpi5-apps` (obraz, narzędzia TPM, PKCS#11). Sprzęt, polityki i aplikacje zmieniają się niezależnie.
- **Measured boot w userspace** (`measured-boot.service`): firmware RPi5 niczego nie mierzy (baseline PCR = 0), więc pomiar robi usługa po starcie.
- **PKCS#11 jako wspólny interfejs**: `tpm2-pkcs11` dla TPM i PKCS#11 TA dla OP-TEE, obsługiwane tymi samymi narzędziami (OpenSC, libp11).
- **OP-TEE w QEMU ARMv8**: dla RPi5 nie ma dojrzałego portu. `meta-xt-rpi5` wymaga całego stosu Xen/Zephyr, więc odpadł.

## TPM vs TEE

**TPM** to osobny układ ze stałym zestawem operacji: klucze, PCR, polityki, NV. Nie wykonuje mojego kodu, ale przejęcie systemu nie daje dostępu do kluczy. **TEE** (OP-TEE na TrustZone) uruchamia mój własny zaufany kod (TA) w izolowanym świecie tego samego procesora. Jest elastyczne, ale zależy od firmware i izolacji SoC, a nie od osobnego układu.

Krótko: TPM do pomiarów, sealingu i tożsamości sprzętu, TEE gdy potrzebna jest własna zaufana logika.

## Mapa PCR 0–7

| PCR | Co mierzy (RPi5, `measured-boot.service`) | W polityce LUKS |
|---|---|---|
| 0 | model płytki z DT | tak |
| 1 | `config.txt`, pliki `.dtb`, overlaye | tak |
| 2 | nieużywany (brak option ROM) | nie |
| 3 | nieużywany | nie |
| 4 | obraz kernela (`kernel_2712.img`) | tak |
| 5 | `cmdline.txt` | tak |
| 6 | nieużywany | nie |
| 7 | deklaracja stanu Secure Boot | tak |

Ograniczenie: pomiar robi userspace, więc root może odtworzyć „dobre” wartości. Pełny measured boot z logiem TCG wymaga mierzącego firmware (UEFI w QEMU, HABv4 w etapie 13).

## Alternatywy

- Kernel i overlaye prosto z `meta-raspberrypi`, bez własnej warstwy BSP: prościej, ale mniej powtarzalnie.
- IMA (PCR 10): integralność plików po starcie. Dobre uzupełnienie, ale nie zastępuje pomiaru rozruchu.

## Mini threat model (3 zdania)

Klucze urządzenia i integralność rozruchu decydują o zaufaniu do urządzenia, a ich wyciek pozwala się pod nie podszyć. Atakujący z rootem albo dostępem do karty może próbować wyciągnąć klucze z dysku lub zmienić rozruch. Nieeksportowalne klucze w TPM ograniczają skutki przejęcia systemu, ale nie chronią przed podsłuchem magistrali SPI ani przed błędnym doborem PCR.

## Pytania „dlaczego tak"

**Dlaczego na RPi5 nie ma „prawdziwego” measured boot?** Firmware nie rozszerza PCR w TPM na SPI. Dowód: baseline PCR = 0 przed `measured-boot.service` (S04-R7).

**Jak udowodnisz, że klucz jest w TPM?** Atrybuty `sensitive, never extractable, local`. Podpis robi token PKCS#11 TPM, a OpenSSL weryfikuje go kluczem publicznym (`Verified OK`).

**Po co podział BSP / distro / apps?** Zmiana płytki (np. i.MX8M w etapie 13) dotyka tylko BSP, a aktualizacja aplikacji nie rusza konfiguracji kernela.

**Na co uważać:** PCR zerują się dopiero po odcięciu zasilania, nie po `reboot`. Sama obecność `tpm2_ptool` nie wystarczy, bo potrzebuje `python3-tpm2-pytss`.
