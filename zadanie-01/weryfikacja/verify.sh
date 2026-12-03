#!/usr/bin/env bash
# Etap 01 - Gentoo na VM (KVM). Poziomy: host (Ubuntu 24.04), vm (wewnątrz gościa). RPi5: N/D.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# biblioteka: w repo github-pages/verification/, na urządzeniu katalog wyżej (/usr/share/embedded-lab/verification/)
LIB="$HERE/../../github-pages/verification"; [[ -r $LIB/lib.sh ]] || LIB="$HERE/.."
# shellcheck source=../../github-pages/verification/lib.sh
source "$LIB/lib.sh"
vf_begin 01 "$@"
# kryteria programu -> kontrole i pliki dowodowe (CRITERIA-<poziom>.md)
vf_criterion C1 'System bootuje się z własnoręcznie skompilowanego kernela' 'S01-V3 S01-V4 S01-V5 S01-V6 S01-V7 S01-H7' 'uname-vm.log snapshot-vm.log'
vf_criterion C2 'Świadomy wybór profilu i USE flags (umie uzasadnić)' 'S01-V2 S01-V8 S01-V9 S01-V10 S01-V11' 'snapshot-vm.log'
vf_criterion C3 'Notatka: source-based vs binarne i co z tego dla embedded' 'S01-H8' ''
VM_NAME="${VM_NAME:-$(sed -n 's/^VM="\${VM:-\([^}]*\)}".*/\1/p' "$VF_ROOT/zadanie-01/artefakty/gentoo-vm.sh" | head -1)}"; VM_NAME="${VM_NAME:-gentoo-vm}"
NOTE="$VF_ROOT/zadanie-01/notatka.md"

# ---- tryb prowadzony (--guided) ----
vf_prefill VM_SSH "Adres SSH gościa Gentoo (np. lab@192.168.122.50) - do dowodu uruchomienia własnego kernela"
if (( VF_GUIDED )) && [[ -n "${VM_SSH:-}" && $VF_LEVEL == host ]]; then
  vf_run_log uname-vm.log bash -c "ssh -o ConnectTimeout=8 '$VM_SSH' 'uname -a; cat /etc/gentoo-release; eselect profile show' 2>&1" >/dev/null 2>&1 || true
fi
guided_S01_V15() {
  vf_info "Zbieram snapshot stanu gościa (uname, profil, release, USE, kernel, mounty) do snapshot-vm.log."
  vf_info "Pytania 'dlaczego' (profil, USE, kernel) omawiasz ustnie - patrz notatka etapu."
  vf_confirm "Zebrać snapshot?" || return 2
  vf_run_log snapshot-vm.log bash -c "uname -a; cat /etc/gentoo-release; eselect profile show; grep -E '^(USE|COMMON_FLAGS|MAKEOPTS)=' /etc/portage/make.conf; findmnt -no TARGET,FSTYPE / /efi; ls /sys/firmware/efi >/dev/null 2>&1 && echo UEFI=tak"
  vf_info "Snapshot zapisany. Krok zostaje MANUAL do czasu ustnego uzasadnienia (kryterium: 'umie uzasadnić')."
  return 2
}

