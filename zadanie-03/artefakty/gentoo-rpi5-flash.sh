#!/usr/bin/env bash
# =============================================================================
# gentoo-rpi5-flash.sh
# Zautomatyzowana instalacja Gentoo (arm64, OpenRC) na kartę microSD dla
# Raspberry Pi 5 - uruchamiana na PC z Linuksem (Ubuntu/Debian), jako root.
#
# Zadanie 2 (fundament):
#   - system bootuje z karty; zamiast kompilować wszystko na RPi używamy
#     oficjalnego BINHOSTA Gentoo (pakiety arm64 zbudowane na serwerach Gentoo),
#     instalacja odbywa się w chroot (qemu-user) na PC -> RPi nic nie kompiluje
#   - SSH, konto nie-root (sudo), root zablokowany, podstawowy porządek
# Zadanie 3 (fundament):
#   - narzędzia i skrypty do udokumentowania peryferiów:
#       /usr/local/sbin/peripherals-test.sh  (raport z dowodami -> log)
#       /usr/local/sbin/periph-toggle.sh     (wyłącz/włącz peryferium przez config.txt/DT)
#   - notatka /root/NOTATKA-gentoo.md (binhost vs crossdev, sterowniki + DT)
#
# Użycie:
#   sudo ./gentoo-rpi5-flash.sh            # skrypt sam zapyta o kartę (np. /dev/sdb) i resztę
#   sudo ./gentoo-rpi5-flash.sh /dev/sdX   # lub podaj kartę od razu
#   (opcjonalne zmienne środowiskowe - patrz sekcja KONFIGURACJA)
#
# UWAGA: cała zawartość /dev/sdX zostanie skasowana!
# =============================================================================
set -Eeuo pipefail

# ------------------------------ KONFIGURACJA ---------------------------------
TARGET_HOSTNAME="${TARGET_HOSTNAME:-rpi5-gentoo}"
NEW_USER="${NEW_USER:-gentoo}"
USER_PASS="${USER_PASS:-}"                 # puste = zapyta interaktywnie
SSH_PUBKEY_FILE="${SSH_PUBKEY_FILE:-}"     # np. ~/.ssh/id_ed25519.pub (zalecane)
WIFI_SSID="${WIFI_SSID:-}"                 # puste = bez WiFi (Ethernet DHCP)
WIFI_PSK="${WIFI_PSK:-}"
WIFI_COUNTRY="${WIFI_COUNTRY:-PL}"
TIMEZONE="${TIMEZONE:-Europe/Warsaw}"
KEYMAP="${KEYMAP:-pl}"
STAGE3_FLAVOR="${STAGE3_FLAVOR:-openrc}"   # openrc | systemd
BOOT_SIZE="${BOOT_SIZE:-512M}"
MIRROR="${MIRROR:-https://distfiles.gentoo.org}"
WORKDIR="${WORKDIR:-/var/tmp/gentoo-rpi5}"
# ----------------------------------------------------------------------------

