---
stage: 1
level: FOUNDATION
group: Fundament
state: success
---
# 01 · Gentoo Linux na maszynie wirtualnej

!!! success "SUCCESS · VM: PASS 14 / FAIL 0 · [dowody](../evidence/stage-01.md)"

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 01</span><span class="lab-source-panel__state">SOURCE MAP</span></div>

  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">zadanie-01/artefakty/gentoo-vm.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-01/artefakty/gentoo-vm.sh" target="_blank" rel="noopener">Skrypty VM i instalator Gentoo ↗</a></li>
      <li><span class="lab-source-panel__path">zadanie-01/artefakty/gentoo-install.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-01/artefakty/gentoo-install.sh" target="_blank" rel="noopener">Instalator systemu ↗</a></li>
    </ul>
  </div>
</div>

## Jak to działa

Ubuntu 24.04 z KVM/libvirt → Gentoo minimal ISO → Stage 3 (OpenRC) → Portage → własny kernel `gentoo-sources` uruchamiany jako EFI stub. VM: 6 GiB RAM, 4 vCPU, dysk qcow2 40 GiB, VirtIO, UEFI.

```bash
# NA PC (host Ubuntu, katalog repo)
zadanie-01/artefakty/gentoo-vm.sh deps && zadanie-01/artefakty/gentoo-vm.sh iso && zadanie-01/artefakty/gentoo-vm.sh create
zadanie-01/artefakty/gentoo-vm.sh serve                     # w drugim terminalu: serwer HTTP z instalatorem

# W VM (start z Gentoo minimal ISO, jako root)
curl -O http://192.168.122.1:8000/gentoo-install.sh && bash gentoo-install.sh

# NA PC (po instalacji)
zadanie-01/artefakty/gentoo-vm.sh finish                    # start VM z dysku
```

- `make.conf`: `-O2 -pipe -march=native`, USE bez grafiki, dźwięku, drukowania i Bluetooth.
- Kernel: `defconfig` + `kvm_guest.config`, VirtIO, ext4 i EFI_STUB wbudowane (`=y`), sufiks `-gentoo-lab`.

!!! warning "Instalator kasuje `/dev/vda` w VM. Nie uruchamiaj go na hoście."

## Kryteria ukończenia

Procedura: [Weryfikacja etapu 01](../verification/stage-01.md).

- [x] Skrypty przygotowują VM i instalują własny kernel: `gentoo-vm.sh` + `gentoo-install.sh`, instalacja wykonana.
- [x] System uruchamia się z własnego kernela: S01-V3 … V7 PASS, `BOOTX64.EFI == /boot/vmlinuz-$(uname -r)` ([log](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/zadanie-01/dowody/verify-vm-20261201-211734.log)).
- [x] Świadomy wybór profilu i USE flags: S01-V2, V8 … V11 PASS, uzasadnienie w [notatce](../engineering-notes/stage-01.md#decyzje).
- [x] Notatka etapu: Gentoo (source-based) vs dystrybucje binarne. Zobacz [notatkę 01](../engineering-notes/stage-01.md).

<!-- stage-evidence -->

[Notatka projektowa](../engineering-notes/stage-01.md)
