# Notatka · etap 04 · Yocto, TPM, TEE, PKCS#11

Zbudowałem własny obraz Yocto dla RPi 5 z TPM 2.0 (Infineon SLB9672 na SPI). OP-TEE z PKCS#11 TA uruchomiłem w QEMU ARMv8, bo na RPi 5 nie ma dojrzałego portu.

## Decyzje

- **Trzy warstwy**: `meta-rpi5-bsp` (kernel, DT, overlaye), `meta-rpi5-distro` (polityki systemu), `meta-rpi5-apps` (narzędzia, weryfikacja). Zmiana płytki dotyczy tylko BSP. Profil `qemu-tpm` buduje ten sam obraz pod QEMU ARM64 (logu z tego przebiegu i porównania manifestów jeszcze nie ma w repo).
- **Pomiar przez `measured-boot.service`**: firmware RPi 5 niczego do TPM nie zapisuje (PCR przed pomiarem = 0, S04-R7), więc pliki z `/boot` mierzę po starcie systemu. To pomiar z userspace, a nie pełny measured boot. Secure boot (blokowanie niepodpisanego kodu) nie jest włączony.
- **Klucz w TPM przez `tpm2-pkcs11`**: klucz ma atrybuty `sensitive` i `never extractable`. Podpis robi TPM, a OpenSSL weryfikuje go kluczem publicznym (`Verified OK`). Te same narzędzia (`pkcs11-tool` z OpenSC, libp11) działają z PKCS#11 TA w OP-TEE.
- **OP-TEE w QEMU ARMv8**: program to dopuszcza, gdy port na RPi 5 jest niedojrzały.

## Mapa PCR 0–7

Pomiar to *extend*: `PCR = SHA-256(PCR || pomiar)`. Wartości nie da się ustawić ani cofnąć, a te same pliki dają zawsze ten sam wynik. Które zdarzenie zmieniło który PCR, pokazuje `pcr-map`. PCR zerują się dopiero po odcięciu zasilania, nie po `reboot`.

| PCR | Co mierzę | W polityce LUKS (etap 05) |
|---|---|---|
| 0 | model płytki | tak |
| 1 | `config.txt`, DT, overlaye | tak |
| 2 | nieużywany | nie |
| 3 | nieużywany | nie |
| 4 | kernel | tak |
| 5 | `cmdline.txt` | tak |
| 6 | nieużywany | nie |
| 7 | stan secure boot (`disabled`) | tak |

## TPM vs TEE

| | TPM | TEE (OP-TEE) |
|---|---|---|
| Czym jest | osobny układ | izolowana część procesora (TrustZone) |
| Własny kod | nie, stały zestaw funkcji | tak, Trusted Applications |
| Chroni przed | wyciągnięciem klucza po przejęciu systemu | dostępem Linuksa do zaufanej logiki |
| Kiedy wybrać | pomiary, pieczętowanie kluczy, tożsamość urządzenia | własna logika bezpieczeństwa, której nie da się zrobić stałymi funkcjami TPM |

## Rozważone alternatywy

- **Tylko `meta-raspberrypi`, bez własnej warstwy BSP**: prościej, ale bez kontroli nad overlayami i powtarzalności.
- **IMA (PCR 10)**: mierzy pliki po starcie systemu. To uzupełnienie, a nie zamiennik pomiaru rozruchu.

## Mini threat model (3 zdania)

Kto ma klucz urządzenia, ten może się pod nie podszyć. Klucz w TPM jest nieeksportowalny, więc nawet root nie skopiuje go na inne urządzenie. Pomiar robi jednak userspace, więc root może odtworzyć oczekiwane wartości PCR; pełny łańcuch wymaga mierzącego firmware, takiego jak UEFI albo HABv4 (etap 13).
