# Skrypty

Uruchamiaj z katalogu głównego repo. Przed nagraniem obrazu sprawdź urządzenie docelowe (`lsblk`).

<div class="lab-terminal">
  <div class="lab-terminal__bar"><span class="lab-terminal__dots"><i></i><i></i><i></i></span><span>iot-lab :: scripts</span><span class="lab-terminal__badge">TOOLKIT</span></div>
  <div class="lab-terminal__body">
    <div class="lab-terminal__prompt">$ ls scripts/ verification/</div>
    <ul class="lab-terminal__files">
      <li><span>gentoo-vm.sh / gentoo-install.sh</span><em>Etap 01 · Gentoo VM</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/scripts" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>gentoo-rpi5-flash.sh</span><em>Etapy 02–03 · karta microSD + narzędzia peryferiów</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/gentoo-rpi5-flash.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>Yocto.sh</span><em>Etapy 04–05 · Yocto, TPM, OP-TEE, LUKS</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/Yocto.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>verification/stage-NN/verify.sh</span><em>Etapy 01–07 · weryfikacja</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/verification" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>check-secrets.sh</span><em>CI · brak kluczy i tokenów w repo</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/check-secrets.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
    </ul>
  </div>
</div>

## Yocto.sh

Profile: `rpi5` (płytka), `qemu-tpm` (QEMU ARM64 + swtpm), `qemu-optee` (QEMU ARMv8 + OP-TEE).

```bash
./scripts/Yocto.sh check  --profile rpi5    # zależności hosta
./scripts/Yocto.sh layers --profile rpi5    # warstwy i konfiguracja
./scripts/Yocto.sh build  --profile rpi5    # obraz
./scripts/Yocto.sh run    --profile qemu-tpm
./scripts/Yocto.sh flash  --profile rpi5    # nagranie karty (kasuje urządzenie)
```

!!! danger "`flash` nadpisuje wskazany dysk, a `luks-tpm-provision` formatuje partycję danych."

## Kontrole repo (CI)

```bash
make lint          # shellcheck
make verify-lint   # składnia skryptów weryfikacji + zgodność ID z dokumentacją
make secrets       # brak kluczy prywatnych, tokenów, PIN-ów
make test          # testy hostowe etapów 06–07 (SoftHSM)
```
