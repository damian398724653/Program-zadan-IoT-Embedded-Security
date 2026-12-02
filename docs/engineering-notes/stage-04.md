# Notatka · etap 04 · Yocto, TPM, TEE, PKCS#11

**W skrócie:** zbudowałem własny system w Yocto dla RPi5 z modułem TPM. TPM zapisuje „odciski” plików startowych (pomiary), trzyma klucz, którego nie da się wyciągnąć, i podpisuje nim dane. OP-TEE z PKCS#11 uruchomiłem w QEMU, bo dla RPi5 nie ma gotowego portu.

## Pojęcia

- **Yocto**: system do budowania własnej dystrybucji Linuksa z warstw (`meta-*`).
- **TPM**: mały, osobny układ do bezpiecznego przechowywania kluczy i pomiarów.
- **PCR**: rejestry w TPM. Każdy pomiar „dokleja” skrót pliku do rejestru, a wyniku nie da się cofnąć ani ustawić ręcznie. Te same pliki dają te same wartości.
- **TEE / OP-TEE**: odizolowana część procesora, w której działa zaufany kod (TA), oddzielony od zwykłego Linuksa.
- **PKCS#11**: standardowy interfejs do kluczy w sprzęcie. Te same narzędzia działają z TPM i z OP-TEE.

## Decyzje

- **Trzy warstwy**: `meta-rpi5-bsp` (sprzęt), `meta-rpi5-distro` (ustawienia systemu), `meta-rpi5-apps` (programy). Zmiana płytki dotyka tylko jednej warstwy.
- **Pomiar robi `measured-boot.service`**, bo firmware RPi5 sam niczego nie mierzy (wszystkie PCR są na starcie zerowe).
- **OP-TEE w QEMU ARMv8**, bo dla RPi5 nie ma dojrzałego portu. Program na to pozwala.

## TPM vs TEE

| | TPM | TEE (OP-TEE) |
|---|---|---|
| Co to jest | osobny układ | wydzielona część procesora |
| Czy uruchamia mój kod | nie, ma stałe funkcje | tak, własne TA |
| Przed czym chroni | przejęciem systemu: klucz nie wyjdzie z układu | dostępem zwykłego Linuksa do zaufanej logiki |
| Kiedy go wybrać | pomiary, pieczętowanie kluczy, tożsamość urządzenia | własny zaufany kod (np. obsługa kluczy z logiką) |

## Mapa PCR 0–7 na RPi5

| PCR | Co jest mierzone | W polityce LUKS |
|---|---|---|
| 0 | model płytki | tak |
| 1 | `config.txt`, pliki DT, overlaye | tak |
| 2 | nieużywany | nie |
| 3 | nieużywany | nie |
| 4 | kernel | tak |
| 5 | `cmdline.txt` | tak |
| 6 | nieużywany | nie |
| 7 | stan Secure Boot | tak |

## Alternatywy

- **Bez własnej warstwy BSP** (tylko `meta-raspberrypi`): prościej, ale trudniej powtórzyć build.
- **IMA (PCR 10)**: mierzy pliki już po starcie systemu. Dobre uzupełnienie, ale nie zastępuje pomiaru rozruchu.

## Mini threat model (3 zdania)

Klucz urządzenia potwierdza jego tożsamość, a jego wyciek pozwala się pod nie podszyć. Atakujący z dostępem do karty albo z uprawnieniami roota może próbować wyciągnąć klucz z dysku lub zmienić pliki startowe. Klucz w TPM jest nieeksportowalny, więc nie da się go skopiować, ale pomiar w userspace nie chroni przed atakującym, który już ma roota.

## Pytania „dlaczego tak”

**Czemu na RPi5 nie ma pełnego measured boot?** Firmware nie zapisuje pomiarów do TPM. Robi to dopiero usługa po starcie systemu, więc root mógłby odtworzyć „dobre” wartości. Pełny measured boot wymaga mierzącego firmware, np. UEFI albo HABv4 (etap 13).

**Jak pokażesz, że klucz jest w TPM?** Ma atrybuty `sensitive` i `never extractable`. Podpis robi TPM, a OpenSSL sprawdza go kluczem publicznym i wypisuje `Verified OK`.

**Na co uważać w praktyce:** PCR zerują się dopiero po odcięciu zasilania, nie po zwykłym `reboot`. `tpm2_ptool` nie zadziała bez `python3-tpm2-pytss`.
