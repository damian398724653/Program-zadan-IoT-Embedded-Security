#!/usr/bin/env bash
# gentoo-install.sh - uruchamiaj WEWNATRZ VM, jako root, z Gentoo minimal ISO.
#
# Wynik: Gentoo (profil default/linux/amd64/23.0, OpenRC), UEFI/GPT,
# wlasnoreczny kernel gentoo-sources uruchamiany jako EFI stub (bez GRUB-a i bez initramfs).
#
# Zmienne (opcjonalne): DISK=/dev/vda HOSTNAME_NEW=gentoo-vm USER_NAME=lab
#   TZ_NAME=Europe/Warsaw JOBS=$(nproc) MENUCONFIG=1 (reczna edycja kernela)
#   SKIP_WORLD=1 (pomin dlugi @world update) PASSWORD=... ASSUME_YES=1
set -euo pipefail

DISK="${DISK:-/dev/vda}"
HOSTNAME_NEW="${HOSTNAME_NEW:-gentoo-vm}"
USER_NAME="${USER_NAME:-lab}"
TZ_NAME="${TZ_NAME:-Europe/Warsaw}"
JOBS="${JOBS:-$(nproc)}"
MENUCONFIG="${MENUCONFIG:-0}"
SKIP_WORLD="${SKIP_WORLD:-0}"
MNT=/mnt/gentoo
BASE=https://distfiles.gentoo.org/releases/amd64/autobuilds

[[ $EUID -eq 0 ]] || { echo "Uruchom jako root"; exit 1; }
[[ -b "$DISK" ]] || { echo "Brak urzadzenia $DISK"; exit 1; }

if [[ "${ASSUME_YES:-0}" != 1 ]]; then
  read -rp "UWAGA: $DISK zostanie CALKOWICIE wymazany. Wpisz 'tak': " ans
  [[ "$ans" == "tak" ]] || exit 1
fi
if [[ -z "${PASSWORD:-}" ]]; then
  read -rsp "Haslo dla root i $USER_NAME: " PASSWORD; echo
  read -rsp "Powtorz haslo: " P2; echo
  [[ "$PASSWORD" == "$P2" ]] || { echo "Hasla sie roznia"; exit 1; }
fi

echo "== 1/7 Partycjonowanie $DISK (GPT: ESP 512M + root ext4)"
umount -R "$MNT" 2>/dev/null || true
wipefs -af "$DISK"
sfdisk "$DISK" <<EOF
label: gpt
size=512MiB, type=U
type=L
EOF
partprobe "$DISK"; sleep 1
if [[ "$DISK" =~ [0-9]$ ]]; then P="${DISK}p"; else P="$DISK"; fi
mkfs.vfat -F32 -n ESP "${P}1"
mkfs.ext4 -F -L gentoo-root "${P}2"
mkdir -p "$MNT"
mount "${P}2" "$MNT"
mkdir -p "$MNT/efi"
mount "${P}1" "$MNT/efi"
ROOT_PARTUUID=$(blkid -s PARTUUID -o value "${P}2")
ESP_PARTUUID=$(blkid -s PARTUUID -o value "${P}1")

echo "== 2/7 Stage3 (OpenRC) + weryfikacja GPG"
chronyd -q 2>/dev/null || true
cd "$MNT"
REL=$(curl -fsSL "$BASE/latest-stage3-amd64-openrc.txt" | grep -m1 '\.tar\.xz' | awk '{print $1}')
[[ -n "$REL" ]] || { echo "Nie ustalono stage3"; exit 1; }
curl -fL -O "$BASE/$REL"
curl -fL -O "$BASE/$REL.asc"
export GNUPGHOME; GNUPGHOME=$(mktemp -d)
if [[ -f /usr/share/openpgp-keys/gentoo-release.asc ]]; then
  gpg --quiet --import /usr/share/openpgp-keys/gentoo-release.asc
else
  gpg --quiet --auto-key-locate clear,nodefault,wkd --locate-keys releng@gentoo.org
fi
gpg --verify "$(basename "$REL").asc" "$(basename "$REL")"
tar xpf "$(basename "$REL")" --xattrs-include='*.*' --numeric-owner -C "$MNT"
rm -f "$MNT"/stage3-*.tar.xz*