C_R=$'\e[31m'; C_G=$'\e[32m'; C_Y=$'\e[33m'; C_0=$'\e[0m'
log()  { echo "${C_G}[+]${C_0} $*"; }
warn() { echo "${C_Y}[!]${C_0} $*" >&2; }
die()  { echo "${C_R}[x]${C_0} $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Uruchom jako root: sudo $0 /dev/sdX"
ASSUME_YES="${ASSUME_YES:-0}"      # 1 = bez pytań (wymaga podania urządzenia jako argumentu)
INTERACTIVE=1; [[ -t 0 && "$ASSUME_YES" != "1" ]] || INTERACTIVE=0

ask()   { local a; read -r -p "$1 [$2]: " a; echo "${a:-$2}"; }
yesno() { local a; read -r -p "$1 [T/n]: " a; [[ ! "$a" =~ ^[nN] ]]; }

REAL_USER="${SUDO_USER:-root}"
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"

# dysk systemowy hosta (nigdy go nie proponujemy)
SYS_SRC="$(findmnt -no SOURCE / 2>/dev/null || true)"
SYS_DISK=""
[[ -n "$SYS_SRC" ]] && SYS_DISK="/dev/$(lsblk -no PKNAME "$SYS_SRC" 2>/dev/null | head -1)"

DEV="${1:-}"
if [[ -z "$DEV" ]]; then
  [[ $INTERACTIVE -eq 1 ]] || die "Podaj urządzenie: $0 /dev/sdX"
  echo "Dostępne dyski (bez systemowego):"
  mapfile -t CANDS < <(lsblk -dpno NAME,TYPE | awk '$2=="disk"{print $1}' | grep -vE 'loop|zram|ram' | grep -vxF "$SYS_DISK")
  for c in "${CANDS[@]}"; do
    echo "   $(lsblk -dpno NAME,SIZE,MODEL,TRAN,RM "$c")"
  done
  [[ ${#CANDS[@]} -gt 0 ]] || die "Nie znaleziono żadnego dysku poza systemowym. Włóż kartę microSD i spróbuj ponownie."
  # domyślnie: jedyny dysk wymienny/USB, jeśli jest dokładnie jeden
  mapfile -t REMOV < <(for c in "${CANDS[@]}"; do
      [[ "$(lsblk -dno RM "$c")" == "1" || "$(lsblk -dno TRAN "$c")" == "usb" || "$c" == /dev/mmcblk* ]] && echo "$c"; done)
  DEF=""; [[ ${#REMOV[@]} -eq 1 ]] && DEF="${REMOV[0]}"
  while true; do
    if [[ -n "$DEF" ]]; then DEV="$(ask "Gdzie jest karta microSD? Podaj urządzenie" "$DEF")"
    else read -r -p "Gdzie jest karta microSD? Podaj urządzenie (np. /dev/sdb): " DEV; fi
    [[ -b "$DEV" ]] && [[ "$(lsblk -dno TYPE "$DEV")" == "disk" ]] || { warn "'$DEV' nie jest dyskiem blokowym (podaj całe urządzenie, np. /dev/sdb, nie /dev/sdb1)."; continue; }
    [[ "$DEV" != "$SYS_DISK" ]] || { warn "To jest dysk systemowy hosta!"; continue; }
    break
  done
fi
[[ -b "$DEV" ]] || die "$DEV nie jest urządzeniem blokowym."
[[ "$DEV" != "$SYS_DISK" ]] || die "$DEV to dysk systemowy hosta - odmawiam."

ROOT="$WORKDIR/root"
MOUNTED=0

cleanup() {
  set +e
  if [[ $MOUNTED -eq 1 ]]; then
    log "Odmontowywanie..."
    sync
    for m in dev/pts dev sys proc run boot ""; do
      mountpoint -q "$ROOT/$m" 2>/dev/null && umount -l "$ROOT/$m"
    done
  fi
}
trap cleanup EXIT

# ---------------------------- zabezpieczenia ---------------------------------
if lsblk -nlo MOUNTPOINT "$DEV" | grep -qx '/'; then
  die "$DEV zawiera system hosta (/) - odmawiam."
fi
echo
lsblk -o NAME,SIZE,MODEL,TRAN,RM,FSTYPE,LABEL,MOUNTPOINT "$DEV"
echo
warn "WSZYSTKIE DANE NA $DEV ZOSTANĄ USUNIĘTE."
if [[ $INTERACTIVE -eq 1 ]]; then
  read -r -p "Potwierdzasz, że karta to $DEV? Wpisz ponownie ścieżkę (np. $DEV): " ans
  [[ "$ans" == "$DEV" ]] || die "Ścieżka się nie zgadza - przerwano."
fi

# --- pytania konfiguracyjne (Enter = wartość domyślna) ---
if [[ $INTERACTIVE -eq 1 ]]; then
  TARGET_HOSTNAME="$(ask "Nazwa hosta" "$TARGET_HOSTNAME")"
  NEW_USER="$(ask "Nazwa użytkownika (nie-root)" "$NEW_USER")"
  TIMEZONE="$(ask "Strefa czasowa" "$TIMEZONE")"
fi

if [[ -z "$USER_PASS" ]]; then
  read -r -s -p "Hasło dla użytkownika '$NEW_USER': " USER_PASS; echo
  read -r -s -p "Powtórz hasło: " USER_PASS2; echo
  [[ "$USER_PASS" == "$USER_PASS2" && -n "$USER_PASS" ]] || die "Hasła różne lub puste."
fi
PASS_HASH="$(openssl passwd -6 "$USER_PASS")"

# --- klucz SSH: autodetekcja lub generowanie ---
if [[ -z "$SSH_PUBKEY_FILE" ]]; then
  for k in id_ed25519.pub id_ecdsa.pub id_rsa.pub; do
    [[ -r "$REAL_HOME/.ssh/$k" ]] && { SSH_PUBKEY_FILE="$REAL_HOME/.ssh/$k"; break; }
  done
  if [[ -n "$SSH_PUBKEY_FILE" ]]; then
    if [[ $INTERACTIVE -eq 1 ]]; then
      yesno "Znaleziono klucz SSH $SSH_PUBKEY_FILE - dodać do nowego systemu (logowanie bez hasła)?" || SSH_PUBKEY_FILE=""
    fi
  elif [[ $INTERACTIVE -eq 1 ]] && command -v ssh-keygen >/dev/null; then
    if yesno "Brak klucza SSH. Wygenerować nowy (ed25519) dla użytkownika $REAL_USER?"; then
      sudo -u "$REAL_USER" mkdir -p "$REAL_HOME/.ssh"
      sudo -u "$REAL_USER" ssh-keygen -q -t ed25519 -N "" -f "$REAL_HOME/.ssh/id_ed25519"
      SSH_PUBKEY_FILE="$REAL_HOME/.ssh/id_ed25519.pub"
      log "Wygenerowano $SSH_PUBKEY_FILE"
    fi
  fi
fi

# --- WiFi: wykryj bieżącą sieć (NetworkManager) lub zapytaj ---
if [[ -z "$WIFI_SSID" && $INTERACTIVE -eq 1 ]]; then
  CUR_SSID=""
  command -v nmcli >/dev/null && CUR_SSID="$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')"
  if [[ -n "$CUR_SSID" ]] && yesno "Skonfigurować WiFi na RPi taką samą jak obecna sieć '$CUR_SSID'?"; then
    WIFI_SSID="$CUR_SSID"
    WIFI_PSK="$(nmcli -s -g 802-11-wireless-security.psk connection show id "$CUR_SSID" 2>/dev/null || true)"
    [[ -n "$WIFI_PSK" ]] || { read -r -s -p "Hasło do '$WIFI_SSID': " WIFI_PSK; echo; }
  else
    read -r -p "SSID WiFi dla RPi (Enter = pomiń, tylko Ethernet): " WIFI_SSID
    [[ -z "$WIFI_SSID" ]] || { read -r -s -p "Hasło do '$WIFI_SSID' (puste = sieć otwarta): " WIFI_PSK; echo; }
  fi
fi

SSH_PUBKEY=""
if [[ -n "$SSH_PUBKEY_FILE" ]]; then
  [[ -r "$SSH_PUBKEY_FILE" ]] || die "Nie mogę odczytać $SSH_PUBKEY_FILE"
  SSH_PUBKEY="$(cat "$SSH_PUBKEY_FILE")"
fi

# ------------------------------ zależności -----------------------------------
log "Sprawdzanie zależności hosta..."
NEED=(curl wget tar xz sfdisk wipefs mkfs.vfat mkfs.ext4 partprobe openssl rsync)
MISSING=()
for c in "${NEED[@]}"; do command -v "$c" >/dev/null || MISSING+=("$c"); done
if ((${#MISSING[@]})); then
  if command -v apt-get >/dev/null; then
    apt-get update -y
    apt-get install -y curl wget tar xz-utils fdisk util-linux dosfstools e2fsprogs parted openssl rsync
  else
    die "Brakuje: ${MISSING[*]} - doinstaluj ręcznie."
  fi
fi

HOST_ARCH="$(uname -m)"
if [[ "$HOST_ARCH" != "aarch64" ]]; then
  log "Host $HOST_ARCH != aarch64 -> potrzebne qemu-user + binfmt (chroot arm64)."
  if [[ ! -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]]; then
    command -v apt-get >/dev/null || die "Zainstaluj qemu-user-static i zarejestruj binfmt dla aarch64."
    apt-get install -y qemu-user-static binfmt-support
    systemctl restart systemd-binfmt 2>/dev/null || update-binfmts --enable qemu-aarch64 || true
  fi
  [[ -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]] || die "binfmt qemu-aarch64 niezarejestrowany."
fi

# ------------------------------ partycjonowanie ------------------------------
log "Odmontowywanie partycji karty i czyszczenie..."
for p in $(lsblk -nlo PATH "$DEV" | tail -n +2); do umount -l "$p" 2>/dev/null || true; done
wipefs -a "$DEV" >/dev/null

DISKID="$(printf '%08x' $(( (RANDOM<<16 | RANDOM) & 0xffffffff )))"
log "Tworzenie tablicy MBR (id 0x$DISKID): boot FAT32 $BOOT_SIZE + root ext4..."
sfdisk --quiet "$DEV" <<EOF
label: dos
label-id: 0x$DISKID
unit: sectors
,$BOOT_SIZE,c,*
,,83
EOF
partprobe "$DEV"; udevadm settle; sleep 1

part() { if [[ "$DEV" =~ [0-9]$ ]]; then echo "${DEV}p$1"; else echo "${DEV}$1"; fi; }
P1="$(part 1)"; P2="$(part 2)"
[[ -b "$P1" && -b "$P2" ]] || die "Brak partycji $P1/$P2"

log "Formatowanie..."
mkfs.vfat -F32 -n BOOT "$P1" >/dev/null
mkfs.ext4 -F -L gentoo-root "$P2" >/dev/null

mkdir -p "$ROOT"
mount "$P2" "$ROOT"; MOUNTED=1
mkdir -p "$ROOT/boot"
mount "$P1" "$ROOT/boot"

# ------------------------------ stage3 ---------------------------------------
mkdir -p "$WORKDIR/dl"; cd "$WORKDIR/dl"
LATEST_URL="$MIRROR/releases/arm64/autobuilds/latest-stage3-arm64-${STAGE3_FLAVOR}.txt"
log "Pobieranie informacji o najnowszym stage3: $LATEST_URL"
REL_PATH="$(curl -fsSL "$LATEST_URL" | awk '/\.tar\.xz/ {print $1; exit}')"
[[ -n "$REL_PATH" ]] || die "Nie znaleziono ścieżki stage3."
FILE="$(basename "$REL_PATH")"
BASE="$MIRROR/releases/arm64/autobuilds/$REL_PATH"

if [[ ! -f "$FILE" ]]; then
  log "Pobieranie $FILE ..."
  wget -q --show-progress -O "$FILE.part" "$BASE"; mv "$FILE.part" "$FILE"
fi
log "Weryfikacja sumy SHA512 (DIGESTS)..."
curl -fsSL "$BASE.DIGESTS" -o "$FILE.DIGESTS"
awk -v f="$FILE" '$2==f && length($1)==128 {print $1"  "$2; exit}' "$FILE.DIGESTS" > "$FILE.sha512"
[[ -s "$FILE.sha512" ]] || die "Brak sumy SHA512 w DIGESTS."
sha512sum -c "$FILE.sha512" || die "Suma stage3 się nie zgadza!"

log "Rozpakowywanie stage3..."
tar xpf "$FILE" --xattrs-include='*.*' --numeric-owner -C "$ROOT"

# ------------------------------ przygotowanie chroot -------------------------
log "Przygotowanie chroot..."
cp -L /etc/resolv.conf "$ROOT/etc/resolv.conf"
if [[ "$HOST_ARCH" != "aarch64" ]]; then
  QEMU="$(command -v qemu-aarch64-static || true)"
  [[ -n "$QEMU" ]] && cp "$QEMU" "$ROOT/usr/bin/" || true
fi
mount -t proc proc "$ROOT/proc"
mount --rbind /sys "$ROOT/sys";  mount --make-rslave "$ROOT/sys"
mount --rbind /dev "$ROOT/dev";  mount --make-rslave "$ROOT/dev"
mount --bind /run "$ROOT/run"

# zmienne dla skryptu w chroot
{
  printf 'TARGET_HOSTNAME=%q\n' "$TARGET_HOSTNAME"
  printf 'NEW_USER=%q\n'        "$NEW_USER"
  printf 'PASS_HASH=%q\n'       "$PASS_HASH"
  printf 'SSH_PUBKEY=%q\n'      "$SSH_PUBKEY"
  printf 'WIFI_SSID=%q\n'       "$WIFI_SSID"
  printf 'WIFI_PSK=%q\n'        "$WIFI_PSK"
  printf 'WIFI_COUNTRY=%q\n'    "$WIFI_COUNTRY"
  printf 'TIMEZONE=%q\n'        "$TIMEZONE"
  printf 'KEYMAP=%q\n'          "$KEYMAP"
  printf 'DISKID=%q\n'          "$DISKID"
} > "$ROOT/setup.env"
chmod 600 "$ROOT/setup.env"

# ------------------------------ skrypty docelowe -----------------------------
mkdir -p "$ROOT/usr/local/sbin"

# ---- test peryferiów (zadanie 3: dowód działania) ----
cat > "$ROOT/usr/local/sbin/peripherals-test.sh" <<'PERIPH_TEST'
#!/bin/bash
# Raport działania peryferiów RPi5 + mapowanie sterownik / węzeł Device Tree.
# Wynik: /var/log/peripherals-report.txt
[[ $EUID -eq 0 ]] || { echo "uruchom jako root (sudo)"; exit 1; }
LOG=/var/log/peripherals-report.txt
exec > >(tee "$LOG") 2>&1

sec()  { echo; echo "################ $* ################"; }
pass() { echo "[PASS] $*"; }
fail() { echo "[FAIL] $*"; }
ind()  { sed 's/^/      /'; }

drvmap() {  # $1 = ścieżka sysfs urządzenia
  local d; d="$(readlink -f "$1" 2>/dev/null)" || return
  [[ -e "$d" ]] || return
  echo "   sysfs   : $d"
  [[ -L "$d/driver" ]] && echo "   sterownik: $(basename "$(readlink -f "$d/driver")")"
  if [[ -e "$d/of_node" ]]; then
    echo "   DT node : $(readlink -f "$d/of_node" | sed 's#/sys/firmware/devicetree/base##')"
    [[ -f "$d/of_node/compatible" ]] && echo "   compat  : $(tr '\0' ' ' < "$d/of_node/compatible")"
  fi
}

echo "Data: $(date -Is)"; uname -a
echo "Model: $(tr -d '\0' < /proc/device-tree/model 2>/dev/null)"
echo "Kernel cmdline: $(cat /proc/cmdline)"

# interfejs przewodowy: eth0 (net.ifnames=0) albo end0/enp* (nazwy przewidywalne)
ETH=""; for i in /sys/class/net/*; do [[ -e $i/device && ! -d $i/wireless ]] && { ETH="${i##*/}"; break; }; done
sec "ETHERNET (${ETH:-brak})"
if [[ -n $ETH ]]; then
  ip -br addr show "$ETH" | ind
  ethtool "$ETH" 2>/dev/null | grep -E 'Speed|Duplex|Link detected' | ind
  if ethtool "$ETH" 2>/dev/null | grep -q 'Link detected: yes'; then
    ping -c2 -W2 -I "$ETH" 1.1.1.1 >/dev/null 2>&1 && pass "Ethernet $ETH: link + ping 1.1.1.1" || pass "Ethernet $ETH: link up (brak internetu?)"
  else fail "Ethernet $ETH: brak linku (kabel?)"; fi
  drvmap "/sys/class/net/$ETH/device"
else fail "Ethernet: brak interfejsu przewodowego"; fi

sec "WIFI (wlan0) 2.4 / 5 GHz"
if ip link show wlan0 >/dev/null 2>&1; then
  ip link set wlan0 up 2>/dev/null
  iw dev wlan0 info | ind
  iw dev wlan0 link | ind
  SCAN="$(for _ in 1 2 3; do iw dev wlan0 scan 2>/dev/null | grep -E '^\s*freq:' | awk '{print int($2)}'; sleep 1; done)"  # 3 skany: sieci 5 GHz (DFS) ogłaszają się rzadziej
  N24=$(echo "$SCAN" | awk '$1<3000' | wc -l); N5=$(echo "$SCAN" | awk '$1>4900' | wc -l)
  echo "      sieci widoczne: 2.4GHz=$N24  5GHz=$N5"
  ((N24>0)) && pass "WiFi 2.4 GHz" || fail "WiFi 2.4 GHz (brak sieci w skanie)"
  ((N5>0))  && pass "WiFi 5 GHz"   || fail "WiFi 5 GHz (brak sieci w skanie)"
  drvmap /sys/class/net/wlan0/device
else fail "brak wlan0 (firmware brcmfmac? dmesg | grep brcm)"; dmesg | grep -i brcm | tail -5 | ind; fi

sec "USB"
lsusb | ind; lsusb -t | ind
[[ $(lsusb | wc -l) -gt 0 ]] && pass "USB: kontrolery/huby widoczne" || fail "USB"
for h in /sys/bus/usb/devices/usb1; do drvmap "$h/.."; done 2>/dev/null | head -5

sec "PCIe (RP1 + złącze PCIe x1)"
lspci -nnk | ind
lspci | grep -qi 'rp1\|1de4' && pass "PCIe: RP1 southbridge widoczny" || fail "PCIe: brak RP1"
lspci | grep -vi 'rp1\|1de4\|bridge' | grep -q . && pass "PCIe: urządzenie na złączu (np. NVMe)" || echo "[INFO] nic nie podpięto do złącza PCIe x1 (włącz dtparam=pciex1)"

sec "GPIO"
gpiodetect | ind
gpioinfo 2>/dev/null | head -20 | ind
gpiodetect | grep -q . && pass "GPIO: gpiochip dostępny" || fail "GPIO"

sec "I2C"
ls /dev/i2c-* 2>/dev/null | ind
i2cdetect -l 2>/dev/null | ind
# i2c-1 = magistrala na złączu GPIO (GPIO2/3, dtparam=i2c_arm); pozostałe (np. i2c-13/14) to DDC HDMI
if [[ -e /dev/i2c-1 ]]; then
  i2cdetect -y 1 2>&1 | ind
  pass "I2C: magistrala i2c-1 (GPIO2/3) dostępna"
else fail "I2C: brak i2c-1 (dtparam=i2c_arm=on w config.txt, moduł i2c-dev)"; fi

sec "SPI"
ls /dev/spidev* 2>/dev/null | ind
ls /dev/spidev* >/dev/null 2>&1 && pass "SPI: spidev obecny" || fail "SPI wyłączone (dtparam=spi=on)"

sec "AUDIO / HDMI"
aplay -l 2>&1 | ind
aplay -l 2>/dev/null | grep -qi 'hdmi' && pass "Audio: HDMI" || fail "Audio HDMI (brak karty - podłącz monitor?)"
for s in /sys/class/drm/card*-HDMI-*/status; do
  [[ -e "$s" ]] && echo "      $(basename "$(dirname "$s")"): $(cat "$s")"
done
ls /sys/class/drm/ | grep -q HDMI && pass "HDMI: wyjścia DRM (vc4-kms-v3d)" || fail "HDMI/DRM"
dmesg | grep -iE 'vc4|hdmi' | tail -5 | ind

sec "ZAŁADOWANE MODUŁY (wybrane)"
lsmod | grep -E 'brcm|macb|vc4|i2c|spi|snd|xhci|rp1|pcie' | ind

echo; echo "Raport zapisany: $LOG"
PERIPH_TEST
chmod +x "$ROOT/usr/local/sbin/peripherals-test.sh"

# ---- przełącznik peryferiów przez DT/config.txt (zadanie 3: wyłącz/włącz) ----
cat > "$ROOT/usr/local/sbin/periph-toggle.sh" <<'PERIPH_TOGGLE'
#!/bin/bash
# Włącza/wyłącza peryferium zmianą Device Tree (config.txt: dtparam / dtoverlay).
# NIE używa raspi-config. Po zmianie wymagany reboot.
# Użycie: periph-toggle.sh <audio|i2c|spi|bt|wifi|pcie> <on|off>
set -e
[[ $EUID -eq 0 ]] || { echo "uruchom jako root"; exit 1; }
CFG=/boot/config.txt
[[ -f $CFG ]] || CFG=/boot/firmware/config.txt
dev="$1"; state="$2"
[[ -n "$dev" && ( "$state" == on || "$state" == off ) ]] || { sed -n '2,5p' "$0"; exit 1; }

cp -a "$CFG" "$CFG.bak.$(date +%s)"
drop() { sed -i -E "/^[[:space:]]*#?[[:space:]]*$1[[:space:]]*$/d" "$CFG"; }
add()  { echo "$1" >> "$CFG"; }

case "$dev" in
  audio) drop 'dtparam=audio=(on|off)'; add "dtparam=audio=$state" ;;
  i2c)   drop 'dtparam=i2c_arm=(on|off)'; add "dtparam=i2c_arm=$state" ;;
  spi)   drop 'dtparam=spi=(on|off)';     add "dtparam=spi=$state" ;;
  bt)    drop 'dtoverlay=disable-bt'; [[ $state == off ]] && add "dtoverlay=disable-bt" ;;
  wifi)  drop 'dtoverlay=disable-wifi'; [[ $state == off ]] && add "dtoverlay=disable-wifi" ;;
  pcie)  drop 'dtparam=pciex1'; [[ $state == on ]] && add "dtparam=pciex1" ;;
  *) echo "nieznane peryferium: $dev"; exit 1 ;;
esac
echo "OK: $dev -> $state w $CFG (kopia: $CFG.bak.*). Zrób reboot, potem: peripherals-test.sh"
PERIPH_TOGGLE
chmod +x "$ROOT/usr/local/sbin/periph-toggle.sh"

# ---- notatka ----
cat > "$ROOT/root/NOTATKA-gentoo.md" <<'NOTE'
# Gentoo na Raspberry Pi 5 - notatka

## Dlaczego binhost / cross-kompilacja zamiast kompilowania na RPi?
- RPi5 (4x Cortex-A76, 2 GB RAM, karta SD) kompiluje wielkie pakiety (gcc, llvm, rust)
  godzinami; 2 GB RAM + swap na SD = OOM-y i zużycie karty (zapisy).
- Binhost Gentoo (distfiles.gentoo.org/releases/arm64/binpackages) udostępnia gotowe pakiety
  arm64 zbudowane na mocnych serwerach i podpisane GPG (getuto, binpkg-request-signature).
  `emerge --getbinpkg --usepkg` instaluje je bez kompilacji (sekundy zamiast godzin).
- Ten system został zbudowany na PC: stage3 arm64 + chroot z qemu-user (emulacja ARM64)
  i pakiety z binhosta - RPi niczego nie kompilowało.
- Alternatywa: crossdev (toolchain aarch64 na x86 PC) - szybka kompilacja natywnym
  kompilatorem hosta, ale wymaga własnego utrzymania sysroot i binpkg-ów.
- Kompromis: binhost = szybko, ale flagi USE/CFLAGS muszą pasować do binhosta,
  inaczej emerge i tak zbuduje pakiet ze źródeł.

## Peryferia i Device Tree
- Raport z dowodami:  sudo peripherals-test.sh   -> /var/log/peripherals-report.txt
- W raporcie dla każdego urządzenia: sterownik (symlink `driver`) i węzeł DT (`of_node`).
  Przykłady do omówienia:
    * Ethernet eth0: sterownik `macb` (Cadence GEM w RP1), węzeł DT pod `/axi/pcie@1000120000/rp1/ethernet@...`
      compatible `raspberrypi,rp1-gem` / `cdns,macb`
    * WiFi wlan0: sterownik `brcmfmac` (CYW43455, SDIO), węzeł DT `mmc` (`brcm,bcm4329-fmac`),
      firmware w /lib/firmware/brcm/
    * I2C/SPI/GPIO: kontrolery w RP1 (`i2c-designware`, `spi-dw`/spidev, `pinctrl-rp1`),
      włączane parametrami `dtparam=i2c_arm=on`, `dtparam=spi=on`
- Sprawdzenie DT: `dtc -I fs -O dts /proc/device-tree | less`
  lub `ls /proc/device-tree`, `cat /proc/device-tree/<węzeł>/status` (okay/disabled)

## Celowe wyłączenie i włączenie peryferium (bez raspi-config)
  sudo periph-toggle.sh audio off   # dtparam=audio=off w /boot/config.txt
  sudo reboot
  aplay -l                          # karta HDMI zniknęła (dowód)
  sudo periph-toggle.sh audio on
  sudo reboot
  aplay -l                          # karta wróciła (dowód)
Analogicznie: i2c, spi, bt, wifi, pcie. Mechanizm: firmware RPi łączy overlay/parametry
z config.txt z bazowym DTB (bcm2712-rpi-5-b.dtb) i ustawia status = "okay"/"disabled".
NOTE

# ------------------------------ skrypt w chroot ------------------------------
cat > "$ROOT/setup-chroot.sh" <<'CHROOT_SETUP'
#!/bin/bash
set -Eeuo pipefail
source /setup.env
env-update; source /etc/profile
say() { echo "[chroot] $*"; }

say "Konfiguracja Portage + binhost"
mkdir -p /var/db/repos/gentoo /etc/portage/package.accept_keywords
if [[ ! -e /etc/portage/binrepos.conf ]]; then
  mkdir -p /etc/portage/binrepos.conf
  cat > /etc/portage/binrepos.conf/gentoobinhost.conf <<EOF
[gentoobinhost]
priority = 1
sync-uri = https://distfiles.gentoo.org/releases/arm64/binpackages/23.0/arm64/
EOF
fi
cat >> /etc/portage/make.conf <<EOF

# --- dodane przez gentoo-rpi5-flash.sh ---
MAKEOPTS="-j4"
FEATURES="\${FEATURES} getbinpkg binpkg-request-signature"
ACCEPT_LICENSE="* -@EULA"
EOF
cat > /etc/portage/package.accept_keywords/rpi <<EOF
sys-kernel/raspberrypi-image ~arm64
sys-boot/raspberrypi-firmware ~arm64
EOF

getuto || true
emerge-webrsync

install_pkgs() {
  if ! emerge --ask=n --getbinpkg --usepkgonly --noreplace "$@"; then
    say "UWAGA: brak części binpkg - dla brakujących nastąpi kompilacja (wolno pod qemu)"
    emerge --ask=n --getbinpkg --usepkg --noreplace "$@"
  fi
}

say "Instalacja jądra RPi, firmware i narzędzi (z binhosta)"
install_pkgs \
  sys-kernel/raspberrypi-image sys-boot/raspberrypi-firmware sys-kernel/linux-firmware \
  net-wireless/wpa_supplicant net-wireless/iw net-wireless/wireless-regdb \
  net-misc/dhcpcd net-misc/openssh net-misc/chrony app-admin/sudo app-admin/sysklogd \
  sys-apps/usbutils sys-apps/pciutils sys-apps/ethtool sys-apps/i2c-tools sys-apps/dtc \
  dev-libs/libgpiod media-sound/alsa-utils app-editors/nano sys-apps/less

say "mDNS (avahi) - żeby działało ssh user@hostname.local (opcjonalne)"
( install_pkgs net-dns/avahi sys-auth/nss-mdns ) || say "UWAGA: avahi/nss-mdns nie zainstalowane - użyj adresu IP z routera"
if ls /usr/lib*/libnss_mdns_minimal.so* >/dev/null 2>&1; then
  sed -i 's/^hosts:.*/hosts:          files mdns_minimal [NOTFOUND=return] dns/' /etc/nsswitch.conf
  sed -i 's/^#\?\s*use-ipv6=.*/use-ipv6=no/' /etc/avahi/avahi-daemon.conf 2>/dev/null || true
  for s in dbus avahi-daemon; do rc-update add "$s" default || true; done
fi

say "Strefa czasowa, locale, klawiatura, hostname"
ln -sf "/usr/share/zoneinfo/$TIMEZONE" /etc/localtime
echo "$TIMEZONE" > /etc/timezone
sed -i -E 's/^#\s*(en_US\.UTF-8 UTF-8)/\1/; s/^#\s*(pl_PL\.UTF-8 UTF-8)/\1/' /etc/locale.gen
grep -q '^pl_PL.UTF-8' /etc/locale.gen || echo 'pl_PL.UTF-8 UTF-8' >> /etc/locale.gen
grep -q '^en_US.UTF-8' /etc/locale.gen || echo 'en_US.UTF-8 UTF-8' >> /etc/locale.gen
locale-gen
eselect locale set pl_PL.utf8 || eselect locale set en_US.utf8 || true
env-update
echo "hostname=\"$TARGET_HOSTNAME\"" > /etc/conf.d/hostname
sed -i "s/^keymap=.*/keymap=\"$KEYMAP\"/" /etc/conf.d/keymaps || true
sed -i "s/^clock=.*/clock=\"UTC\"/" /etc/conf.d/hwclock 2>/dev/null || true

say "Użytkownik, sudo, blokada roota"
for g in wheel audio video usb i2c spi gpio; do getent group "$g" >/dev/null || groupadd -r "$g"; done
id "$NEW_USER" >/dev/null 2>&1 || useradd -m -G wheel,audio,video,usb,i2c,spi,gpio -s /bin/bash "$NEW_USER"
usermod -p "$PASS_HASH" "$NEW_USER"
passwd -l root
mkdir -p /etc/sudoers.d
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/10-wheel
chmod 440 /etc/sudoers.d/10-wheel
mkdir -p /etc/udev/rules.d
cat > /etc/udev/rules.d/99-rpi-gpio.rules <<'EOF'
SUBSYSTEM=="gpio", KERNEL=="gpiochip*", GROUP="gpio", MODE="0660"
KERNEL=="i2c-[0-9]*", GROUP="i2c", MODE="0660"
KERNEL=="spidev[0-9]*", GROUP="spi", MODE="0660"
EOF

say "SSH"
if [[ -n "$SSH_PUBKEY" ]]; then
  install -d -m 700 -o "$NEW_USER" -g "$NEW_USER" "/home/$NEW_USER/.ssh"
  echo "$SSH_PUBKEY" > "/home/$NEW_USER/.ssh/authorized_keys"
  chown "$NEW_USER:$NEW_USER" "/home/$NEW_USER/.ssh/authorized_keys"
  chmod 600 "/home/$NEW_USER/.ssh/authorized_keys"
  PASSAUTH=no
else
  PASSAUTH=yes
fi
mkdir -p /etc/ssh/sshd_config.d
grep -qE '^\s*Include\s+/etc/ssh/sshd_config.d' /etc/ssh/sshd_config || \
  sed -i '1i Include /etc/ssh/sshd_config.d/*.conf' /etc/ssh/sshd_config
cat > /etc/ssh/sshd_config.d/10-hardening.conf <<EOF
PermitRootLogin no
PasswordAuthentication $PASSAUTH
PubkeyAuthentication yes
AllowUsers $NEW_USER
EOF

say "Sieć (Ethernet DHCP + opcjonalnie WiFi)"
if [[ -n "$WIFI_SSID" ]]; then
  mkdir -p /etc/wpa_supplicant
  {
    echo "ctrl_interface=DIR=/run/wpa_supplicant GROUP=wheel"
    echo "update_config=1"
    echo "country=$WIFI_COUNTRY"
    if [[ -n "$WIFI_PSK" ]]; then wpa_passphrase "$WIFI_SSID" "$WIFI_PSK" | grep -v '#psk'; 
    else printf 'network={\n\tssid="%s"\n\tkey_mgmt=NONE\n}\n' "$WIFI_SSID"; fi
  } > /etc/wpa_supplicant/wpa_supplicant.conf
  chmod 600 /etc/wpa_supplicant/wpa_supplicant.conf
fi
echo "country=$WIFI_COUNTRY" > /etc/conf.d/wireless-regdom 2>/dev/null || true

# WiFi: uzupełnienie plików firmware CYW43455 jeśli linux-firmware ich nie zawiera
FWD=/lib/firmware/brcm
mkdir -p "$FWD"
if [[ ! -e $FWD/brcmfmac43455-sdio.txt ]]; then
  curl -fsSL -o "$FWD/brcmfmac43455-sdio.txt" \
    https://github.com/RPi-Distro/firmware-nonfree/raw/bookworm/debian/config/brcm80211/brcm/brcmfmac43455-sdio.txt \
    || say "UWAGA: nie pobrano brcmfmac43455-sdio.txt (sprawdź WiFi po starcie: dmesg | grep brcm)"
fi
[[ -e $FWD/brcmfmac43455-sdio.raspberrypi,5-model-b.txt ]] || \
  ln -sf brcmfmac43455-sdio.txt "$FWD/brcmfmac43455-sdio.raspberrypi,5-model-b.txt" || true

say "Usługi OpenRC"
for s in sshd dhcpcd chronyd sysklogd; do rc-update add "$s" default || true; done

say "Zakończono konfigurację w chroot"
CHROOT_SETUP
chmod +x "$ROOT/setup-chroot.sh"

LOGFILE="${LOGFILE:-$REAL_HOME/gentoo-rpi5-flash.log}"
log "Uruchamianie instalacji w chroot (to potrwa - pobieranie drzewa Portage i binpkg)..."
log "Pełny log: $LOGFILE (zawiera hash hasła - usuń po instalacji)"
set +e
chroot "$ROOT" /bin/bash -x /setup-chroot.sh 2>&1 | tee "$LOGFILE" | grep --line-buffered -E '^\[chroot\]|^ \* |error|Error|ERROR'
CH_RC=${PIPESTATUS[0]}
set -e
if [[ $CH_RC -ne 0 ]]; then
  warn "Instalacja w chroot zakończyła się błędem (kod $CH_RC). Ostatnie linie logu:"
  tail -15 "$LOGFILE" >&2
  die "Przerwano - karta jest niekompletna. Pełny log: $LOGFILE"
fi

# ------------------------------ fstab, cmdline, config.txt -------------------
log "Zapis fstab, cmdline.txt, config.txt..."
cat > "$ROOT/etc/fstab" <<EOF
# <fs>                    <mount>  <type>  <opts>                 <dump> <pass>
PARTUUID=${DISKID}-01     /boot    vfat    defaults,noatime       0 2
PARTUUID=${DISKID}-02     /        ext4    defaults,noatime       0 1
EOF

cat > "$ROOT/boot/cmdline.txt" <<EOF
console=serial0,115200 console=tty1 root=PARTUUID=${DISKID}-02 rootfstype=ext4 rootwait fsck.repair=yes cfg80211.ieee80211_regdom=${WIFI_COUNTRY}
EOF

KERNEL_LINE=""
if   [[ -f "$ROOT/boot/kernel_2712.img" ]]; then KERNEL_LINE="kernel=kernel_2712.img"
elif [[ -f "$ROOT/boot/kernel8.img"     ]]; then KERNEL_LINE="kernel=kernel8.img"
else warn "Nie znaleziono kernel_2712.img/kernel8.img w /boot - sprawdź instalację raspberrypi-image!"; fi
ls "$ROOT/boot" | head -50

cat > "$ROOT/boot/config.txt" <<EOF
# Gentoo na RPi5 - konfiguracja (edytowana ręcznie / periph-toggle.sh)
arm_64bit=1
${KERNEL_LINE}
enable_uart=1
disable_splash=1

# Wideo + audio HDMI (KMS)
dtoverlay=vc4-kms-v3d
dtparam=audio=on
max_framebuffers=2

# Magistrale (GPIO/I2C/SPI)
dtparam=i2c_arm=on
dtparam=spi=on

# Złącze PCIe x1 (FFC) - odkomentuj dla NVMe/HAT; PCIe Gen3: dtparam=pciex1_gen=3
dtparam=pciex1
EOF

rm -f "$ROOT/setup.env" "$ROOT/setup-chroot.sh"
rm -f "$ROOT/usr/bin/qemu-aarch64-static" 2>/dev/null || true

log "Weryfikacja zainstalowanego systemu..."
ERR=0
chk() { if eval "$2"; then echo "   ${C_G}OK${C_0}   $1"; else echo "   ${C_R}BRAK${C_0} $1"; ERR=1; fi; }
chk "jądro RPi w /boot"                 '[[ -f "$ROOT/boot/kernel_2712.img" || -f "$ROOT/boot/kernel8.img" ]]'
chk "DTB RPi5 (bcm2712-rpi-5-b.dtb)"    '[[ -f "$ROOT/boot/bcm2712-rpi-5-b.dtb" ]]'
chk "overlays/ w /boot"                 '[[ -d "$ROOT/boot/overlays" ]]'
chk "config.txt i cmdline.txt"          '[[ -f "$ROOT/boot/config.txt" && -f "$ROOT/boot/cmdline.txt" ]]'
chk "moduły jądra w /lib/modules"       'ls "$ROOT"/lib/modules/*/modules.dep >/dev/null 2>&1'
chk "firmware brcm (WiFi)"              'ls "$ROOT"/lib/firmware/brcm/brcmfmac43455-sdio* >/dev/null 2>&1'
chk "sshd + hardening"                  '[[ -f "$ROOT/etc/ssh/sshd_config.d/10-hardening.conf" && -x "$ROOT/usr/sbin/sshd" ]]'
chk "użytkownik $NEW_USER"              'grep -q "^$NEW_USER:" "$ROOT/etc/passwd"'
chk "skrypty peryferiów"                '[[ -x "$ROOT/usr/local/sbin/peripherals-test.sh" && -x "$ROOT/usr/local/sbin/periph-toggle.sh" ]]'
chk "usługi sshd/dhcpcd w runlevel"     '[[ -L "$ROOT/etc/runlevels/default/sshd" && -L "$ROOT/etc/runlevels/default/dhcpcd" ]]'
if [[ $ERR -ne 0 ]]; then
  warn "Weryfikacja wykryła braki (patrz wyżej) - karta może się nie uruchomić poprawnie."
fi

log "Synchronizacja i odmontowanie..."
cleanup; MOUNTED=0
trap - EXIT

log "Kontrola systemów plików (tylko odczyt)..."
fsck.vfat -n "$P1" >/dev/null 2>&1 && echo "   boot: OK" || warn "fsck.vfat zgłosił uwagi dla $P1"
e2fsck -fn "$P2"  >/dev/null 2>&1 && echo "   root: OK" || warn "e2fsck zgłosił uwagi dla $P2"
sync; blockdev --flushbufs "$DEV" 2>/dev/null || true
if command -v udisksctl >/dev/null; then udisksctl power-off -b "$DEV" >/dev/null 2>&1 && log "Kartę można bezpiecznie wyjąć." || true
elif command -v eject >/dev/null; then eject "$DEV" 2>/dev/null || true; fi

cat <<EOF

${C_G}GOTOWE.${C_0} Włóż kartę do Raspberry Pi 5 i uruchom.
  Logowanie:  ssh ${NEW_USER}@${TARGET_HOSTNAME}.local   (lub adres IP z routera)
  Root:       zablokowany (sudo dla użytkownika ${NEW_USER})
  Po starcie: sudo peripherals-test.sh        # raport peryferiów
              sudo periph-toggle.sh audio off  # wyłącz przez DT, reboot, test
              sudo periph-toggle.sh audio on   # włącz z powrotem, reboot, test
  Notatka:    /root/NOTATKA-gentoo.md  (binhost vs crossdev, sterowniki + DT)
EOF
