# Skrypty

Uruchamiaj z katalogu głównego repo. Przed nagraniem obrazu sprawdź urządzenie docelowe (`lsblk`).

## Zamysł

Skrypty dzielą się na trzy grupy:

- **Budowa systemu** (`gentoo-*.sh`, `Yocto.sh` w `zadanie-NN/artefakty/`): odtwarzają cały etap od zera, więc wynik jest powtarzalny i nie zależy od ręcznych kroków. Operacje niszczące (nagranie karty, partycjonowanie) wymagają jawnego wskazania urządzenia i potwierdzenia.
- **Weryfikacja** (`zadanie-NN/weryfikacja/`, wspólna biblioteka w `github-pages/verification/`): sprawdza kryteria programu i zapisuje dowody. Opis: [Weryfikacja](../verification/index.md).
- **Kontrola repozytorium** (`github-pages/scripts/check-*.sh`, `make`): pilnuje jakości i bezpieczeństwa repo. CI uruchamia je przy każdym pushu.

Na urządzenie trafiają tylko gotowe artefakty (karta z systemem, obraz Yocto). Kompilacja i budowanie zawsze odbywają się na PC.

| Skrypt | Etap |
|---|---|
| [`gentoo-vm.sh`, `gentoo-install.sh`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/zadanie-01/artefakty) | 01 · Gentoo VM |
| [`gentoo-rpi5-flash.sh`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-02/artefakty/gentoo-rpi5-flash.sh) | 02–03 · karta microSD i narzędzia peryferiów |
| [`Yocto.sh`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/artefakty/Yocto.sh) | 04–05 · Yocto, TPM, OP-TEE, LUKS |
| `zadanie-NN/weryfikacja/verify.sh` | 01–05 · weryfikacja (06–07 i biblioteka: [`github-pages/verification/`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/github-pages/verification)) |
| [`check-*.sh`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/github-pages/scripts) | CI · kontrole repo |

## Yocto.sh

Profile: `rpi5` (płytka), `qemu-tpm` (QEMU ARM64 + swtpm), `qemu-optee` (QEMU ARMv8 + OP-TEE).

```bash
# NA PC (host Ubuntu 24.04, katalog repo)
./zadanie-04/artefakty/Yocto.sh check  --profile rpi5    # zależności hosta
./zadanie-04/artefakty/Yocto.sh layers --profile rpi5    # warstwy i konfiguracja
./zadanie-04/artefakty/Yocto.sh build  --profile rpi5    # obraz
./zadanie-04/artefakty/Yocto.sh run    --profile qemu-tpm
./zadanie-04/artefakty/Yocto.sh flash  --profile rpi5    # nagranie karty (kasuje urządzenie)
```

!!! danger "`flash` nadpisuje wskazany dysk, a `luks-tpm-provision` formatuje partycję danych."

## Kontrole repo (CI)

```bash
# NA PC (katalog repo); te same kroki wykonuje CI przy każdym pushu
make lint          # shellcheck
make verify-lint   # składnia skryptów weryfikacji + zgodność ID z dokumentacją
make secrets       # brak kluczy prywatnych, tokenów, PIN-ów
make test          # testy hostowe etapów 06–07 (SoftHSM)
```