echo "== 3/7 make.conf (flagi kompilacji i USE)"
cat > "$MNT/etc/portage/make.conf" <<EOF
# --- Kompilacja ---
# -march=native: VM ma CPU hosta (host-passthrough); -O2 -pipe: bezpieczny standard
COMMON_FLAGS="-O2 -pipe -march=native"
CFLAGS="\${COMMON_FLAGS}"
CXXFLAGS="\${COMMON_FLAGS}"
FCFLAGS="\${COMMON_FLAGS}"
FFLAGS="\${COMMON_FLAGS}"
LC_MESSAGES=C.utf8

# Rownoleglosc: -j = liczba vCPU; --jobs=2 ogranicza zuzycie RAM przy wielu paczkach naraz
MAKEOPTS="-j${JOBS}"
EMERGE_DEFAULT_OPTS="--jobs=2 --load-average=${JOBS}"

# --- USE: system serwerowy/embedded-like bez desktopu ---
# -X -wayland -gtk* -qt* -kde -gnome : brak stosu graficznego -> mniej paczek, krotsza kompilacja
# -cups -bluetooth                    : brak drukarek i BT w VM
# -pulseaudio -pipewire -alsa -sound  : brak audio w VM
# -dvd -cdr                           : brak napedow optycznych / nagrywania
USE="-X -wayland -gtk -gtk3 -qt5 -qt6 -kde -gnome -cups -bluetooth -pulseaudio -pipewire -alsa -sound -dvd -cdr"

GRUB_PLATFORMS="efi-64"
ACCEPT_LICENSE="-* @FREE"
EOF

echo "== 4/7 Przygotowanie chroota"
cp --dereference /etc/resolv.conf "$MNT/etc/"
mount --types proc /proc "$MNT/proc"
mount --rbind /sys "$MNT/sys";  mount --make-rslave "$MNT/sys"
mount --rbind /dev "$MNT/dev";  mount --make-rslave "$MNT/dev"
mount --bind  /run "$MNT/run";  mount --make-slave  "$MNT/run"

{
  printf 'export JOBS=%q\n' "$JOBS"
  printf 'export HOSTNAME_NEW=%q\n' "$HOSTNAME_NEW"
  printf 'export USER_NAME=%q\n' "$USER_NAME"
  printf 'export TZ_NAME=%q\n' "$TZ_NAME"
  printf 'export PASSWORD=%q\n' "$PASSWORD"
  printf 'export MENUCONFIG=%q\n' "$MENUCONFIG"
  printf 'export SKIP_WORLD=%q\n' "$SKIP_WORLD"
  printf 'export ROOT_PARTUUID=%q\n' "$ROOT_PARTUUID"
  printf 'export ESP_PARTUUID=%q\n' "$ESP_PARTUUID"
} > "$MNT/root/install.env"
chmod 600 "$MNT/root/install.env"

cat > "$MNT/root/chroot-part.sh" <<'CHROOT'
#!/bin/bash
set -eo pipefail
source /root/install.env
set +u; source /etc/profile; set -u 2>/dev/null || true
export PS1="(chroot) $PS1"

echo "== 5/7 Portage, profil, locale"
emerge-webrsync
# Profil: plain 23.0 (OpenRC) - aktualny, stabilny profil bazowy; bez 'hardened'
# (nie potrzebujemy narzutu), bez 'split-usr' (merged-usr jest dzis standardem).
eselect profile set default/linux/amd64/23.0 || { eselect profile list; exit 1; }
eselect profile show

emerge --oneshot app-portage/cpuid2cpuflags
echo "*/* $(cpuid2cpuflags)" > /etc/portage/package.use/00cpu-flags

if [[ "$SKIP_WORLD" != 1 ]]; then
  # Przebudowa @world, zeby nowe USE/profil dzialaly spojnie (dlugie!)
  emerge --verbose --update --deep --newuse @world
fi

ln -sf "/usr/share/zoneinfo/$TZ_NAME" /etc/localtime
echo "$TZ_NAME" > /etc/timezone
printf 'en_US.UTF-8 UTF-8\npl_PL.UTF-8 UTF-8\n' > /etc/locale.gen
locale-gen
eselect locale set en_US.utf8
env-update; set +u; source /etc/profile; set -u 2>/dev/null || true

