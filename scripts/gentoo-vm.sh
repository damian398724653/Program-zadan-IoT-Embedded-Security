#!/usr/bin/env bash
# gentoo-vm.sh - skrypt HOSTA (Ubuntu 24.04): przygotowuje KVM/libvirt, pobiera
# Gentoo minimal ISO (z weryfikacja GPG), tworzy VM (UEFI, virtio) i serwuje
# skrypt instalacyjny gentoo-install.sh do wnetrza VM.
#
# Uzycie:  ./gentoo-vm.sh deps | iso | create | serve | viewer | finish | ssh | destroy
set -euo pipefail

VM="${VM:-gentoo-vm}"
RAM_MB="${RAM_MB:-6144}"     # kompilacja (gcc, rust itp.) lubi RAM; 4096 to minimum
CPUS="${CPUS:-4}"
DISK_GB="${DISK_GB:-40}"
IMG_DIR=/var/lib/libvirt/images
BASE=https://distfiles.gentoo.org/releases/amd64/autobuilds
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO="$IMG_DIR/gentoo-minimal.iso"
DISK="$IMG_DIR/$VM.qcow2"
VIRSH=(sudo virsh -c qemu:///system)

cmd_deps() {
  sudo apt-get update
  sudo apt-get install -y qemu-system-x86 qemu-utils libvirt-daemon-system \
    libvirt-clients virtinst ovmf virt-viewer curl gnupg python3
  sudo systemctl enable --now libvirtd
  "${VIRSH[@]}" net-start default 2>/dev/null || true
  "${VIRSH[@]}" net-autostart default
  [[ -e /dev/kvm ]] || echo "UWAGA: brak /dev/kvm - wlacz wirtualizacje w BIOS/UEFI (VT-x/AMD-V)."
  echo "OK: zaleznosci gotowe."
}

cmd_iso() {
  local rel tmp
  rel=$(curl -fsSL "$BASE/latest-install-amd64-minimal.txt" | awk '/\.iso/ {print $1; exit}')
  [[ -n "$rel" ]] || { echo "Nie moge ustalic najnowszego ISO"; exit 1; }
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' RETURN
  echo ">> Pobieram $rel"
  curl -fL -o "$tmp/gentoo.iso"     "$BASE/$rel"
  curl -fL -o "$tmp/gentoo.iso.asc" "$BASE/$rel.asc"
  echo ">> Weryfikacja podpisu GPG (klucz releng@gentoo.org przez WKD)"
  export GNUPGHOME="$tmp/gnupg"; mkdir -m 700 "$GNUPGHOME"
  gpg --quiet --auto-key-locate clear,nodefault,wkd --locate-keys releng@gentoo.org
  gpg --verify "$tmp/gentoo.iso.asc" "$tmp/gentoo.iso"
  sudo mv "$tmp/gentoo.iso" "$ISO"
  echo "OK: $ISO"
}

cmd_create() {
  [[ -f "$ISO" ]] || cmd_iso
  if "${VIRSH[@]}" dominfo "$VM" >/dev/null 2>&1; then
    echo "VM '$VM' juz istnieje (./gentoo-vm.sh destroy aby usunac)"; exit 1
  fi
  sudo qemu-img create -f qcow2 "$DISK" "${DISK_GB}G"
  # host-passthrough: gwarantuje, ze -march=native w gosciu zgadza sie z CPU hosta
  # secure-boot=no: nasz kernel (EFI stub) nie jest podpisany
  sudo virt-install \
    --connect qemu:///system \
    --name "$VM" --memory "$RAM_MB" --vcpus "$CPUS" \
    --cpu host-passthrough \
    --disk "path=$DISK,format=qcow2,bus=virtio" \
    --cdrom "$ISO" \
    --boot uefi,firmware.feature0.name=secure-boot,firmware.feature0.enabled=no \
    --network network=default,model=virtio \
    --graphics spice --video virtio \
    --osinfo detect=on,require=off \
    --noautoconsole
  cat <<EOF

VM uruchomiona. Dalej:
  1) w tym terminalu:  ./gentoo-vm.sh serve        (serwuje gentoo-install.sh)
  2) otworz konsole:   ./gentoo-vm.sh viewer
  3) w VM (root, live ISO):
       curl -O http://192.168.122.1:8000/gentoo-install.sh
       bash gentoo-install.sh
  4) po zakonczeniu instalacji VM sie wylaczy, wtedy:  ./gentoo-vm.sh finish
EOF
}

cmd_serve() {
  echo ">> Serwuje $HERE na http://192.168.122.1:8000 (Ctrl+C konczy)"
  cd "$HERE"
  exec python3 -m http.server 8000 --bind 192.168.122.1
}

cmd_viewer() { exec virt-viewer -c qemu:///system "$VM"; }

cmd_finish() {
  "${VIRSH[@]}" destroy "$VM" 2>/dev/null || true
  local cd
  cd=$("${VIRSH[@]}" domblklist "$VM" --details | awk '$2=="cdrom"{print $3; exit}')
  [[ -n "$cd" ]] && "${VIRSH[@]}" change-media "$VM" "$cd" --eject --config || true
  "${VIRSH[@]}" start "$VM"
  echo "OK: VM startuje z dysku (wlasny kernel). Konsola: ./gentoo-vm.sh viewer"
}

cmd_ssh() {
  local ip
  ip=$("${VIRSH[@]}" domifaddr "$VM" | awk '/ipv4/ {print $4}' | cut -d/ -f1 | head -n1)
  [[ -n "$ip" ]] || { echo "Brak IP (VM jeszcze sie nie uruchomila?)"; exit 1; }
  exec ssh "${GUEST_USER:-lab}@$ip"
}

cmd_destroy() {
  "${VIRSH[@]}" destroy "$VM" 2>/dev/null || true
  "${VIRSH[@]}" undefine "$VM" --nvram --remove-all-storage
}

case "${1:-help}" in
  deps) cmd_deps ;; iso) cmd_iso ;; create) cmd_create ;; serve) cmd_serve ;;
  viewer) cmd_viewer ;; finish) cmd_finish ;; ssh) cmd_ssh ;; destroy) cmd_destroy ;;
  *) sed -n '2,8p' "$0" ;;
esac
