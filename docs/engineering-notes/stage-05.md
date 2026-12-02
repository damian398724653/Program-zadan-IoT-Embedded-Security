# Notatka · etap 05 · LUKS + TPM sealing

## Decyzje

- **LUKS2 na `/data`**, klucz zapieczętowany w TPM pod polityką **PCR 0,1,4,5,7**. Drugi slot LUKS to passphrase recovery.
- **Odblokowanie przy starcie** (`luks-tpm-unlock`): TPM oddaje klucz tylko, gdy PCR zgadzają się z polityką. Inaczej status `LOCKED` i partycja zostaje zaszyfrowana.
- **Aktualizacja z re-sealingiem** (`luks-tpm-update prepare`): przed restartem liczę przewidywane PCR dla nowego kernela/konfiguracji i pieczętuję klucz pod nie (slot `next`). Stary slot `current` zostaje na wypadek rollbacku.

## Dlaczego PCR 0,1,4,5,7

0/1 to platforma i `config.txt`/DT, 4 to kernel, 5 to `cmdline.txt`, 7 to stan Secure Boot. Sam PCR 7 nie wykryłby podmiany kernela. Wszystkie 0–7 nic nie dodają, bo 2, 3 i 6 są na RPi5 puste.

## Alternatywy

- Klucz w pliku na dysku: odrzucone, bo nie ma żadnego związku ze stanem rozruchu.
- `PolicyAuthorize` (polityka podpisana kluczem producenta zamiast stałych PCR): wygodniejsze aktualizacje we flocie. Kandydat na później.

## Mini threat model (3 zdania)

Na `/data` są klucze, certyfikaty i konfiguracja, a kradzież karty nie może ich ujawnić. Atakujący z fizycznym dostępem kopiuje kartę albo zmienia kernel lub `cmdline.txt`, żeby odblokować wolumen. Polityka PCR blokuje odblokowanie po takiej zmianie, a ryzykiem resztkowym jest słabe lub źle przechowywane hasło recovery oraz pomiar w userspace (root może odtworzyć PCR).

## Pytania „dlaczego tak"

**Co, jeśli TPM zostanie wyczyszczony albo płytka padnie?** Klucza z TPM już nie ma, więc zostaje tylko slot z passphrase. Dlatego recovery jest obowiązkowe i trzymane poza urządzeniem.

**Po co re-seal przed restartem?** Po aktualizacji PCR będą inne i stara polityka odmówi. Slot `next` jest przygotowany pod nowe wartości, więc system odblokuje się sam. W `update.log` wszystkie PCR mają wynik `ZGODNE`.

**Jak testowałeś odmowę bez psucia płytki?** `tpm2_pcrextend` na PCR5 zmienia pomiar w TPM bez ruszania `/boot`, więc TPM odmawia unseal, a restart wszystko przywraca. Zmianę kernela i `cmdline.txt` przećwiczyłem na swtpm (S05-H7 … H15).