echo "== 6/7 Wlasny kernel (gentoo-sources)"
emerge sys-kernel/gentoo-sources sys-devel/bc sys-devel/bison sys-devel/flex dev-libs/elfutils
eselect kernel set 1
cd /usr/src/linux
make defconfig
make kvm_guest.config      # gotowy fragment dla goscia KVM (virtio, paravirt, ...)
scripts/config \
  --set-str LOCALVERSION "-gentoo-lab" \
  -e EFI -e EFI_STUB -e EFIVAR_FS \
  -e DEVTMPFS -e DEVTMPFS_MOUNT \
  -e EXT4_FS -e VFAT_FS -e NLS_CODEPAGE_437 -e NLS_ISO8859_1 \
  -e VIRTIO_PCI -e VIRTIO_BLK -e VIRTIO_NET -e VIRTIO_CONSOLE \
  -e VIRTIO_BALLOON -e HW_RANDOM_VIRTIO -e DRM_VIRTIO_GPU \
  -e VT -e VT_CONSOLE -e DRM_FBDEV_EMULATION -e FRAMEBUFFER_CONSOLE \
  -e SERIAL_8250 -e SERIAL_8250_CONSOLE \
  -e IKCONFIG -e IKCONFIG_PROC \
  -e CMDLINE_BOOL \
  --set-str CMDLINE "root=PARTUUID=${ROOT_PARTUUID} rw console=tty0 console=ttyS0,115200" \
  -d CMDLINE_OVERRIDE \
  -d DEBUG_INFO_BTF
[[ "$MENUCONFIG" == 1 ]] && make menuconfig
make olddefconfig
# Sanity check: bez tych opcji VM nie wystartuje
for s in EFI_STUB VIRTIO_PCI VIRTIO_BLK VIRTIO_NET EXT4_FS DEVTMPFS; do
  grep -q "^CONFIG_${s}=y" .config || { echo "BLAD: CONFIG_${s} nie jest =y"; exit 1; }
done
make -j"$JOBS"
make modules_install
KREL=$(make -s kernelrelease)
mkdir -p /efi/EFI/BOOT
cp arch/x86/boot/bzImage "/boot/vmlinuz-$KREL"
cp .config "/boot/config-$KREL"
cp System.map "/boot/System.map-$KREL"
# Fallback path UEFI: firmware uruchamia kernel bezposrednio (EFI stub)
cp arch/x86/boot/bzImage /efi/EFI/BOOT/BOOTX64.EFI
echo ">> Zainstalowano kernel $KREL"

echo "== 7/7 Konfiguracja systemu"
cat > /etc/fstab <<EOF
PARTUUID=${ROOT_PARTUUID}  /     ext4  defaults,noatime  0 1
PARTUUID=${ESP_PARTUUID}   /efi  vfat  umask=0077        0 2
EOF
echo "hostname=\"$HOSTNAME_NEW\"" > /etc/conf.d/hostname
emerge --noreplace net-misc/dhcpcd net-misc/openssh app-admin/sysklogd app-admin/sudo
rc-update add dhcpcd default
rc-update add sshd default
rc-update add sysklogd default
sed -i 's|^#s0:12345:respawn:/sbin/agetty 9600 ttyS0 vt100|s0:12345:respawn:/sbin/agetty 115200 ttyS0 vt100|' /etc/inittab

echo "root:${PASSWORD}" | chpasswd
useradd -m -G users,wheel -s /bin/bash "$USER_NAME"
echo "${USER_NAME}:${PASSWORD}" | chpasswd
mkdir -p /etc/sudoers.d
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/wheel
chmod 440 /etc/sudoers.d/wheel

rm -f /root/install.env /root/chroot-part.sh
echo ">> Chroot zakonczony."
CHROOT
chmod +x "$MNT/root/chroot-part.sh"

chroot "$MNT" /bin/bash /root/chroot-part.sh

echo "== Sprzatanie"
cd /
umount -l -R "$MNT"
echo
echo "GOTOWE. Wpisz 'poweroff', potem na hoscie: ./gentoo-vm.sh finish"