case "$VF_LEVEL" in
host)
  vf_section "HOST: przygotowanie i obserwacja VM z zewnątrz"
  vf_check S01-H1 "/dev/kvm dostępne (akceleracja KVM)" test -r /dev/kvm -a -w /dev/kvm
  vf_check S01-H2 "skrypty VM/instalatora: składnia bash" bash -n "$VF_ROOT/zadanie-01/artefakty/gentoo-vm.sh" "$VF_ROOT/zadanie-01/artefakty/gentoo-install.sh"
  if have shellcheck; then vf_check S01-H3 "shellcheck skryptów (poziom warning)" shellcheck -S warning "$VF_ROOT/zadanie-01/artefakty/gentoo-vm.sh" "$VF_ROOT/zadanie-01/artefakty/gentoo-install.sh"
  else vf_skip S01-H3 "shellcheck niezainstalowany (sudo apt install shellcheck)"; fi
  vf_check S01-H4 "instalator weryfikuje podpis GPG Stage 3 (nie ufamy ślepo pobraniu)" grep -q 'gpg --verify' "$VF_ROOT/zadanie-01/artefakty/gentoo-install.sh"
  _virsh() { virsh -c qemu:///system "$@" 2>/dev/null || sudo -n virsh -c qemu:///system "$@"; }
  if have virsh; then
    vf_show S01-H5 "VM '$VM_NAME' istnieje i działa (virsh domstate = running)" bash -c "$(declare -f _virsh); _virsh domstate '$VM_NAME' | grep -qx running && _virsh dominfo '$VM_NAME' | grep -E 'State|CPU\\(s\\)|Max memory'"
    vf_warn S01-H6 "dysk VM: qcow2 na VirtIO (qemu-img info)" bash -c "sudo -n qemu-img info /var/lib/libvirt/images/$VM_NAME.qcow2 2>/dev/null | grep -E 'file format: qcow2' || qemu-img info /var/lib/libvirt/images/$VM_NAME.qcow2 | grep -E 'file format: qcow2'"
  else vf_skip S01-H5 "brak virsh: ta kontrola działa tylko na hoście z libvirt"; fi
  if [[ -n "${VM_SSH:-}" ]]; then
    vf_show S01-H7 "z hosta po SSH: gość uruchomiony z własnego kernela (-gentoo-lab)" bash -c "ssh -o BatchMode=yes -o ConnectTimeout=8 '$VM_SSH' uname -srm | tee /dev/stderr | grep -q gentoo-lab"
  else vf_manual S01-H7 "ustaw VM_SSH=lab@<ip-gościa> i powtórz (albo: ./zadanie-01/artefakty/gentoo-vm.sh ssh -> uname -a)" "zadanie-01/dowody/: wynik uname -a z gościa"; fi
  vf_check S01-H8 "notatka etapu zawiera: decyzje, alternatywy, threat model, source-based vs binarne, USE" bash -c "
     for k in 'Decyzje' 'Alternatyw' 'threat' 'source-based' 'USE'; do grep -qi \"\$k\" '$NOTE' || { echo \"brak: \$k\"; exit 1; }; done"
  vf_manual S01-H9 "demo 30 min: boot VM, uname -a, eselect profile show, defconfig→config diff, 3 pytania 'dlaczego'" "zadanie-01/dowody/demo-*.png lub nagranie"
  ;;
vm)
  vf_section "VM (wewnątrz Gentoo): własny kernel, profil, USE, system"
  vf_check S01-V1 "/etc/gentoo-release istnieje" test -r /etc/gentoo-release
  vf_check S01-V2 "profil dokładnie default/linux/amd64/23.0" bash -c "eselect profile show | grep -qE '^[[:space:]]+default/linux/amd64/23\.0$'"
  vf_show  S01-V3 "kernel z sufiksem -gentoo-lab (własna konfiguracja LOCALVERSION)" bash -c "uname -a; uname -r | grep -q gentoo-lab"
  vf_check S01-V4 "start przez UEFI (/sys/firmware/efi)" test -d /sys/firmware/efi
  vf_check S01-V5 "firmware uruchamia NASZ kernel: BOOTX64.EFI == /boot/vmlinuz-\$(uname -r)" bash -c 'cmp -s /efi/EFI/BOOT/BOOTX64.EFI "/boot/vmlinuz-$(uname -r)"'
  vf_check S01-V6 "źródła i moduły zbudowane lokalnie (/usr/src/linux/.config, /lib/modules/\$(uname -r))" bash -c 'test -s /usr/src/linux/.config && test -d "/lib/modules/$(uname -r)"'
  kcfg() { if [[ -r /proc/config.gz ]]; then zcat /proc/config.gz; else cat "/boot/config-$(uname -r)"; fi; }
  vf_check S01-V7 "opcje kernela =y: EFI_STUB, VIRTIO_PCI/BLK/NET, EXT4_FS, DEVTMPFS, IKCONFIG_PROC" bash -c "$(declare -f kcfg); c=\$(kcfg); for o in EFI_STUB VIRTIO_PCI VIRTIO_BLK VIRTIO_NET EXT4_FS DEVTMPFS IKCONFIG_PROC; do echo \"\$c\" | grep -q \"^CONFIG_\${o}=y\" || { echo \"brak \$o\"; exit 1; }; done"
  vf_show  S01-V8 "USE zadeklarowane w make.conf (do uzasadnienia na demo)" bash -c "grep -E '^(USE|COMMON_FLAGS|MAKEOPTS)=' /etc/portage/make.conf"
  vf_check S01-V9 "USE ma komentarz uzasadniający (≥3 linie # przy USE)" bash -c "[[ \$(grep -B8 '^USE=' /etc/portage/make.conf | grep -c '^#') -ge 3 ]]"
  vf_check S01-V10 "USE efektywne: bez stosu graficznego (flaga X nieaktywna)" bash -c "! emerge --info 2>/dev/null | grep '^USE=' | grep -qw X"
  vf_warn  S01-V11 "@world spójny z USE/profilem (brak zaległych przebudów -N)" bash -c "[[ \$(emerge -pvuDN @world 2>/dev/null | grep -c '^\[ebuild') -eq 0 ]]"
  vf_check S01-V12 "root = ext4, ESP = vfat" bash -c "findmnt -no FSTYPE / | grep -qx ext4 && findmnt -no FSTYPE /efi | grep -qx vfat"
  vf_check S01-V13 "OpenRC: sshd i dhcpcd uruchomione" bash -c "rc-service sshd status | grep -q started && rc-service dhcpcd status | grep -q started"
  vf_warn  S01-V14 "sieć: ping 1.1.1.1" ping -c1 -W3 1.1.1.1
  vf_manual S01-V15 "zrzut konsoli po starcie + wynik uname -a/eselect profile show; odpowiedz na pytania 'dlaczego' z docs" "zadanie-01/dowody/"
  ;;
rpi5) vf_na "Gentoo na VM nie dotyczy RPi5 - fizyczna płytka to etap 02" ;;
esac
vf_end
