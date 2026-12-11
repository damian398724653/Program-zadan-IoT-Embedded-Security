# Skrypty

Uruchamiaj z katalogu głównego repo. Przed nagraniem obrazu sprawdź urządzenie docelowe (`lsblk`).

## Zamysł

Skrypty dzielą się na trzy grupy:

- **Budowa systemu** (`gentoo-*.sh`, `Yocto.sh` w `zadanie-NN/artefakty/`): odtwarzają cały etap od zera, więc wynik jest powtarzalny i nie zależy od ręcznych kroków. Operacje niszczące (nagranie karty, partycjonowanie) wymagają jawnego wskazania urządzenia i potwierdzenia.
- **Weryfikacja** (`zadanie-NN/weryfikacja/`, wspólna biblioteka w `github-pages/verification/`): sprawdza kryteria programu i zapisuje dowody. Opis: [Weryfikacja](../verification/index.md).
- **Kontrola repozytorium** (`github-pages/scripts/check-*.sh`, `make`): pilnuje jakości i bezpieczeństwa repo. CI uruchamia je przy każdym pushu.

Na urządzenie trafiają tylko gotowe artefakty (karta z systemem, obraz Yocto). Kompilacja i budowanie zawsze odbywają się na PC.

<div class="lab-terminal">
  <div class="lab-terminal__bar"><span class="lab-terminal__dots"><i></i><i></i><i></i></span><span>iot-lab :: scripts</span><span class="lab-terminal__badge">TOOLKIT</span></div>
  <div class="lab-terminal__body">
    <div class="lab-terminal__prompt">$ ls zadanie-*/artefakty/ zadanie-*/weryfikacja/</div>
    <ul class="lab-terminal__files">
      <li><span>gentoo-vm.sh / gentoo-install.sh</span><em>Etap 01 · Gentoo VM</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/zadanie-01/artefakty" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>gentoo-rpi5-flash.sh</span><em>Etapy 02–03 · karta microSD + narzędzia peryferiów</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-02/artefakty/gentoo-rpi5-flash.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>Yocto.sh</span><em>Etapy 04–05 · Yocto, TPM, OP-TEE, LUKS</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-04/artefakty/Yocto.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>zadanie-NN/weryfikacja/verify.sh</span><em>Etapy 01–05 · weryfikacja (06–07 i biblioteka: github-pages/verification/)</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>check-secrets.sh</span><em>CI · brak kluczy i tokenów w repo</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/github-pages/scripts/check-secrets.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
    </ul>
  </div>
</div>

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
