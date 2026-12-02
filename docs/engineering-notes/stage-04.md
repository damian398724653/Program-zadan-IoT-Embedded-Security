# Notatka · etap 04 · Yocto, TPM, TEE, PKCS#11

**Podsumowanie:** zbudowano własny obraz Yocto dla RPi 5 z modułem TPM 2.0. TPM rejestruje pomiary plików rozruchowych, przechowuje nieeksportowalny klucz i wykonuje nim podpisy przez PKCS#11. OP-TEE z PKCS#11 TA uruchomiono w QEMU ARMv8 ze względu na brak dojrzałego portu dla RPi 5.

## Pojęcia

- **Yocto**: system budowania własnej dystrybucji Linuksa z warstw (`meta-*`).
- **TPM**: dedykowany układ do bezpiecznego przechowywania kluczy i pomiarów.
- **PCR**: rejestry TPM, do których pomiary są dołączane operacją *extend*. Wartości nie można cofnąć ani ustawić bezpośrednio, a te same pliki dają te same wartości.
- **TEE / OP-TEE**: izolowane środowisko wykonawcze procesora, w którym działają zaufane aplikacje (TA), odseparowane od systemu Linux.
- **PKCS#11**: standardowy interfejs dostępu do kluczy w sprzęcie, wspólny dla TPM i OP-TEE.

## Decyzje

- **Trzy warstwy**: `meta-rpi5-bsp` (sprzęt), `meta-rpi5-distro` (polityki systemu), `meta-rpi5-apps` (oprogramowanie). Zmiana platformy sprzętowej dotyczy wyłącznie warstwy BSP.
- **Pomiar wykonywany przez `measured-boot.service`**: firmware RPi 5 nie rozszerza PCR, co potwierdza zerowy stan rejestrów przed pomiarem (S04-R7).
- **OP-TEE w QEMU ARMv8**: brak dojrzałego portu dla RPi 5. Program dopuszcza takie rozwiązanie.

## TPM vs TEE

| | TPM | TEE (OP-TEE) |
|---|---|---|
| Charakter | osobny układ sprzętowy | izolowana część procesora |
| Własny kod | nie, stały zestaw funkcji | tak, zaufane aplikacje (TA) |
| Chroni przed | przejęciem systemu: klucz nie opuszcza układu | dostępem systemu Linux do zaufanej logiki |
| Zastosowanie | pomiary, pieczętowanie kluczy, tożsamość urządzenia | własna logika bezpieczeństwa |

## Mapa PCR 0–7 na RPi 5

| PCR | Mierzony element | W polityce LUKS |
|---|---|---|
| 0 | model płytki | tak |
| 1 | `config.txt`, pliki DT, overlaye | tak |
| 2 | nieużywany | nie |
| 3 | nieużywany | nie |
| 4 | jądro | tak |
| 5 | `cmdline.txt` | tak |
| 6 | nieużywany | nie |
| 7 | stan Secure Boot | tak |

## Rozważone alternatywy

- **Brak własnej warstwy BSP** (wyłącznie `meta-raspberrypi`): prostsza konfiguracja kosztem powtarzalności.
- **IMA (PCR 10)**: pomiar plików po starcie systemu. Uzupełnienie, a nie zamiennik pomiaru rozruchu.

## Mini threat model (3 zdania)

Klucz urządzenia potwierdza jego tożsamość, a jego ujawnienie umożliwia podszycie się pod urządzenie. Atakujący z dostępem do nośnika lub uprawnieniami root może próbować odczytać klucz albo zmodyfikować pliki rozruchowe. Nieeksportowalny klucz w TPM uniemożliwia jego skopiowanie, jednak pomiar realizowany w przestrzeni użytkownika nie chroni przed atakującym z uprawnieniami root.

## Pytania „dlaczego tak”

**Dlaczego na RPi 5 nie ma pełnego measured boot?** Firmware nie zapisuje pomiarów do TPM. Pomiar wykonuje usługa po starcie systemu, więc użytkownik root mógłby odtworzyć oczekiwane wartości. Pełny measured boot wymaga mierzącego firmware, np. UEFI lub HABv4 (etap 13).

**Jak wykazać, że klucz znajduje się w TPM?** Klucz ma atrybuty `sensitive` i `never extractable`. Podpis wykonuje TPM, a OpenSSL weryfikuje go kluczem publicznym (`Verified OK`).

**Uwagi wdrożeniowe:** PCR są zerowane dopiero po odcięciu zasilania, a nie po `reboot`. `tpm2_ptool` wymaga w obrazie pakietu `python3-tpm2-pytss`.
