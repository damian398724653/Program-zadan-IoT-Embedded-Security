# Skrypty

<div class="lab-kicker">AUTOMATION // TOOLKIT</div>

Narzędzia uruchamiaj z katalogu głównego repozytorium. Przed zapisem obrazu sprawdź urządzenie docelowe.

<div class="lab-terminal">
  <div class="lab-terminal__bar"><span class="lab-terminal__dots"><i></i><i></i><i></i></span><span>iot-lab :: scripts</span><span class="lab-terminal__badge">TOOLKIT</span></div>
  <div class="lab-terminal__body">
    <div class="lab-terminal__prompt">$ ls scripts/</div>
    <ul class="lab-terminal__files">
      <li><span>Yocto.sh</span><em>Etapy 04–05 · Yocto, TPM, QEMU, LUKS</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/Yocto.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>gentoo-vm.sh / gentoo-install.sh</span><em>Etap 01 · Gentoo VM</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/scripts" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>gentoo-rpi5-flash.sh</span><em>Etap 02 · microSD</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/gentoo-rpi5-flash.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>collect-evidence.sh</span><em>Etapy 01–07 · logi systemu i sprzętu</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/collect-evidence.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>pull-evidence.sh</span><em>Etapy 04–07 · zgrywanie dowodów z RPi5</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/pull-evidence.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>verification/stage-NN/verify.sh</span><em>Etapy 01–07 · procedury weryfikacji</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/verification" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>implementation/</span><em>Etapy 06–07 · OTA (SWUpdate) i PKI</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/tree/main/implementation" target="_blank" rel="noopener">VIEW ↗</a></li>
      <li><span>check-secrets.sh</span><em>Kontrola sekretów przed commitem</em><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/scripts/check-secrets.sh" target="_blank" rel="noopener">VIEW ↗</a></li>
    </ul>
  </div>
</div>

## Yocto.sh

Skrypt przygotowuje środowisko i warstwy Yocto, sprawdza receptury, buduje obraz i uruchamia QEMU lub zapisuje obraz na wskazany nośnik. Profile: `rpi5`, `qemu-tpm`, `qemu-optee`.

```bash
./scripts/Yocto.sh check  --profile qemu-tpm   # host i zależności
./scripts/Yocto.sh layers --profile qemu-tpm   # warstwy i konfiguracja (alias: gen)
./scripts/Yocto.sh verify --profile qemu-tpm   # obecność warstw i receptur
./scripts/Yocto.sh build  --profile qemu-tpm   # obraz
./scripts/Yocto.sh run    --profile qemu-tpm   # QEMU
./scripts/Yocto.sh flash  --profile rpi5       # zapis na nośnik (destrukcyjne)
```

!!! danger "Operacje destrukcyjne"
    `flash` nadpisuje wskazany dysk. `luks-tpm-provision` formatuje partycję. Sprawdź `lsblk`, kopię danych i passphrase recovery. `DEV_LOGIN=1` jest trybem developerskim.

`Yocto.sh` nie realizuje całych etapów 06–07. OTA/SWUpdate znajduje się w `implementation/task6-ota/`, a CA/PKI/mTLS w `implementation/task7-pki/`.

## Weryfikacja i logi

Każdy etap 01–07 ma `verification/stage-NN/verify.sh`, opisany na stronach [Weryfikacja](../verification/index.md). Na RPi5 skrypty etapów 02–07 zbierają raport automatycznie; etap 01 robi to wewnątrz VM.

```bash
sudo bash scripts/collect-evidence.sh 04   # logi do evidence/stage-04/
make verify-lint                           # składnia + shellcheck + spójność ID
make secrets                               # brak kluczy w repo
```

Raporty trafiają do `evidence/stage-NN/` i są widoczne w portalu w zakładce [Dowody](../evidence/index.md). Collector jest diagnostyczny — nie provisionuje TPM ani nie formatuje dysków. Przejrzyj log przed commitem.

**Pełna kolejność testów:** [Weryfikacja](../verification/index.md).

*Twórca projektu: Damian Reclaf.*
