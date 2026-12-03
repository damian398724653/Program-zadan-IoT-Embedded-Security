#!/usr/bin/env bash
###############################################################################
# Yocto.sh
#
# Yocto (scarthgap) + measured boot (TPM2) + OP-TEE + PKCS#11 (TPM i TEE)
# + LUKS na partycji danych z kluczem zapieczetowanym w TPM (polityka PCR).
#
# PROFILE (--profile / zmienna PROFILE):
#   rpi5        MACHINE=raspberrypi5, TPM Infineon SLB9670/9672 na SPI,
#               obraz .wic zapisywany na wskazane urzadzenie (np. /dev/sdb)
#   qemu-tpm    MACHINE=qemuarm64 + programowy TPM (swtpm) - test measured
#               boot / LUKS+TPM / PKCS#11 na TPM bez sprzetu
#   qemu-optee  MACHINE=qemuarm64-secureboot (meta-arm: TF-A + OP-TEE):
#               xtest + PKCS#11 TA + libckteec/libp11/OpenSC
#
# UZYCIE:  ./zadanie-04/artefakty/Yocto.sh [etap] [--profile P] [--disk /dev/sdX]
#   etapy: all (domyslnie) | check | layers | gen | verify | build | flash
#          | rebuild | run | notes
#   gen    = tylko wygeneruj warstwy + NOTATKA.md (offline, bez sieci)
#
# ZASADY:
#  - skrypt NIGDY nie robi apt install / upgrade - tylko raportuje braki;
#  - NIEODWRACALNE operacje (OTP RPi, luksFormat, zapis na dysk) sa albo
#    reczne (MANUAL-IRREVERSIBLE.md), albo wymagaja wpisania nazwy urzadzenia.
###############################################################################
set -euo pipefail
IFS=$'\n\t'

# ---------------------------------------------------------------------------
# KONFIGURACJA
# ---------------------------------------------------------------------------
WORKDIR="${WORKDIR:-$HOME/yocto-secure}"
YOCTO_BRANCH="${YOCTO_BRANCH:-scarthgap}"
IMAGE_NAME="secure-image"
PROFILE="${PROFILE:-}"
TARGET_DISK="${TARGET_DISK:-}"            # puste = zapytaj na starcie
DEV_LOGIN="${DEV_LOGIN:-1}"               # 1 = root bez hasla (debug-tweaks)
STATIC_IP="${STATIC_IP:-192.168.50.2/24}"
TPM_OVERLAY="${TPM_OVERLAY:-tpm-slb9670}" # NIE uzywaj -10mhz (brak reguly w kernelu)
# Opcjonalnie (domyslnie puste = nic nie dopisujemy). Przy sprawnym module zwykle NIEPOTRZEBNE;
# wczesniejszy blad tpm_tis_spi -110 byl spowodowany uszkodzonym modulem TPM, nie konfiguracja.
# Jesli Twoj modul wymaga wymuszenia pinu RESET: np. 24 -> gpio=24=op,dh w config.txt
TPM_RESET_GPIO="${TPM_RESET_GPIO:-}"
LOG_DIR="${WORKDIR}/logs"
LOCK_FILE="${WORKDIR}/layers.lock"        # przypiete rewizje = powtarzalny build
STAGE="all"

C_RED='\033[0;31m'; C_GRN='\033[0;32m'; C_YEL='\033[1;33m'; C_BLU='\033[0;34m'; C_NC='\033[0m'
info()  { echo -e "${C_BLU}[INFO]${C_NC} $*"; }
ok()    { echo -e "${C_GRN}[ OK ]${C_NC} $*"; }
warn()  { echo -e "${C_YEL}[WARN]${C_NC} $*"; }
err()   { echo -e "${C_RED}[FAIL]${C_NC} $*"; }
step()  { echo -e "\n${C_BLU}==>${C_NC} $*"; }
die()   { err "$*"; exit 1; }
w()     { mkdir -p "$(dirname "$1")"; cat > "$1"; }   # w <plik> <<'EOF'

usage() { sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [ $# -gt 0 ]; do
    case "$1" in
        --profile) PROFILE="${2:?brak wartosci}"; shift 2 ;;
        --disk)    TARGET_DISK="${2:?brak wartosci}"; shift 2 ;;
        -h|--help) usage 0 ;;
        all|check|layers|gen|verify|build|flash|rebuild|run|notes) STAGE="$1"; shift ;;
        *) usage 1 ;;
    esac
done

# czytanie z terminala; zwraca 1 przy braku tty/EOF
ask() { # ask "pytanie" zmienna
    local __a
    if [ -t 0 ]; then read -r -p "$1" __a || return 1; else return 1; fi
    printf -v "$2" '%s' "$__a"
}
confirm_yn() { local a; ask "$1 [t/N]: " a || return 1; [[ "$a" =~ ^[tTyY]$ ]]; }

###############################################################################
# PROFIL
###############################################################################
select_profile() {
    if [ -z "$PROFILE" ]; then
        if [ -t 0 ]; then
            echo "Wybierz profil:"
            echo "  1) rpi5        - Raspberry Pi 5 + TPM SPI (obraz na karte SD)"
            echo "  2) qemu-tpm    - QEMU ARM64 + programowy TPM (swtpm)"
            echo "  3) qemu-optee  - QEMU ARM64 + OP-TEE (xtest, PKCS#11 TA)"
            local c; ask "Numer [1]: " c || c=1
            case "${c:-1}" in 2) PROFILE=qemu-tpm ;; 3) PROFILE=qemu-optee ;; *) PROFILE=rpi5 ;; esac
        else
            PROFILE=rpi5
        fi
    fi
    case "$PROFILE" in
        rpi5)
            MACHINE="raspberrypi5"; LUKS_DATA_DEV="/dev/mmcblk0p3" ;;
        qemu-tpm)
            MACHINE="qemuarm64"; LUKS_DATA_DEV="/dev/disk/by-id/virtio-LUKSDATA" ;;
        qemu-optee)
            MACHINE="qemuarm64-secureboot"; LUKS_DATA_DEV="/dev/disk/by-id/virtio-LUKSDATA" ;;
        *) die "Nieznany profil: $PROFILE (rpi5|qemu-tpm|qemu-optee)" ;;
    esac
    BUILD_DIR="${WORKDIR}/build-${PROFILE}"
    mkdir -p "$WORKDIR" "$LOG_DIR"
    info "Profil: $PROFILE  (MACHINE=$MACHINE, build: $BUILD_DIR)"
}

###############################################################################
# WYBOR DYSKU DOCELOWEGO (na starcie) - tylko profil rpi5
###############################################################################
validate_disk() {
    local d="$1"
    [[ "$d" == /dev/* ]]      || { err "Podaj sciezke /dev/..., np. /dev/sdb"; return 1; }
    [ -b "$d" ]               || { err "$d nie jest urzadzeniem blokowym (sprawdz lsblk)"; return 1; }
    # nigdy dysk systemowy hosta
    local sysmnt
    sysmnt=$(lsblk -nro MOUNTPOINT "$d" 2>/dev/null | grep -E '^(/|/home|/boot|/boot/efi|/usr|/var|/opt|/nix|\[SWAP\])$' || true)
    if [ -n "$sysmnt" ]; then
        err "$d zawiera zamontowane partycje systemowe hosta ($(echo "$sysmnt" | tr '\n' ' ')) - ODMAWIAM."
        return 1
    fi
    local rootsrc rootdisk
    rootsrc=$(findmnt -no SOURCE / 2>/dev/null || true)
    rootdisk=$(lsblk -no PKNAME "$rootsrc" 2>/dev/null | head -1 || true)
    if [ -n "$rootdisk" ] && [ "/dev/$rootdisk" = "$d" ]; then
        err "$d to dysk z systemem hosta (/ jest na /dev/$rootdisk) - ODMAWIAM."
        return 1
    fi
    return 0
}

ask_target_disk() {
    [ "$PROFILE" = "rpi5" ] || return 0
    if [ -z "$TARGET_DISK" ]; then
        if [ ! -t 0 ]; then
            warn "Brak TTY i brak --disk: pomijam zapis na dysk (zrobisz to pozniej: $0 flash --disk /dev/sdX)."
            return 0
        fi
        step "Dysk docelowy dla obrazu"
        lsblk -o NAME,SIZE,TYPE,MODEL,TRAN,RM,MOUNTPOINT 2>/dev/null || true
        echo
        while :; do
            ask "Na jaka sciezke wgrac obraz (np. /dev/sdb; ENTER = nie wgrywaj teraz): " TARGET_DISK || { TARGET_DISK=""; break; }
            [ -z "$TARGET_DISK" ] && { info "Zapis na dysk pominiety."; break; }
            validate_disk "$TARGET_DISK" && break
            TARGET_DISK=""
        done
    else
        validate_disk "$TARGET_DISK" || die "Niepoprawny --disk / TARGET_DISK: $TARGET_DISK"
    fi
    [ -n "$TARGET_DISK" ] && ok "Dysk docelowy: $TARGET_DISK (zapis dopiero po potwierdzeniu na koncu builda)"
    return 0
}

###############################################################################
# 1. SPRAWDZENIE HOSTA (nic nie instaluje)
###############################################################################
check_host() {
    step "Sprawdzam system i narzedzia (bez instalowania czegokolwiek)"
    if [ -f /etc/os-release ]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        info "Wykryto: $PRETTY_NAME"
        [[ "${ID:-}" == "ubuntu" ]] || warn "Skrypt pisany pod Ubuntu 24.04 (wykryto ${ID:-?}) - bez gwarancji."
    fi

    local required_pkgs=(
        gawk wget git diffstat unzip texinfo gcc-multilib build-essential
        chrpath socat cpio python3 python3-pip python3-pexpect xz-utils
        debianutils iputils-ping python3-git python3-jinja2 libegl1
        python3-subunit mesa-common-dev zstd liblz4-tool file locales
        libacl1-dev bmap-tools device-tree-compiler swig libssl-dev automake
        libtool pkg-config
    )
    local missing=() pkg
    for pkg in "${required_pkgs[@]}"; do dpkg -s "$pkg" >/dev/null 2>&1 || missing+=("$pkg"); done
    local missing_bins=() bin
    for bin in git wget python3 make gcc g++ tar bzip2 openssl dtc; do
        command -v "$bin" >/dev/null 2>&1 || missing_bins+=("$bin")
    done
    if [ ${#missing[@]} -gt 0 ] || [ ${#missing_bins[@]} -gt 0 ]; then
        err "Brakujace pakiety/narzedzia - zainstaluj RECZNIE i uruchom ponownie:"
        [ ${#missing[@]} -gt 0 ] && { echo; echo "    sudo apt update"; echo "    sudo apt install -y ${missing[*]}"; }
        [ ${#missing_bins[@]} -gt 0 ] && echo "    Brakujace komendy: ${missing_bins[*]}"
        exit 1
    fi
    if [ "$PROFILE" = "qemu-tpm" ]; then
        for bin in swtpm swtpm_setup; do
            command -v "$bin" >/dev/null 2>&1 || { err "Profil qemu-tpm wymaga '$bin' na hoscie:"; echo "    sudo apt install -y swtpm swtpm-tools"; exit 1; }
        done
    fi
    locale -a 2>/dev/null | grep -qi "en_US.utf8" || { err "Brak locale en_US.UTF-8: sudo locale-gen en_US.UTF-8 && sudo update-locale LANG=en_US.UTF-8"; exit 1; }

    local avail_gb
    avail_gb=$(df --output=avail -BG "$HOME" | tail -1 | tr -dc '0-9')
    [ "${avail_gb:-0}" -ge 120 ] || warn "Wolne ~${avail_gb}GB w \$HOME; pelny build (poky+meta-arm+optee+rpi5) to 100-150GB."

    if [ -e /proc/sys/kernel/apparmor_restrict_unprivileged_userns ] \
       && [ "$(cat /proc/sys/kernel/apparmor_restrict_unprivileged_userns 2>/dev/null || echo ?)" = "1" ]; then
        warn "AppArmor blokuje unprivileged user namespaces - bitbake moze sie wywalic (PermissionError uid_map)."
        warn "Napraw (do restartu): echo 0 | sudo tee /proc/sys/kernel/apparmor_restrict_unprivileged_userns"
        warn "Na stale: 'kernel.apparmor_restrict_unprivileged_userns=0' w /etc/sysctl.d/60-apparmor-userns.conf"
    fi
    ok "Srodowisko wyglada OK."
}

###############################################################################
# 2. WARSTWY UPSTREAM (z przypieciem rewizji = powtarzalnosc)
###############################################################################
LAYERS=(
    "poky|https://git.yoctoproject.org/poky"
    "meta-openembedded|https://git.openembedded.org/meta-openembedded"
    "meta-raspberrypi|https://git.yoctoproject.org/meta-raspberrypi"
    "meta-arm|https://git.yoctoproject.org/meta-arm"
    "meta-security|https://git.yoctoproject.org/meta-security"
)

clone_layer() {
    local name="$1" url="$2" dest="${WORKDIR}/$1" pinned=""
    [ -f "$LOCK_FILE" ] && pinned=$(awk -v n="$name" '$1==n{print $2}' "$LOCK_FILE")
    if [ -d "$dest/.git" ]; then info "$name juz jest - pomijam."; return; fi
    info "Klonuje $name ($YOCTO_BRANCH)..."
    git clone --branch "$YOCTO_BRANCH" --depth 1 "$url" "$dest" >>"$LOG_DIR/clone.log" 2>&1 \
        || die "Klonowanie $name nieudane - zobacz $LOG_DIR/clone.log"
    if [ -n "$pinned" ] && [ "$(git -C "$dest" rev-parse HEAD)" != "$pinned" ]; then
        info "Przypinam $name do $pinned (layers.lock)"
        { git -C "$dest" fetch --depth 1 origin "$pinned" >>"$LOG_DIR/clone.log" 2>&1 \
            || git -C "$dest" fetch --unshallow >>"$LOG_DIR/clone.log" 2>&1; } || true
        git -C "$dest" checkout -q "$pinned" >>"$LOG_DIR/clone.log" 2>&1 \
            || warn "Nie udalo sie przypiac $name do $pinned - zostaje HEAD galezi."
    fi
}

fetch_layers() {
    step "Pobieram warstwy upstream do $WORKDIR"
    local e
    for e in "${LAYERS[@]}"; do clone_layer "${e%%|*}" "${e##*|}"; done
    if [ ! -f "$LOCK_FILE" ] || [ "${UPDATE_LOCK:-0}" = "1" ]; then
        : > "$LOCK_FILE"
        for e in "${LAYERS[@]}"; do
            echo "${e%%|*} $(git -C "${WORKDIR}/${e%%|*}" rev-parse HEAD)" >> "$LOCK_FILE"
        done
        ok "Zapisano rewizje warstw: $LOCK_FILE (zachowaj w repo - to gwarantuje powtarzalny build)"
    fi
    ok "Warstwy pobrane."
}

###############################################################################
# 3. WLASNE WARSTWY: BSP / DISTRO / APPS
###############################################################################
gen_layer_conf() { # nazwa priorytet [zaleznosci]
    local name="$1" prio="$2" deps="${3:-}"
    w "${WORKDIR}/meta-rpi5-${name}/conf/layer.conf" <<EOF
BBPATH .= ":\${LAYERDIR}"
BBFILES += "\${LAYERDIR}/recipes-*/*/*.bb \${LAYERDIR}/recipes-*/*/*.bbappend"
BBFILE_COLLECTIONS += "rpi5-${name}"
BBFILE_PATTERN_rpi5-${name} = "^\${LAYERDIR}/"
BBFILE_PRIORITY_rpi5-${name} = "${prio}"
LAYERSERIES_COMPAT_rpi5-${name} = "scarthgap"
EOF
    [ -n "$deps" ] && echo "LAYERDEPENDS_rpi5-${name} = \"${deps}\"" >> "${WORKDIR}/meta-rpi5-${name}/conf/layer.conf"
    return 0
}

# ---------------------------------------------------------------- BSP ------
gen_bsp_layer() {
    local L="${WORKDIR}/meta-rpi5-bsp"
    gen_layer_conf bsp 9

    # config.txt: bcm2712d0 MUSI byc przed overlayem TPM (inaczej brak spi0)
    local extra_cfg="dtoverlay=bcm2712d0\\ndtoverlay=${TPM_OVERLAY}\\n"
    [ -n "$TPM_RESET_GPIO" ] && extra_cfg+="gpio=${TPM_RESET_GPIO}=op,dh\\n"
    w "$L/recipes-bsp/rpi-config/rpi-config_%.bbappend" <<EOF
RPI_EXTRA_CONFIG += "${extra_cfg}"
EOF

    # fragment kernela: TPM (SPI i platform/QEMU), dm-crypt, krypto
    local cfg='# TPM 2.0 (SLB9670 na SPI; tpm-tis-device w QEMU virt)
CONFIG_TCG_TPM=y
CONFIG_TCG_TIS_CORE=y
CONFIG_TCG_TIS=y
CONFIG_TCG_TIS_SPI=y
CONFIG_HW_RANDOM_TPM=y
# dm-crypt / LUKS2
CONFIG_BLK_DEV_DM=y
CONFIG_DM_CRYPT=m
CONFIG_CRYPTO_XTS=y
CONFIG_CRYPTO_AES=y
CONFIG_CRYPTO_SHA256=y
CONFIG_CRYPTO_USER_API_HASH=y
CONFIG_CRYPTO_USER_API_SKCIPHER=y'
    local k
    for k in linux-raspberrypi linux-yocto; do
        w "$L/recipes-kernel/linux/files/secure-storage.cfg" <<<"$cfg"
        w "$L/recipes-kernel/linux/${k}_%.bbappend" <<'EOF'
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://secure-storage.cfg"
EOF
    done

    # tpm2-pytss vs cryptography >= 42.0.1: RSAPrivateNumbers jest teraz klasa
    # Rust (nie da sie po niej dziedziczyc) -> tpm2_ptool konczy sie TypeError.
    # Podmieniamy klase bazowa na czysto-pythonowy odpowiednik (kompozycja).
    w "$L/recipes-security/tpm2/python3-tpm2-pytss_%.bbappend" <<'EOF'
do_configure:prepend() {
    python3 - "${S}" <<'PYEOF'
import sys, pathlib
c = list(pathlib.Path(sys.argv[1]).rglob("tpm2_pytss/internal/crypto.py"))
if not c:
    print("crypto.py: nie znaleziono - pomijam")
    sys.exit(0)
f = c[0]
t = f.read_text()
pat = "class _MyRSAPrivateNumbers(rsa.RSAPrivateNumbers):"
if pat not in t:
    print("crypto.py: poprawka niepotrzebna")
    sys.exit(0)
compat = (
    "class _RSAPrivateNumbersCompat:\n"
    "    def __init__(self, p, q, d, dmp1, dmq1, iqmp, public_numbers):\n"
    "        self._v = (p, q, d, dmp1, dmq1, iqmp, public_numbers)\n"
    "    p = property(lambda s: s._v[0])\n"
    "    q = property(lambda s: s._v[1])\n"
    "    d = property(lambda s: s._v[2])\n"
    "    dmp1 = property(lambda s: s._v[3])\n"
    "    dmq1 = property(lambda s: s._v[4])\n"
    "    iqmp = property(lambda s: s._v[5])\n"
    "    public_numbers = property(lambda s: s._v[6])\n"
    "    def private_key(self, backend=None, *, unsafe_skip_rsa_key_validation=False):\n"
    "        real = rsa.RSAPrivateNumbers(*self._v)\n"
    "        return real.private_key(backend, unsafe_skip_rsa_key_validation=unsafe_skip_rsa_key_validation)\n\n\n"
)
t = t.replace(pat, compat + "class _MyRSAPrivateNumbers(_RSAPrivateNumbersCompat):")
f.write_text(t)
print("crypto.py: zalatano _MyRSAPrivateNumbers")
PYEOF
}
EOF

    # tee-supplicant musi dzialac od startu (laduje TA z /lib/optee_armtz); bez niego xtest wisi
    w "$L/recipes-security/optee/optee-client_%.bbappend" <<'EOF'
SYSTEMD_SERVICE:${PN}:append = " tee-supplicant.service"
SYSTEMD_AUTO_ENABLE:${PN} = "enable"

do_install:append() {
    install -d ${D}${systemd_system_unitdir}
    cat > ${D}${systemd_system_unitdir}/tee-supplicant.service <<UNIT
[Unit]
Description=OP-TEE supplicant (ladowanie TA)
ConditionPathExists=/dev/teepriv0

[Service]
ExecStart=${sbindir}/tee-supplicant
Restart=no

[Install]
WantedBy=multi-user.target
UNIT
}
FILES:${PN} += "${systemd_system_unitdir}/tee-supplicant.service"
EOF

    # OP-TEE: PKCS#11 TA (platformowy fragment - dla maszyny z meta-arm)
    w "$L/recipes-security/optee/optee-os_%.bbappend" <<'EOF'
# TA PKCS#11 (libckteec w optee-client rozmawia z tym TA)
EXTRA_OEMAKE:append:qemuarm64-secureboot = " CFG_PKCS11_TA=y"
EOF

    # uklad partycji RPi: boot / rootfs / cryptdata (pusta, pod LUKS)
    w "$L/wic/rpi5-secure.wks" <<'EOF'
# boot (FAT, firmware+kernel+config) | rootfs | cryptdata (surowa, LUKS tworzy luks-tpm-provision)
part /boot --source bootimg-partition --ondisk mmcblk0 --fstype=vfat --label boot --active --align 4096 --size 128
part / --source rootfs --ondisk mmcblk0 --fstype=ext4 --label root --align 4096
part --source empty --ondisk mmcblk0 --label cryptdata --align 4096 --size 1024
EOF
    ok "Warstwa meta-rpi5-bsp"
}

# -------------------------------------------------------------- DISTRO -----
gen_distro_layer() {
    local L="${WORKDIR}/meta-rpi5-distro"
    gen_layer_conf distro 9
    w "$L/conf/distro/secure-rpi5.conf" <<'EOF'
require conf/distro/poky.conf
DISTRO = "secure-rpi5"
DISTRO_NAME = "Secure RPi5 (TPM + TEE)"
DISTRO_VERSION = "1.0"

# systemd (tpm2 w DISTRO_FEATURES wlacza wsparcie TPM2 w userlandzie)
INIT_MANAGER = "systemd"
DISTRO_FEATURES:append = " tpm2 usrmerge"
DISTRO_FEATURES_BACKFILL_CONSIDERED:append = " sysvinit"

# licencja firmware WiFi RPi (packagegroup-base-extended)
LICENSE_FLAGS_ACCEPTED += "synaptics-killswitch"
EOF
    ok "Warstwa meta-rpi5-distro (DISTRO=secure-rpi5)"
}

# ---------------------------------------------------------------- APPS -----
gen_apps_layer() {
    local L="${WORKDIR}/meta-rpi5-apps"
    gen_layer_conf apps 10
    gen_apps_image "$L"
    gen_apps_network "$L"
    gen_apps_measured_boot "$L"
    gen_apps_luks "$L"
    gen_apps_pkcs11 "$L"
    gen_apps_verification "$L"
    ok "Warstwa meta-rpi5-apps"
}

gen_apps_image() {
    local L="$1"
    w "$L/recipes-core/images/${IMAGE_NAME}.bb" <<'EOF'
SUMMARY = "Obraz: measured boot + LUKS/TPM + PKCS#11 (TPM i TEE)"
LICENSE = "MIT"
require recipes-core/images/core-image-base.bb

IMAGE_FEATURES += "ssh-server-openssh package-management"

IMAGE_INSTALL:append = " \
    bash openssh-scp openssh-ssh tpm2-tools tpm2-pkcs11 tpm2-pkcs11-tools python3-tpm2-pytss python3-asn1crypto python3-pyyaml python3-cryptography python3-pyasn1 python3-pyasn1-modules libtss2-tcti-device opensc libp11 openssl \
    cryptsetup e2fsprogs e2fsprogs-mke2fs util-linux kernel-modules \
    static-eth0-network measured-boot luks-tpm pkcs11-demos lab-verification \
"
# OP-TEE tylko tam, gdzie istnieje platforma w meta-arm (QEMU), nie na RPi5
IMAGE_INSTALL:append:qemuarm64-secureboot = " optee-client optee-test optee-os-ta"
IMAGE_INSTALL:append:raspberrypi5 = " rpi-eeprom"

# partycja danych (LUKS) tylko na RPi
WKS_FILE:raspberrypi5 = "rpi5-secure.wks"
IMAGE_ROOTFS_EXTRA_SPACE = "262144"
EOF
}

gen_apps_network() {
    local L="$1"
    w "$L/recipes-core/static-eth0-network/files/10-eth0-static.network" <<EOF
[Match]
Name=eth0 end0

[Network]
Address=${STATIC_IP}
EOF
    w "$L/recipes-core/static-eth0-network/static-eth0-network_1.0.bb" <<'EOF'
SUMMARY = "Statyczny adres IP dla eth0/end0 (systemd-networkd)"
LICENSE = "CLOSED"
SRC_URI = "file://10-eth0-static.network"
S = "${WORKDIR}"

do_install() {
    install -d ${D}${sysconfdir}/systemd/network
    install -m 0644 ${WORKDIR}/10-eth0-static.network ${D}${sysconfdir}/systemd/network/
}
FILES:${PN} = "${sysconfdir}/systemd/network/10-eth0-static.network"
EOF
}

# ------------------------------------------------------ measured boot ------
gen_apps_measured_boot() {
    local L="$1" R="$1/recipes-security/measured-boot"
    w "$R/measured-boot_1.0.bb" <<'EOF'
SUMMARY = "Measured boot (software): rozszerza PCR 0-7 skrotami etapow bootu"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = " \
    file://measure-lib.sh \
    file://measured-boot.sh \
    file://pcr-map.sh \
    file://measured-boot.service \
    file://secureboot-state \
    file://luks-tpm.conf.in \
"
S = "${WORKDIR}"
inherit systemd
SYSTEMD_SERVICE:${PN} = "measured-boot.service"
SYSTEMD_AUTO_ENABLE = "enable"

# urzadzenie z partycja LUKS - ustawiane w local.conf per profil
LUKS_DATA_DEV ?= "/dev/mmcblk0p3"

do_install() {
    install -d ${D}${sbindir} ${D}${libdir}/luks-tpm ${D}${sysconfdir} ${D}${systemd_system_unitdir}
    install -m 0644 ${WORKDIR}/measure-lib.sh ${D}${libdir}/luks-tpm/measure-lib.sh
    install -m 0755 ${WORKDIR}/measured-boot.sh ${D}${sbindir}/measured-boot
    install -m 0755 ${WORKDIR}/pcr-map.sh ${D}${sbindir}/pcr-map
    install -m 0644 ${WORKDIR}/measured-boot.service ${D}${systemd_system_unitdir}/measured-boot.service
    install -m 0644 ${WORKDIR}/secureboot-state ${D}${sysconfdir}/secureboot-state
    sed "s|@LUKS_DATA_DEV@|${LUKS_DATA_DEV}|g" ${WORKDIR}/luks-tpm.conf.in > ${D}${sysconfdir}/luks-tpm.conf
    chmod 0644 ${D}${sysconfdir}/luks-tpm.conf
}
FILES:${PN} += "${libdir}/luks-tpm ${sysconfdir}/luks-tpm.conf ${sysconfdir}/secureboot-state"
RDEPENDS:${PN} = "bash tpm2-tools libtss2-tcti-device openssl coreutils"
EOF

    w "$R/files/secureboot-state" <<<'disabled'

    w "$R/files/luks-tpm.conf.in" <<'EOF'
# /etc/luks-tpm.conf - wspolna konfiguracja measured boot + LUKS/TPM
# (zmienne srodowiskowe maja pierwszenstwo - wygodne w testach)
: "${LUKS_DATA_DEV:=@LUKS_DATA_DEV@}"
: "${LUKS_NAME:=securedata}"
: "${LUKS_MOUNT:=/data}"
: "${TPM2TOOLS_TCTI:=device:/dev/tpmrm0}"
: "${PCR_BANK:=sha256}"
# PCR-y wchodzace do polityki sealingu (mapa: patrz pcr-map / NOTATKA.md)
: "${SEAL_PCRS:=0,1,4,5,7}"
: "${STATE_DIR:=/var/lib/luks-tpm}"
: "${BOOT_DIR:=/boot}"
: "${SECUREBOOT_STATE_FILE:=/etc/secureboot-state}"
: "${MEASURE_DONE_FILE:=/run/measured-boot.done}"
: "${TMPBASE:=/run}"
: "${CRYPTSETUP:=cryptsetup}"
: "${MKFS_EXT4:=mkfs.ext4}"
: "${MOUNT_CMD:=mount}"
: "${DEVMAPPER:=/dev/mapper}"
export TPM2TOOLS_TCTI
EOF

    w "$R/files/measured-boot.service" <<'EOF'
[Unit]
Description=Measured boot: rozszerzenie PCR 0-7 (etapy bootu)
After=local-fs.target
RequiresMountsFor=/boot
ConditionPathExists=!/run/measured-boot.done
Before=luks-tpm-unlock.service

[Service]
Type=oneshot
RemainAfterExit=yes
# Nie uzywamy dev-tpmrm0.device: w obrazie udev nie taguje wezla dla systemd (timeout 90 s przy starcie).
ExecStartPre=/bin/sh -c 'for i in $(seq 1 60); do [ -c /dev/tpmrm0 ] && exit 0; sleep 0.5; done; echo "brak /dev/tpmrm0" >&2; exit 1'
ExecStart=/usr/sbin/measured-boot

[Install]
WantedBy=multi-user.target
EOF

    w "$R/files/measure-lib.sh" <<'EOF'
# shellcheck shell=bash
# Biblioteka measured boot: lista zdarzen (PCR, skrot, opis) + symulacja extend.
# Ta SAMA funkcja measure_events sluzy do (a) faktycznego extend przy starcie
# i (b) PREDYKCJI PCR dla nowego kernela/konfiguracji przy aktualizacji.
LUKS_TPM_CONF="${LUKS_TPM_CONF:-/etc/luks-tpm.conf}"
# shellcheck disable=SC1090
[ -r "$LUKS_TPM_CONF" ] && . "$LUKS_TPM_CONF"
: "${BOOT_DIR:=/boot}" "${PCR_BANK:=sha256}" "${STATE_DIR:=/var/lib/luks-tpm}"
: "${SECUREBOOT_STATE_FILE:=/etc/secureboot-state}" "${SEAL_PCRS:=0,1,4,5,7}"
ZERO64=0000000000000000000000000000000000000000000000000000000000000000

sha_file() { sha256sum -- "$1" | cut -d' ' -f1; }
sha_str()  { printf '%s' "$1" | sha256sum | cut -d' ' -f1; }
_emit()    { printf '%s %s %s\n' "$1" "$2" "$3"; }
_emit_file() { # pcr etykieta sciezka  (brak pliku = deterministyczny marker)
    if [ -f "$3" ]; then _emit "$1" "$(sha_file "$3")" "$2"
    else _emit "$1" "$(sha_str "absent:$2")" "$2 [absent]"; fi
}

# measure_events [boot_dir] -> linie "PCR SKROT_HEX opis"
measure_events() {
    local bd="${1:-$BOOT_DIR}" model f k ov found=0
    local old_nullglob; old_nullglob=$(shopt -p nullglob || true); shopt -s nullglob
    model=$(tr -d '\0' < "${DT_MODEL_FILE:-/proc/device-tree/model}" 2>/dev/null || true)
    [ -n "$model" ] || model=unknown
    # PCR0: tozsamosc platformy
    _emit 0 "$(sha_str "platform-model=$model")" "platform model: $model"
    # PCR1: konfiguracja (config.txt, DTB, overlaye z config.txt)
    _emit_file 1 "config.txt" "$bd/config.txt"
    for f in "$bd"/*.dtb; do _emit_file 1 "dtb:$(basename "$f")" "$f"; done
    if [ -f "$bd/config.txt" ]; then
        while IFS= read -r ov; do
            [ -n "$ov" ] && _emit_file 1 "overlay:$ov" "$bd/overlays/$ov.dtbo"
        done < <(sed -n 's/^dtoverlay=\([^,[:space:]]*\).*/\1/p' "$bd/config.txt")
    fi
    # PCR4: kod "bootloadera" = obraz jadra (+ initramfs)
    for k in kernel_2712.img kernel8.img Image zImage; do
        if [ -f "$bd/$k" ]; then _emit_file 4 "kernel:$k" "$bd/$k"; found=1; break; fi
    done
    [ "$found" = 1 ] || _emit 4 "$(sha_str "absent:kernel")" "kernel [absent]"
    for f in "$bd"/initramfs* "$bd"/*.cpio*; do _emit_file 4 "initramfs:$(basename "$f")" "$f"; done
    # PCR5: konfiguracja bootloadera = linia polecen jadra
    _emit_file 5 "cmdline.txt" "$bd/cmdline.txt"
    # PCR7: stan secure boot (deklaratywny - patrz NOTATKA.md)
    local sb=disabled
    [ -r "$SECUREBOOT_STATE_FILE" ] && sb=$(tr -d '\n' < "$SECUREBOOT_STATE_FILE")
    _emit 7 "$(sha_str "secureboot-state=$sb")" "secure boot state: $sb"
    eval "$old_nullglob"
}

# shellcheck disable=SC2059
hex2bin() { local h=$1 i; for ((i=0; i<${#h}; i+=2)); do printf "\\x${h:i:2}"; done; }
pcr_extend_sim() { { hex2bin "$1"; hex2bin "$2"; } | sha256sum | cut -d' ' -f1; }

# predict_pcrs <baseline_file> [boot_dir] -> "PCR hex" dla PCR 0..7 po extend
predict_pcrs() {
    local base="$1" bd="${2:-$BOOT_DIR}" p pcr dig desc
    declare -A v
    for p in 0 1 2 3 4 5 6 7; do
        v[$p]=$(awk -v p="$p" '$1==p{print $2}' "$base" 2>/dev/null || true)
        [ -n "${v[$p]}" ] || v[$p]=$ZERO64
    done
    while read -r pcr dig desc; do
        v[$pcr]=$(pcr_extend_sim "${v[$pcr]}" "$dig")
    done < <(measure_events "$bd")
    for p in 0 1 2 3 4 5 6 7; do echo "$p ${v[$p]}"; done
}

read_pcr() { # numer -> hex
    local t; t=$(mktemp "${TMPBASE:-/run}/pcr.XXXXXX")
    tpm2_pcrread -Q -o "$t" "${PCR_BANK}:$1" && od -An -v -tx1 "$t" | tr -d ' \n'
    local rc=$?; rm -f "$t"; return $rc
}
EOF

    w "$R/files/measured-boot.sh" <<'EOF'
#!/bin/bash
# Rozszerza PCR 0-7 skrotami etapow bootu. Uruchamiane raz na boot.
set -euo pipefail
LIB="${LUKS_TPM_LIB:-/usr/lib/luks-tpm}"
# shellcheck disable=SC1091
. "$LIB/measure-lib.sh"
[ "$(id -u)" = 0 ] || { echo "wymaga root" >&2; exit 1; }
if [ -e "$MEASURE_DONE_FILE" ]; then echo "measured-boot: juz wykonane w tym boocie"; exit 0; fi
mkdir -p "$STATE_DIR"; chmod 700 "$STATE_DIR"

# baseline = PCR PRZED naszymi extend (wartosci z firmware, jesli cokolwiek mierzy)
: > "$STATE_DIR/pcr-baseline.txt"
for p in 0 1 2 3 4 5 6 7; do echo "$p $(read_pcr "$p")" >> "$STATE_DIR/pcr-baseline.txt"; done

: > "$STATE_DIR/events.log"
while read -r pcr dig desc; do
    tpm2_pcrextend "${pcr}:${PCR_BANK}=${dig}" >/dev/null
    echo "$pcr $dig $desc" >> "$STATE_DIR/events.log"
done < <(measure_events)

: > "$STATE_DIR/pcr-after.txt"
for p in 0 1 2 3 4 5 6 7; do echo "$p $(read_pcr "$p")" >> "$STATE_DIR/pcr-after.txt"; done
touch "$MEASURE_DONE_FILE"
echo "measured-boot: rozszerzono PCR (zdarzenia: $(wc -l < "$STATE_DIR/events.log"))"
EOF

    w "$R/files/pcr-map.sh" <<'EOF'
#!/bin/bash
# Pokazuje i objasnia mape PCR 0-7 + aktualne wartosci + zdarzenia, ktore je rozszerzyly.
set -euo pipefail
LIB="${LUKS_TPM_LIB:-/usr/lib/luks-tpm}"
# shellcheck disable=SC1091
. "$LIB/measure-lib.sh"
role=(
 "firmware/platforma  - tozsamosc platformy (model z DT)"
 "konfiguracja firmware - config.txt, *.dtb, dtoverlay=*.dtbo"
 "kod option ROM      - NIEUZYWANY (brak option ROM na RPi)"
 "konfiguracja option ROM - NIEUZYWANY"
 "kod bootloadera     - obraz jadra (kernel_2712.img/Image) + initramfs"
 "konfiguracja bootloadera - cmdline.txt (linia polecen jadra)"
 "producent platformy / resume - NIEUZYWANY"
 "polityka secure boot - deklaracja /etc/secureboot-state"
)
in_policy() { case ",$SEAL_PCRS," in *",$1,"*) echo "TAK";; *) echo "nie";; esac; }
echo "Bank: $PCR_BANK | polityka LUKS (SEAL_PCRS): $SEAL_PCRS"
echo "UWAGA: PCR mierzy userspace (measured-boot.service), NIE firmware."
echo
for p in 0 1 2 3 4 5 6 7; do
    printf 'PCR %d  [w polityce: %s]  %s\n' "$p" "$(in_policy "$p")" "${role[$p]}"
    printf '        wartosc: %s\n' "$(read_pcr "$p" 2>/dev/null || echo '(brak TPM)')"
    if [ -f "$STATE_DIR/events.log" ]; then
        awk -v p="$p" '$1==p{d=$2; $1=""; $2=""; printf "        <- %s...  %s\n", substr(d,1,16), $0}' "$STATE_DIR/events.log"
    fi
done
echo
echo "PCR 8-15: zarezerwowane dla OS/aplikacji (tu nieuzywane)."
EOF
}

# ------------------------------------------------------------ LUKS + TPM ---
gen_apps_luks() {
    local R="$1/recipes-security/luks-tpm"
    w "$R/luks-tpm_1.0.bb" <<'EOF'
SUMMARY = "LUKS2 na partycji danych, klucz zapieczetowany w TPM pod polityka PCR"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = " \
    file://luks-tpm-lib.sh \
    file://luks-tpm-provision.sh \
    file://luks-tpm-unlock.sh \
    file://luks-tpm-recover.sh \
    file://luks-tpm-reseal.sh \
    file://luks-tpm-update.sh \
    file://secure-update.sh \
    file://luks-tpm-unlock.service \
"
S = "${WORKDIR}"
inherit systemd
SYSTEMD_SERVICE:${PN} = "luks-tpm-unlock.service"
SYSTEMD_AUTO_ENABLE = "enable"

do_install() {
    install -d ${D}${sbindir} ${D}${libdir}/luks-tpm ${D}${systemd_system_unitdir} ${D}/data
    install -m 0644 ${WORKDIR}/luks-tpm-lib.sh ${D}${libdir}/luks-tpm/luks-tpm-lib.sh
    for f in provision unlock recover reseal update; do
        install -m 0755 ${WORKDIR}/luks-tpm-$f.sh ${D}${sbindir}/luks-tpm-$f
    done
    install -m 0755 ${WORKDIR}/secure-update.sh ${D}${sbindir}/secure-update
    install -m 0644 ${WORKDIR}/luks-tpm-unlock.service ${D}${systemd_system_unitdir}/
}
FILES:${PN} += "${libdir}/luks-tpm /data"
RDEPENDS:${PN} = "bash measured-boot cryptsetup e2fsprogs-mke2fs util-linux openssl tpm2-tools coreutils"
EOF

    w "$R/files/luks-tpm-unlock.service" <<'EOF'
[Unit]
Description=Auto-odblokowanie partycji danych (LUKS) kluczem z TPM
After=measured-boot.service local-fs.target
Wants=measured-boot.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/luks-tpm-unlock

[Install]
WantedBy=multi-user.target
EOF

    w "$R/files/luks-tpm-lib.sh" <<'EOF'
# shellcheck shell=bash
# Wspolne funkcje LUKS+TPM: seal / unseal pod polityka PCR.
LIB="${LUKS_TPM_LIB:-/usr/lib/luks-tpm}"
# shellcheck disable=SC1091
. "$LIB/measure-lib.sh"

die()  { echo "BLAD: $*" >&2; exit 1; }
log()  { echo "luks-tpm: $*"; }
need_root() { [ "$(id -u)" = 0 ] || die "wymaga root"; }
mkdir -p "$STATE_DIR" 2>/dev/null || true

tpm_cleanup() { tpm2_flushcontext -t >/dev/null 2>&1 || true; tpm2_flushcontext -s >/dev/null 2>&1 || true; }
# zwolnij obiekty przejsciowe miedzy krokami (nie ruszamy sesji); niezbedne bez menedzera zasobow
tflush() { tpm2_flushcontext -t >/dev/null 2>&1 || true; }

# seal_key <plik_klucza> <prefix_wyjsciowy> <selekcja bank:pcr,pcr> [<spec z wartosciami>]
# Bez 4. argumentu polityka = AKTUALNE PCR. Z 4. argumentem (np.
# sha256:0=<hex>,1=<hex>) polityka = PRZEWIDYWANE PCR (forward sealing).
seal_key() {
    local key=$1 out=$2 sel=$3 spec=${4:-$3} t rc=0
    t=$(mktemp -d "${TMPBASE}/luks-tpm.XXXXXX")
    {
        tpm2_createprimary -Q -C o -g sha256 -G ecc -c "$t/p.ctx" && tflush &&
        tpm2_startauthsession -Q -S "$t/trial.ctx" &&
        tpm2_policypcr -Q -S "$t/trial.ctx" -l "$spec" -L "$t/pol.digest" &&
        tpm2_flushcontext "$t/trial.ctx" &&
        tpm2_create -Q -C "$t/p.ctx" -L "$t/pol.digest" -i "$key" \
            -a 'fixedtpm|fixedparent|adminwithpolicy|noda' \
            -u "$out.pub.tmp" -r "$out.priv.tmp"
    } || rc=$?
    tpm_cleanup; rm -rf "$t"
    if [ $rc -ne 0 ]; then rm -f "$out.pub.tmp" "$out.priv.tmp"; return $rc; fi
    mv "$out.pub.tmp" "$out.pub"; mv "$out.priv.tmp" "$out.priv"
    printf '%s\n' "$sel" > "$out.sel"
}

# unseal_key <prefix>  -> klucz na stdout; blad gdy PCR nie spelniaja polityki
unseal_key() {
    local p=$1 t sel rc=0
    [ -f "$p.pub" ] && [ -f "$p.priv" ] && [ -f "$p.sel" ] || return 2
    sel=$(cat "$p.sel")
    t=$(mktemp -d "${TMPBASE}/luks-tpm.XXXXXX")
    {
        tpm2_createprimary -Q -C o -g sha256 -G ecc -c "$t/p.ctx" && tflush &&
        tpm2_load -Q -C "$t/p.ctx" -u "$p.pub" -r "$p.priv" -c "$t/s.ctx" && tflush &&
        tpm2_startauthsession -Q --policy-session -S "$t/sess.ctx" &&
        tpm2_policypcr -Q -S "$t/sess.ctx" -l "$sel" &&
        tpm2_unseal -Q -c "$t/s.ctx" -p "session:$t/sess.ctx"
    } || rc=$?
    tpm_cleanup; rm -rf "$t"
    return $rc
}

new_key_file() { # -> sciezka pliku z losowym kluczem (hex, bez newline)
    local f; f=$(mktemp "${TMPBASE}/luks-key.XXXXXX"); chmod 600 "$f"
    openssl rand -hex 32 | tr -d '\n' > "$f"; echo "$f"
}
wipe() { local f; for f in "$@"; do [ -f "$f" ] && { shred -u "$f" 2>/dev/null || rm -f "$f"; }; done; return 0; }
EOF

    w "$R/files/luks-tpm-provision.sh" <<'EOF'
#!/bin/bash
# Jednorazowa inicjalizacja: luksFormat + passphrase recovery + klucz TPM.
# OPERACJA DESTRUKCYJNA dla partycji danych.
set -euo pipefail
# shellcheck disable=SC1091
. "${LUKS_TPM_LIB:-/usr/lib/luks-tpm}/luks-tpm-lib.sh"
need_root
FORCE=0; [ "${1:-}" = "--force" ] && FORCE=1
[ -b "$LUKS_DATA_DEV" ] || [ -n "${LUKS_ALLOW_FILE:-}" ] || die "brak urzadzenia $LUKS_DATA_DEV (ustaw LUKS_DATA_DEV w /etc/luks-tpm.conf)"
[ -e "$MEASURE_DONE_FILE" ] || die "measured-boot nie zostal wykonany w tym boocie (brak $MEASURE_DONE_FILE)"
if $CRYPTSETUP isLuks "$LUKS_DATA_DEV" 2>/dev/null && [ "$FORCE" != 1 ]; then
    die "$LUKS_DATA_DEV to juz LUKS. Aby utworzyc od nowa (KASUJE DANE): $0 --force"
fi
cat <<MSG
################################################################
 UWAGA: za chwile ZNISZCZONA zostanie zawartosc: $LUKS_DATA_DEV
 Polityka PCR: ${PCR_BANK}:${SEAL_PCRS}  (stan BIEZACY zostanie uznany za zaufany!)
 Upewnij sie, ze system jest w stanie, ktory chcesz zapieczetowac.
################################################################
MSG
read -r -p "Wpisz dokladnie 'ERASE $LUKS_DATA_DEV' aby kontynuowac: " c
[ "$c" = "ERASE $LUKS_DATA_DEV" ] || die "anulowano"

key=$(new_key_file); trap 'wipe "$key"' EXIT
$CRYPTSETUP luksFormat --type luks2 --batch-mode --key-slot 0 --key-file "$key" "$LUKS_DATA_DEV"
echo ">> Ustaw haslo RECOVERY (slot 1) - jedyna droga odzyskania danych po zmianie lancucha bootu:"
$CRYPTSETUP luksAddKey --key-slot 1 --key-file "$key" "$LUKS_DATA_DEV"

rm -f "$STATE_DIR"/{current,next,prev}.{pub,priv,sel}
seal_key "$key" "$STATE_DIR/current" "${PCR_BANK}:${SEAL_PCRS}"
echo 0 > "$STATE_DIR/tpm.slot"

# test: odpieczetuj i otworz
unseal_key "$STATE_DIR/current" | $CRYPTSETUP open --key-file=- "$LUKS_DATA_DEV" "$LUKS_NAME"
$MKFS_EXT4 -q -L securedata "$DEVMAPPER/$LUKS_NAME"
mkdir -p "$LUKS_MOUNT"; $MOUNT_CMD "$DEVMAPPER/$LUKS_NAME" "$LUKS_MOUNT"
log "GOTOWE: slot 0 = klucz w TPM, slot 1 = passphrase recovery; zamontowano $LUKS_MOUNT"
EOF

    w "$R/files/luks-tpm-unlock.sh" <<'EOF'
#!/bin/bash
# Auto-odblokowanie przy starcie. Gdy polityka PCR niespelniona: ODMOWA
# (bez automatycznego fallbacku na haslo) -> recznie: luks-tpm-recover.
set -uo pipefail
# shellcheck disable=SC1091
. "${LUKS_TPM_LIB:-/usr/lib/luks-tpm}/luks-tpm-lib.sh"
need_root
STATUS="${TMPBASE}/luks-tpm.status"
[ -e "$DEVMAPPER/$LUKS_NAME" ] && { log "juz otwarte"; exit 0; }
[ -b "$LUKS_DATA_DEV" ] || [ -n "${LUKS_ALLOW_FILE:-}" ] || { echo "NO-DEVICE" > "$STATUS"; die "brak $LUKS_DATA_DEV"; }
if [ ! -e "$MEASURE_DONE_FILE" ]; then
    echo "LOCKED: brak pomiarow" > "$STATUS"; die "brak pomiarow boot (measured-boot) - odmowa"
fi

# Partycja jeszcze nie zainicjowana (swiezy obraz) - to NIE jest odmowa polityki i niczego nie ruszamy
if [ ! -f "$STATE_DIR/current.pub" ] && [ ! -f "$STATE_DIR/next.pub" ]; then
    echo "NOT-PROVISIONED: uruchom luks-tpm-provision (destrukcyjne dla $LUKS_DATA_DEV)" > "$STATUS"
    log "brak zapieczetowanego klucza - partycja nie zainicjowana, pomijam odblokowanie"
    exit 0
fi

opened=""
for gen in current next; do
    [ -f "$STATE_DIR/$gen.pub" ] || continue
    if key=$(unseal_key "$STATE_DIR/$gen" 2>/dev/null) && \
       printf '%s' "$key" | $CRYPTSETUP open --key-file=- "$LUKS_DATA_DEV" "$LUKS_NAME" 2>/dev/null; then
        opened=$gen; break
    fi
done
unset key

if [ -z "$opened" ]; then
    echo "LOCKED: polityka PCR niespelniona" > "$STATUS"
    cat >&2 <<MSG
luks-tpm: ODMOWA - lancuch bootowania inny niz zapieczetowany (zmiana kernela/konfiguracji?).
luks-tpm: Partycja pozostaje ZASZYFROWANA. Recovery: luks-tpm-recover (passphrase),
luks-tpm: po weryfikacji, ze zmiana jest zamierzona: luks-tpm-reseal --now
MSG
    exit 1
fi

if [ "$opened" = next ]; then
    # nowa polityka (z aktualizacji) zadzialala -> awansuj: next -> current
    for e in pub priv sel; do
        [ -f "$STATE_DIR/current.$e" ] && mv -f "$STATE_DIR/current.$e" "$STATE_DIR/prev.$e"
        mv -f "$STATE_DIR/next.$e" "$STATE_DIR/current.$e"
    done
    log "polityka po aktualizacji potwierdzona - awansowano next -> current (poprzednia: prev.*)"
fi
mkdir -p "$LUKS_MOUNT"
$MOUNT_CMD "$DEVMAPPER/$LUKS_NAME" "$LUKS_MOUNT" || die "montowanie nieudane"
echo "UNLOCKED($opened)" > "$STATUS"
log "odblokowano ($opened) i zamontowano $LUKS_MOUNT"
EOF

    w "$R/files/luks-tpm-recover.sh" <<'EOF'
#!/bin/bash
# Sciezka recovery: odblokowanie PASSPHRASE (slot 1), gdy TPM odmawia.
set -euo pipefail
# shellcheck disable=SC1091
. "${LUKS_TPM_LIB:-/usr/lib/luks-tpm}/luks-tpm-lib.sh"
need_root
[ -e "$DEVMAPPER/$LUKS_NAME" ] && die "juz otwarte"
$CRYPTSETUP open "$LUKS_DATA_DEV" "$LUKS_NAME"      # pyta o passphrase
mkdir -p "$LUKS_MOUNT"; $MOUNT_CMD "$DEVMAPPER/$LUKS_NAME" "$LUKS_MOUNT"
log "odblokowano passphrase; zamontowano $LUKS_MOUNT"
log "Jesli zmiana lancucha bootu jest ZAMIERZONA i zweryfikowana: luks-tpm-reseal --now"
EOF

    w "$R/files/luks-tpm-reseal.sh" <<'EOF'
#!/bin/bash
# Re-sealing "po fakcie": system wystartowal w NOWYM (zaufanym przez Ciebie)
# stanie, TPM odmowil, partycje otwarles passphrase. --now generuje NOWY klucz,
# dodaje go do LUKS (pyta o passphrase), pieczetuje pod BIEZACE PCR i usuwa stary slot TPM.
set -euo pipefail
# shellcheck disable=SC1091
. "${LUKS_TPM_LIB:-/usr/lib/luks-tpm}/luks-tpm-lib.sh"
need_root
[ "${1:-}" = "--now" ] || { echo "uzycie: $0 --now"; exit 1; }
[ -e "$MEASURE_DONE_FILE" ] || die "brak pomiarow boot"
cat <<MSG
UWAGA: to "bogoslawi" BIEZACY stan (PCR ${SEAL_PCRS}) jako zaufany.
Uruchom TYLKO jesli sam zmieniles kernel/config (lub zweryfikowales je z innego zrodla).
Jesli nie spodziewales sie zmiany - system moze byc zmanipulowany: NIE rob reseal.
MSG
read -r -p "Wpisz 'TAK' aby kontynuowac: " c; [ "$c" = "TAK" ] || die "anulowano"

old=$(cat "$STATE_DIR/tpm.slot" 2>/dev/null || echo 0)
if [ "$old" = 0 ]; then new=2; else new=0; fi
key=$(new_key_file); trap 'wipe "$key"' EXIT

# 1) dodaj nowy klucz (pyta o ISTNIEJACA passphrase), 2) zapieczetuj pod biezace PCR, 3) usun stary slot TPM
$CRYPTSETUP luksAddKey --key-slot "$new" "$LUKS_DATA_DEV" "$key"
seal_key "$key" "$STATE_DIR/current.new" "${PCR_BANK}:${SEAL_PCRS}"
for e in pub priv sel; do
    [ -f "$STATE_DIR/current.$e" ] && mv -f "$STATE_DIR/current.$e" "$STATE_DIR/prev.$e"
    mv -f "$STATE_DIR/current.new.$e" "$STATE_DIR/current.$e"
done
rm -f "$STATE_DIR"/next.{pub,priv,sel}
$CRYPTSETUP luksKillSlot --key-file "$key" "$LUKS_DATA_DEV" "$old" || log "OSTRZEZENIE: nie usunieto slotu $old"
echo "$new" > "$STATE_DIR/tpm.slot"
log "zapieczetowano pod biezace PCR; slot TPM: $old -> $new. Od nastepnego bootu auto-odblokowanie z nowym stanem."
EOF

    w "$R/files/luks-tpm-update.sh" <<'EOF'
#!/bin/bash
# Re-sealing PRZED rebootem (procedura update): przewiduje PCR dla nowych
# plikow bootu i pieczetuje TEN SAM klucz pod nowa polityke jako "next".
#   prepare [--boot-dir DIR]  - oblicz przewidywane PCR, zapieczetuj next.*
#   status                    - pokaz current/next/prev i porownaj z zywymi PCR
#   rollback                  - usun next.*
set -euo pipefail
# shellcheck disable=SC1091
. "${LUKS_TPM_LIB:-/usr/lib/luks-tpm}/luks-tpm-lib.sh"
need_root
cmd="${1:-status}"; shift || true
case "$cmd" in
prepare)
    bd="$BOOT_DIR"
    [ "${1:-}" = "--boot-dir" ] && bd="${2:?brak katalogu}"
    [ -f "$STATE_DIR/current.pub" ] || die "brak current.* (najpierw luks-tpm-provision)"
    [ -f "$STATE_DIR/pcr-baseline.txt" ] || die "brak pcr-baseline.txt (measured-boot nie dzialal)"
    key=$(unseal_key "$STATE_DIR/current") \
        || die "biezacy stan NIE spelnia polityki - nie aktualizuj; najpierw luks-tpm-recover + luks-tpm-reseal --now"
    predict_pcrs "$STATE_DIR/pcr-baseline.txt" "$bd" > "$STATE_DIR/predicted.txt"
    spec=""
    IFS=',' read -r -a arr <<< "$SEAL_PCRS"
    for p in "${arr[@]}"; do
        v=$(awk -v p="$p" '$1==p{print $2}' "$STATE_DIR/predicted.txt")
        spec+="${spec:+,}${p}=${v}"
    done
    tmpk=$(mktemp "${TMPBASE}/luks-key.XXXXXX"); chmod 600 "$tmpk"; trap 'wipe "$tmpk"' EXIT
    printf '%s' "$key" > "$tmpk"; unset key
    seal_key "$tmpk" "$STATE_DIR/next" "${PCR_BANK}:${SEAL_PCRS}" "${PCR_BANK}:${spec}"
    log "zapieczetowano next.* pod PRZEWIDYWANE PCR (z: $bd):"; sed 's/^/    PCR /' "$STATE_DIR/predicted.txt"
    log "stara polityka (current.*) nadal wazna - rollback kernela dziala bez zmian."
    ;;
status)
    for g in current next prev; do
        [ -f "$STATE_DIR/$g.pub" ] && echo "$g: jest (selekcja: $(cat "$STATE_DIR/$g.sel"))" || echo "$g: brak"
    done
    if [ -f "$STATE_DIR/predicted.txt" ]; then
        echo "--- przewidywane vs zywe PCR (PCR w polityce) ---"
        IFS=',' read -r -a arr <<< "$SEAL_PCRS"
        for p in "${arr[@]}"; do
            pv=$(awk -v p="$p" '$1==p{print $2}' "$STATE_DIR/predicted.txt"); lv=$(read_pcr "$p")
            [ "$pv" = "$lv" ] && s="ZGODNE" || s="rozne"
            echo "PCR $p: $s"
        done
    fi
    ;;
rollback) rm -f "$STATE_DIR"/next.{pub,priv,sel} "$STATE_DIR/predicted.txt"; log "usunieto next.*" ;;
*) echo "uzycie: $0 prepare [--boot-dir DIR] | status | rollback"; exit 1 ;;
esac
EOF

    w "$R/files/secure-update.sh" <<'EOF'
#!/bin/bash
# Procedura aktualizacji kernela/konfiguracji bootu Z re-sealingiem LUKS.
#   secure-update <katalog-z-nowymi-plikami-boot>
# 1) sprawdza stan zaufany  2) backup /boot  3) instaluje nowe pliki
# 4) przewiduje PCR + pieczetuje next.*  (przy bledzie: przywraca /boot)
# 5) po rebooocie luks-tpm-unlock sam awansuje next -> current.
set -euo pipefail
# shellcheck disable=SC1091
. "${LUKS_TPM_LIB:-/usr/lib/luks-tpm}/luks-tpm-lib.sh"
need_root
NEW="${1:?uzycie: secure-update <katalog-z-nowymi-plikami-boot>}"
[ -d "$NEW" ] || die "$NEW nie jest katalogiem"
[ -n "$(ls -A "$NEW")" ] || die "$NEW jest pusty"

echo "1/5 sprawdzam stan zaufany (odpieczetowanie klucza biezaca polityka)..."
unseal_key "$STATE_DIR/current" >/dev/null || die "stan niezaufany - najpierw recovery (luks-tpm-recover / luks-tpm-reseal --now)"

BK="$STATE_DIR/boot.backup.$(date +%Y%m%d-%H%M%S)"
echo "2/5 backup $BOOT_DIR -> $BK"
mkdir -p "$BK"; cp -a "$BOOT_DIR"/. "$BK"/

echo "3/5 instaluje nowe pliki do $BOOT_DIR"
REMOUNT=0
if mountpoint -q "$BOOT_DIR" 2>/dev/null; then mount -o remount,rw "$BOOT_DIR" && REMOUNT=1; fi
cp -a "$NEW"/. "$BOOT_DIR"/; sync

echo "4/5 przewiduje PCR i pieczetuje klucz pod nowa polityke (next)..."
if ! "${LUKS_TPM_UPDATE:-/usr/sbin/luks-tpm-update}" prepare; then
    echo "BLAD re-sealingu - przywracam $BOOT_DIR z backupu" >&2
    find "$BOOT_DIR" -mindepth 1 -delete; cp -a "$BK"/. "$BOOT_DIR"/; sync
    [ "$REMOUNT" = 1 ] && mount -o remount,ro "$BOOT_DIR"
    die "aktualizacja wycofana"
fi
[ "$REMOUNT" = 1 ] && mount -o remount,ro "$BOOT_DIR"
echo "5/5 GOTOWE. Zrob reboot. Po starcie: luks-tpm-update status ; pcr-map"
echo "    Rollback (stary kernel): przywroc $BK do $BOOT_DIR - polityka current.* nadal go akceptuje."
EOF
}

# ------------------------------------------------------------- PKCS#11 -----
gen_apps_pkcs11() {
    local R="$1/recipes-security/pkcs11-demos"
    w "$R/pkcs11-demos_1.0.bb" <<'EOF'
SUMMARY = "Skrypty demonstracyjne PKCS#11: TPM (tpm2-pkcs11) i TEE (libckteec)"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"
SRC_URI = "file://tpm-pkcs11-demo.sh file://optee-pkcs11-demo.sh file://pkcs11-env.sh"
S = "${WORKDIR}"

do_install() {
    install -d ${D}${sbindir} ${D}${sysconfdir}/profile.d
    install -m 0755 ${WORKDIR}/tpm-pkcs11-demo.sh ${D}${sbindir}/tpm-pkcs11-demo
    install -m 0755 ${WORKDIR}/optee-pkcs11-demo.sh ${D}${sbindir}/optee-pkcs11-demo
    install -m 0644 ${WORKDIR}/pkcs11-env.sh ${D}${sysconfdir}/profile.d/pkcs11-env.sh
}
RDEPENDS:${PN} = "bash opensc openssl tpm2-pkcs11 tpm2-pkcs11-tools python3-tpm2-pytss python3-asn1crypto python3-pyyaml python3-cryptography python3-pyasn1 python3-pyasn1-modules tpm2-tools"
EOF
    w "$R/files/pkcs11-env.sh" <<'EOF'
# shellcheck shell=sh
export TPM2TOOLS_TCTI="device:/dev/tpmrm0"
export TPM2_PKCS11_TCTI="device:/dev/tpmrm0"
export TPM2_PKCS11_STORE="/var/lib/tpm2_pkcs11"
EOF
    w "$R/files/tpm-pkcs11-demo.sh" <<'EOF'
#!/bin/bash
# PKCS#11 na TPM: klucz RSA generowany WEWNATRZ TPM (tpm2_ptool addkey),
# podpis przez interfejs PKCS#11 (pkcs11-tool), weryfikacja openssl.
set -euo pipefail
export TPM2TOOLS_TCTI="${TPM2TOOLS_TCTI:-device:/dev/tpmrm0}"
export TPM2_PKCS11_TCTI="${TPM2_PKCS11_TCTI:-$TPM2TOOLS_TCTI}"
export TPM2_PKCS11_STORE="${TPM2_PKCS11_STORE:-/var/lib/tpm2_pkcs11}"
mkdir -p "$TPM2_PKCS11_STORE"
: "${SOPIN:?Ustaw SOPIN w srodowisku przed uruchomieniem demo TPM}"
: "${USERPIN:?Ustaw USERPIN w srodowisku przed uruchomieniem demo TPM}"
TOKEN=tpmtoken; KEY=tpmkey
MOD=$(find /usr/lib -name 'libtpm2_pkcs11.so*' 2>/dev/null | sort | head -1)
[ -n "$MOD" ] || { echo "brak libtpm2_pkcs11.so (pakiet tpm2-pkcs11)"; exit 1; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT

echo "== TPM: losowosc i PCR (tpm2-tools) =="
tpm2_getrandom --hex 8; tpm2_pcrread sha256:0,1,4,5,7

echo "== inicjalizacja store, token, klucz w TPM =="
[ -e "$TPM2_PKCS11_STORE/tpm2_pkcs11.sqlite3" ] || tpm2_ptool init
tpm2_ptool addtoken --pid=1 --sopin="$SOPIN" --userpin="$USERPIN" --label="$TOKEN" 2>/dev/null || true
tpm2_ptool addkey --algorithm=rsa2048 --label="$TOKEN" --userpin="$USERPIN" --key-label="$KEY" 2>/dev/null || true

echo "== sloty / obiekty przez PKCS#11 =="
pkcs11-tool --module "$MOD" -L
pkcs11-tool --module "$MOD" --token-label "$TOKEN" --login --pin "$USERPIN" -O

echo "== podpis przez PKCS#11 + weryfikacja openssl =="
echo "dane testowe $(date)" > "$W/msg"
pkcs11-tool --module "$MOD" --token-label "$TOKEN" --login --pin "$USERPIN" \
    --sign --mechanism SHA256-RSA-PKCS --label "$KEY" -i "$W/msg" -o "$W/sig"
pkcs11-tool --module "$MOD" --token-label "$TOKEN" --read-object --type pubkey --label "$KEY" -o "$W/pub.der"
openssl rsa -pubin -inform DER -in "$W/pub.der" -out "$W/pub.pem" 2>/dev/null
openssl dgst -sha256 -verify "$W/pub.pem" -signature "$W/sig" "$W/msg"
echo "OK: podpis wykonany kluczem z TPM przez PKCS#11"
EOF
    w "$R/files/optee-pkcs11-demo.sh" <<'EOF'
#!/bin/bash
# PKCS#11 na TEE: TA PKCS#11 w OP-TEE <- libckteec <- pkcs11-tool (OpenSC) / libp11 (engine OpenSSL).
set -euo pipefail
MOD=$(ls /usr/lib/libckteec.so* 2>/dev/null | sort | head -1 || true)
[ -n "$MOD" ] || { echo "brak libckteec (pakiet optee-client) - to nie jest profil qemu-optee?"; exit 1; }
: "${SOPIN:?Ustaw SOPIN w srodowisku przed uruchomieniem demo OP-TEE}"
: "${USERPIN:?Ustaw USERPIN w srodowisku przed uruchomieniem demo OP-TEE}"
TOKEN=opteetoken; KEY=opteekey
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
echo "== OP-TEE w jadrze i TA =="; dmesg | grep -i optee || true; ls /lib/optee_armtz 2>/dev/null || true
pgrep tee-supplicant >/dev/null || { echo "tee-supplicant nie dziala (systemctl start tee-supplicant)"; }

pkcs11-tool --module "$MOD" --show-info
pkcs11-tool --module "$MOD" --init-token --label "$TOKEN" --so-pin "$SOPIN" || true
pkcs11-tool --module "$MOD" --init-pin --token-label "$TOKEN" --so-pin "$SOPIN" --pin "$USERPIN" || true
pkcs11-tool --module "$MOD" --token-label "$TOKEN" --login --pin "$USERPIN" \
    --keypairgen --key-type rsa:2048 --label "$KEY" || true
pkcs11-tool --module "$MOD" -L

echo "dane testowe $(date)" > "$W/msg"
pkcs11-tool --module "$MOD" --token-label "$TOKEN" --login --pin "$USERPIN" \
    --sign --mechanism SHA256-RSA-PKCS --label "$KEY" -i "$W/msg" -o "$W/sig"
pkcs11-tool --module "$MOD" --token-label "$TOKEN" --read-object --type pubkey --label "$KEY" -o "$W/pub.der"
openssl rsa -pubin -inform DER -in "$W/pub.der" -out "$W/pub.pem" 2>/dev/null
openssl dgst -sha256 -verify "$W/pub.pem" -signature "$W/sig" "$W/msg"
echo "OK: podpis wykonany kluczem z TEE przez PKCS#11 (libckteec + OpenSC)"

echo "== libp11 (engine OpenSSL) - best effort =="
ENG=$(find /usr/lib -name 'libpkcs11.so*' -o -name 'pkcs11.so' 2>/dev/null | head -1 || true)
if [ -n "$ENG" ]; then
    cat > "$W/ossl.cnf" <<CNF
openssl_conf = openssl_def
[openssl_def]
engines = engine_section
[engine_section]
pkcs11 = pkcs11_section
[pkcs11_section]
engine_id = pkcs11
dynamic_path = $ENG
MODULE_PATH = $MOD
init = 0
CNF
    OPENSSL_CONF="$W/ossl.cnf" openssl dgst -sha256 -engine pkcs11 -keyform engine \
        -sign "pkcs11:token=$TOKEN;object=$KEY;type=private;pin-value=$USERPIN" \
        -out "$W/sig2" "$W/msg" && openssl dgst -sha256 -verify "$W/pub.pem" -signature "$W/sig2" "$W/msg" \
        || echo "(engine libp11: krok nieudany - sprawdz wersje OpenSSL 3 / pkcs11-provider)"
else
    echo "(brak engine libp11 w obrazie)"
fi
EOF
}

###############################################################################
# 4. DOKUMENTACJA: NOTATKA.md + MANUAL-IRREVERSIBLE.md
###############################################################################
# ---------------------------------------------------- WERYFIKACJA W OBRAZIE -----
# Instaluje github-pages/verification/ i zadanie-NN/weryfikacja/ z repo na urzadzeniu: `lab-verify <etap> [host|vm|rpi5]`.
gen_apps_verification() {
    local R="$1/recipes-support/lab-verification" ROOT f n
    # Yocto.sh lezy w zadanie-NN/artefakty/, wiec katalog glowny repo jest dwa poziomy wyzej
    ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    [ -d "$ROOT/github-pages/verification" ] \
        || { err "Brak katalogu github-pages/verification/ w repo ($ROOT) - obraz nie dostanie skryptow weryfikacyjnych"; return 1; }
    mkdir -p "$R/files"
    # na urzadzeniu uklad bez zmian: /usr/share/embedded-lab/verification/{lib.sh,stage-NN/}
    for f in "$ROOT"/github-pages/verification/*.sh; do cp "$f" "$R/files/verification__$(basename "$f")"; done
    for f in "$ROOT"/zadanie-0[1-7]/weryfikacja/*.sh; do
        n="$(basename "$(dirname "$(dirname "$f")")")"
        cp "$f" "$R/files/stage-${n#zadanie-}__$(basename "$f")"
    done
    # etapy jeszcze nieprzeniesione do zadanie-NN/ (06, 07)
    for f in "$ROOT"/github-pages/verification/stage-0[1-7]/*.sh; do
        n="$(basename "$(dirname "$f")")"
        cp "$f" "$R/files/${n}__$(basename "$f")"
    done
    w "$R/lab-verification_1.0.bb" <<'EOF'
SUMMARY = "Skrypty weryfikacyjne etapow 01-07 (lab-verify) uruchamiane na urzadzeniu"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"
SRC_URI = "file://lab-verify.sh file://verification__lib.sh file://verification__lib-tpm.sh file://verification__status.sh file://verification__run-all.sh \
    file://stage-01__verify.sh file://stage-02__verify.sh file://stage-03__verify.sh file://stage-03__toggle-test.sh \
    file://stage-04__verify.sh file://stage-04__pcr-snapshot.sh file://stage-05__verify.sh file://stage-05__host-swtpm-test.sh \
    file://stage-06__verify.sh file://stage-06__ota-scenarios.sh file://stage-07__verify.sh"
S = "${WORKDIR}"
V = "${datadir}/embedded-lab/verification"

do_install() {
    install -d ${D}${sbindir} ${D}${V}
    install -m 0755 ${WORKDIR}/lab-verify.sh ${D}${sbindir}/lab-verify
    install -m 0644 ${WORKDIR}/verification__lib.sh ${D}${V}/lib.sh
    install -m 0644 ${WORKDIR}/verification__lib-tpm.sh ${D}${V}/lib-tpm.sh
    install -m 0755 ${WORKDIR}/verification__status.sh ${D}${V}/status.sh
    install -m 0755 ${WORKDIR}/verification__run-all.sh ${D}${V}/run-all.sh
    for f in ${WORKDIR}/stage-*__*.sh; do
        b=$(basename $f); d=${b%%__*}; n=${b#*__}
        install -d ${D}${V}/$d
        install -m 0755 $f ${D}${V}/$d/$n
    done
}
FILES:${PN} = "${sbindir} ${datadir}/embedded-lab"
RDEPENDS:${PN} = "bash coreutils grep gawk util-linux openssl tpm2-tools"
EOF
    w "$R/files/lab-verify.sh" <<'EOF'
#!/bin/bash
# lab-verify <etap 1-7> [host|vm|rpi5] [--guided] [--no-export] [--no-log]
# lab-verify status          stan kryteriow ze wszystkich przebiegow + co dalej
# lab-verify all [--guided]  kolejne etapy jednym poleceniem, na koncu jedno zgranie dowodow
# lab-verify --export        (Dla Developerow) zgrywa wszystkie dowody na PC przez scp
#   --guided   tryb prowadzony: kroki reczne wykonuje skrypt, pytajac o decyzje (t/N) i dane
#   --export   tylko zgranie /data/evidence na PC (adres PC podajesz interaktywnie)
# Logi (dowody): /data/evidence/stage-NN/
V=/usr/share/embedded-lab/verification
if [ -d /data ] && [ -w /data ]; then export VF_EVIDENCE_DIR=/data/evidence; else export VF_EVIDENCE_DIR=/var/tmp/evidence; fi
if [ "${1:-}" = "--export" ]; then
    # shellcheck disable=SC1091
    . "$V/lib.sh"; vf_export ""; exit 0
fi
case "${1:-}" in
    status) exec bash "$V/status.sh" ;;
    all) shift; exec bash "$V/run-all.sh" "$@" ;;
esac
[ $# -ge 1 ] || { sed -n '2,8p' "$0"; echo; ls "$V" | grep '^stage-'; exit 2; }
n=$(printf '%02d' "$((10#$1))"); shift
[ -x "$V/stage-$n/verify.sh" ] || { echo "brak etapu $n w obrazie"; exit 2; }
exec bash "$V/stage-$n/verify.sh" "$@"
EOF
}

gen_docs() {
    step "Generuje NOTATKA.md i MANUAL-IRREVERSIBLE.md"
    w "${WORKDIR}/NOTATKA.md" <<'EOF'
# Notatka: Yocto + measured boot (TPM) + OP-TEE + PKCS#11 + LUKS/TPM

## 1. Architektura i warstwy
| Warstwa | Zawartosc |
|---|---|
| `meta-rpi5-bsp` | config.txt/overlaye TPM, fragment kernela (TPM, dm-crypt), WKS (boot/root/cryptdata), konfiguracja optee-os (PKCS11 TA) |
| `meta-rpi5-distro` | `DISTRO=secure-rpi5`: systemd, `tpm2`, usrmerge |
| `meta-rpi5-apps` | obraz `secure-image`, measured-boot, luks-tpm, pkcs11-demos, siec |

Powtarzalnosc: `layers.lock` przypina rewizje warstw upstream; `DL_DIR`/`SSTATE_DIR` wspolne.
Profile: `rpi5` (sprzet), `qemu-tpm` (swtpm), `qemu-optee` (TF-A + OP-TEE).

## 2. Measured boot i mapa PCR 0-7
**Uczciwie:** RPi5 nie ma firmware mierzacego do zewnetrznego TPM na SPI. Etapy sprzed
jadra (ROM, EEPROM) nie rozszerzaja PCR. Tu pomiary robi `measured-boot.service`
(userspace) z plikow partycji `/boot`; ta sama funkcja (`measure_events`) sluzy do
predykcji PCR przy aktualizacji.

| PCR | Rola wg TCG | Co wchodzi w ten obraz | W polityce LUKS |
|---|---|---|---|
| 0 | kod firmware / platforma | model platformy z DT | tak |
| 1 | konfiguracja firmware | config.txt, *.dtb, dtoverlay=*.dtbo | tak |
| 2 | kod option ROM | nieuzywany (0) | nie |
| 3 | konfiguracja option ROM | nieuzywany (0) | nie |
| 4 | kod bootloadera | obraz jadra (+ initramfs) | tak |
| 5 | konfiguracja bootloadera | cmdline.txt | tak |
| 6 | producent / resume | nieuzywany (0) | nie |
| 7 | polityka secure boot | `/etc/secureboot-state` (deklaratywnie) | tak |

Pokaz: `pcr-map` (wartosci, zdarzenia, rola kazdego PCR). Dziennik: `/var/lib/luks-tpm/events.log`.

### Ograniczenie, ktore trzeba rozumiec
Pomiar z userspace chroni przed **offline'ow a manipulacja** (zmieniony kernel/config na karcie
=> inne PCR => odmowa). Nie chroni przed atakujacym, ktory podmieni WLASNY kernel
odtwarzajacy pomiary oryginalnych plikow. Domkniecie lancucha:
1. **Secure boot RPi5** (podpisany `boot.img`, hash klucza w OTP) - ROM weryfikuje
   firmware/kernel/config zanim cokolwiek ruszy; wtedy pomiary w userspace sa wiarygodne.
   Operacja NIEODWRACALNA - patrz `MANUAL-IRREVERSIBLE.md`.
2. Alternatywnie U-Boot z `CONFIG_MEASURED_BOOT` + sterownik TPM SPI (mierzy kernel/DTB/cmdline
   przed startem jadra).
Po wlaczeniu secure boot ustaw `/etc/secureboot-state` na np. `enabled-otp` i zrob re-seal
(zmienia PCR 7).

## 3. TPM2 + PKCS#11
- `tpm2-tools`: `tpm2_getrandom`, `tpm2_pcrread`, ... (TCTI `device:/dev/tpmrm0`).
- `tpm-pkcs11-demo`: `tpm2_ptool addkey` generuje klucz RSA w TPM; podpis przez
  `pkcs11-tool --module libtpm2_pkcs11.so`; weryfikacja openssl.
  (Skladnia `tpm2_ptool` - sprawdz `tpm2_ptool addkey --help` w wersji z obrazu.)

## 4. OP-TEE i PKCS#11 na TEE
- Dojrzaly port OP-TEE dla RPi5 w Yocto **nie istnieje** (stad profil QEMU ARMv8 zgodnie z kryteriami).
- `qemu-optee`: `MACHINE=qemuarm64-secureboot` (meta-arm: TF-A + OP-TEE), obraz zawiera
  `optee-client`, `optee-test`, `optee-os-ta`; `optee-os` zbudowany z `CFG_PKCS11_TA=y`.
- Uruchomienie: `./run-qemu-optee.sh`, w gosciu: `xtest` (pelny przebieg to kilka-kilkanascie minut),
  potem `optee-pkcs11-demo` (TA PKCS#11 <- `libckteec` <- `pkcs11-tool`/libp11).
- Jesli `xtest` zglasza brak TA: sprawdz `ls /lib/optee_armtz` i pakiet `optee-os-ta`.

## 5. TPM vs TEE - co chroni przed czym
| | TPM 2.0 (SLB9670, SPI) | TEE (OP-TEE, TrustZone) |
|---|---|---|
| Czym jest | osobny uklad z wlasna pamiecia i RNG | tryb CPU (secure world) na tym samym SoC |
| Chroni przed | kradzieza/klonowaniem klucza (nie da sie go wyciagnac z chipa), offline'ow a manipulacja bootu (PCR), podmiana dysku | skompromitowanym Linuksem (normal world): klucze i logika w secure world, izolacja TA |
| Slabosci | szyna SPI da sie podsluchac (bez szyfrowania sesji), wolny, male zasoby; nie wykonuje Twojego kodu | ten sam krzem/pamiec (ataki fizyczne na DRAM, side-channel, bledy w TEE); sekrety w secure storage zalezne od HUK/ochrony platformy |
| Silny w | attestation, sealing do stanu bootu, pewne przechowywanie kluczy | wykonywanie wlasnej logiki (TA), szybka krypto, rozbudowane API (PKCS#11, DRM) |
| Kiedy wybrac | stan platformy ma decydowac o dostepie do sekretu (LUKS), attestation, tani sprzetowy RoT | trzeba chronic logike/klucze przed zhakowanym OS, wiele operacji/sek, wlasne TA |
Najlepiej razem: TPM wiaze sekret z lancuchem bootu, TEE obsluguje klucze aplikacyjne.

## 6. LUKS + sealing w TPM
Uklad: slot 0 = klucz losowy zapieczetowany w TPM (polityka `PCR sha256:0,1,4,5,7`),
slot 1 = **passphrase recovery**. Klucz nigdy nie lezy na dysku; blob (`current.pub/priv`) jest
bezuzyteczny poza tym TPM i stanem PCR.

Pierwsze uruchomienie (reczne, destrukcyjne dla partycji danych): `luks-tpm-provision`.

Normalny boot: `measured-boot.service` -> `luks-tpm-unlock.service`:
odpieczetowanie (`tpm2_policypcr` + `tpm2_unseal`) -> `cryptsetup open` -> mount `/data`.

Po manipulacji (inny kernel/config/cmdline): PCR sie roznia -> TPM odmawia ->
unit konczy sie bledem, `/data` zostaje zaszyfrowane, status w `/run/luks-tpm.status`.
**Recovery:** `luks-tpm-recover` (passphrase). Gdy zmiana jest zamierzona:
`luks-tpm-reseal --now` (nowy klucz -> nowy slot, pieczec pod biezace PCR, stary slot usuniety).
**Nigdy** nie rob reseal, jesli nie spodziewales sie zmiany.

Uwaga - dictionary-attack lockout (DA): blob jest tworzony z atrybutem `noda`, wiec nieudane
odpieczetowania (PCR sie roznia) NIE zwiekszaja licznika DA (sprawdzone na swtpm). Licznik rosnie
jednak po NIECZYSTYM wylaczeniu TPM (nagle odciecie zasilania bez TPM2_Shutdown). Po kilku takich
zdarzeniach TPM wchodzi w lockout i `tpm2_load` pod primary przestaje dzialac do czasu
`tpm2_dictionarylockout --clear-lockout` (wymaga lockout auth) lub uplywu czasu odzyskiwania.
Dane nadal odzyskasz passphrase (slot 1).

## 7. Aktualizacja = nowe PCR = re-sealing (w procedurze update)
`secure-update <katalog-z-nowym-boot>`:
1. sprawdza stan zaufany (odpieczetowanie biezaca polityka),
2. backup `/boot`, instalacja nowych plikow,
3. `luks-tpm-update prepare`: **oblicza przewidywane PCR** (baseline + symulacja extend po nowych
   plikach) i pieczetuje ten sam klucz pod nowa polityke (**forward sealing**, `tpm2_policypcr -l sha256:0=<hex>,...`) jako `next.*`,
   (przy bledzie przywraca `/boot`),
4. reboot: `luks-tpm-unlock` probuje `current`, potem `next`; gdy `next` dziala -> awans
   `next -> current` (`current -> prev`).
Rollback jest bezpieczny: stary kernel nadal spelnia `current`; po awansie stary stan = `prev`/backup.
Nie mierzone: rootfs i moduly jadra (rozwaz dm-verity jako rozszerzenie).

## 8. Kryteria -> jak pokazac
| Kryterium | Komenda |
|---|---|
| Wlasna warstwa, powtarzalny build, QEMU | `layers.lock`, `./run-qemu-tpm.sh` |
| Mapa PCR 0-7 | `pcr-map` |
| tpm2-tools + PKCS#11 na TPM | `tpm-pkcs11-demo` |
| OP-TEE, xtest, PKCS#11 TA | `./run-qemu-optee.sh` -> `xtest`, `optee-pkcs11-demo` |
| LUKS auto-open | `luks-tpm-provision`, reboot, `mount | grep /data` |
| Odmowa po manipulacji | zmien `/boot/cmdline.txt`, reboot -> `cat /run/luks-tpm.status` = LOCKED |
| Recovery | `luks-tpm-recover`, `luks-tpm-reseal --now` |
| Update + re-seal | `secure-update <dir>`, reboot, `luks-tpm-update status` |
EOF

    w "${WORKDIR}/MANUAL-IRREVERSIBLE.md" <<'EOF'
# OPERACJE NIEODWRACALNE / RYZYKOWNE - TYLKO RECZNIE
Skrypt ich NIE wykonuje. Przeczytaj aktualna dokumentacje Raspberry Pi przed krokiem.
Zrodla: raspberrypi.com/documentation/security (Security architecture, Secure Boot Provisioner),
repo `raspberrypi/usbboot` (katalog `secure-boot-recovery5`), repo `rpi-eeprom`.

## 1. Secure boot RPi5 - wypalenie skrotu klucza w OTP  (NIEODWRACALNE)
- Hash klucza publicznego trafia do pamieci OTP - nie da sie go cofnac ani zmienic.
  Zgubienie klucza prywatnego = brak mozliwosci aktualizacji bootloadera/odzyskania urzadzenia.
- Blad = trwale "zacegielkowane" urzadzenie. MA SENS tylko na egzemplarzu, ktory mozesz poswiecic.
- Warunki wstepne: dzialajacy obraz bez secure boot, zapasowe RPi, klucz RSA-2048 w bezpiecznym miejscu,
  wylacz inne urzadzenia USB w trakcie provisioningu.
- Sciezki: (a) oficjalny `rpi-sb-provisioner` (zalecany; Pi 5 jako klient przez RPIBOOT),
  (b) reczny `secure-boot-recovery5` z usbboot. Opcje "Lock JTAG" i "EEPROM write protection"
  sa tez nieodwracalne - nie wlaczaj bez pewnosci.
- Po wlaczeniu: ustaw `/etc/secureboot-state` (np. `enabled-otp`), zrob reboot i `luks-tpm-reseal --now`.

## 2. Zapis obrazu na dysk/karte  (kasuje caly nosnik)
Skrypt pyta o urzadzenie na starcie (np. /dev/sdb), odmawia dyskow systemowych hosta i wymaga
ponownego wpisania sciezki. Sprawdz `lsblk` PRZED potwierdzeniem.

## 3. LUKS  (kasuje dane)
- `luks-tpm-provision` (luksFormat) niszczy partycje danych; `--force` na istniejacym LUKS = utrata danych.
- Usuniecie slotu passphrase (`cryptsetup luksKillSlot ... 1`) lub `luksErase` = brak recovery. Nie rob.
- Bez passphrase i przy zmianie PCR dane sa NIEODZYSKIWALNE - zapisz passphrase offline.

## 4. TPM
- `tpm2_clear` / zmiana hierarchii: niszczy klucze i bloby sealingu (odzysk tylko passphrase).
- Nie ustawiaj authValue na owner/lockout bez zapisania; zbyt wiele bledow = tryb lockout TPM.
- Jesli TPM przestanie odpowiadac (np. tpm_tis_spi -110, brak /dev/tpm*): najpierw sprawdz okablowanie
  i sam modul (wczesniej przyczyna byl uszkodzony modul), potem pelne odciecie zasilania 10-15 s
  (zwykly reboot nie resetuje 3.3V na GPIO).
EOF
    ok "Wygenerowano NOTATKA.md i MANUAL-IRREVERSIBLE.md w $WORKDIR"
}

create_local_layers() {
    step "Generuje warstwy: meta-rpi5-bsp / meta-rpi5-distro / meta-rpi5-apps"
    gen_bsp_layer
    gen_distro_layer
    gen_apps_layer
    gen_docs
}

###############################################################################
# 5. KONFIGURACJA BUILDA
###############################################################################
setup_build() {
    step "Inicjalizuje katalog budowania ($PROFILE)"
    cd "$WORKDIR"
    set +u; # shellcheck disable=SC1091
    source poky/oe-init-build-env "$BUILD_DIR" >/dev/null; set -u

    cat > "$BUILD_DIR/conf/bblayers.conf" <<EOF
POKY_BBLAYERS_CONF_VERSION = "2"
BBPATH = "\${TOPDIR}"
BBFILES ?= ""

BBLAYERS ?= " \\
  ${WORKDIR}/poky/meta \\
  ${WORKDIR}/poky/meta-poky \\
  ${WORKDIR}/poky/meta-yocto-bsp \\
  ${WORKDIR}/meta-openembedded/meta-oe \\
  ${WORKDIR}/meta-openembedded/meta-python \\
  ${WORKDIR}/meta-openembedded/meta-networking \\
  ${WORKDIR}/meta-openembedded/meta-filesystems \\
  ${WORKDIR}/meta-raspberrypi \\
  ${WORKDIR}/meta-arm/meta-arm \\
  ${WORKDIR}/meta-arm/meta-arm-toolchain \\
  ${WORKDIR}/meta-security \\
  ${WORKDIR}/meta-security/meta-tpm \\
  ${WORKDIR}/meta-rpi5-bsp \\
  ${WORKDIR}/meta-rpi5-distro \\
  ${WORKDIR}/meta-rpi5-apps \\
  "
EOF

    local marker="setup-yocto-secure.sh"
    if [ -f "$BUILD_DIR/conf/local.conf" ] && grep -q "# >>> $marker BEGIN" "$BUILD_DIR/conf/local.conf"; then
        sed -i "/# >>> $marker BEGIN/,/# <<< $marker END/d" "$BUILD_DIR/conf/local.conf"
    fi
    {
        echo
        echo "# >>> $marker BEGIN"
        echo "MACHINE = \"${MACHINE}\""
        echo "DISTRO = \"secure-rpi5\""
        echo "DL_DIR = \"${WORKDIR}/downloads\""
        echo "SSTATE_DIR = \"${WORKDIR}/sstate-cache\""
        echo "LUKS_DATA_DEV = \"${LUKS_DATA_DEV}\""
        echo 'BB_NUMBER_THREADS ?= "${@oe.utils.cpu_count()}"'
        echo 'PARALLEL_MAKE ?= "-j ${@oe.utils.cpu_count()}"'
        if [ "$DEV_LOGIN" = "1" ]; then
            echo '# root bez hasla - TYLKO dev (BitBake nie dopuszcza komentarza na koncu linii z przypisaniem)'
            echo 'EXTRA_IMAGE_FEATURES:append = " debug-tweaks"'
        fi
        if [ "$PROFILE" = "rpi5" ]; then
            echo 'IMAGE_FSTYPES:append = " wic"'
            echo 'RPI_KERNEL_DEVICETREE_OVERLAYS += " overlays/bcm2712d0.dtbo"'
            echo "RPI_KERNEL_DEVICETREE_OVERLAYS += \" overlays/${TPM_OVERLAY}.dtbo\""
        fi
        echo "# <<< $marker END"
    } >> "$BUILD_DIR/conf/local.conf"
    ok "bblayers.conf / local.conf gotowe w $BUILD_DIR"
}

in_build_env() { cd "$WORKDIR"; set +u; # shellcheck disable=SC1091
    source poky/oe-init-build-env "$BUILD_DIR" >/dev/null; set -u; }

verify_recipes() {
    step "Sprawdzam, czy kluczowe recepty istnieja w warstwach (bitbake-layers)"
    in_build_env
    local vlog="$LOG_DIR/verify-${PROFILE}.log"
    # 1) czy bitbake-layers w ogole dziala? (blad tutaj != brak recept)
    if ! bitbake-layers show-layers >"$vlog" 2>&1; then
        err "bitbake-layers NIE URUCHOMIL sie - to nie znaczy, ze brakuje recept. Blad (pelny log: $vlog):"
        tail -25 "$vlog"
        warn "Typowe przyczyny: AppArmor blokuje user namespaces (zob. check), brak locale en_US.UTF-8,"
        warn "niezgodnosc warstw (LAYERDEPENDS/LAYERSERIES_COMPAT), literowka w bblayers.conf."
        return 1
    fi
    ok "bitbake-layers dziala; warstwy:"; sed -n '1,40p' "$vlog"
    # 2) recepty
    local r miss=0 out
    for r in tpm2-tools tpm2-pkcs11 python3-tpm2-pytss libp11 opensc cryptsetup optee-os optee-client optee-test; do
        out=$(bitbake-layers show-recipes "$r" 2>>"$vlog" || true)
        if grep -qE "^${r}:" <<<"$out"; then ok "recepta: $r"
        else warn "BRAK recepty: $r - popraw IMAGE_INSTALL w meta-rpi5-apps/recipes-core/images/${IMAGE_NAME}.bb"; miss=1; fi
    done
    local pk; pk=$(bitbake -e tpm2-pkcs11 2>>"$vlog" | grep '^PACKAGES=' || true)
    info "tpm2-pkcs11 ${pk:-(brak danych - zob. $vlog)}"
    grep -q 'tpm2-pkcs11-tools' <<<"$pk" || warn "recepta tpm2-pkcs11 nie wystawia pakietu tpm2-pkcs11-tools (tpm2_ptool) - sprawdz wersje meta-security/meta-tpm"
    [ "$miss" = 0 ] || warn "Czesc recept nie znaleziona - build moze sie wywalic."
}

###############################################################################
# 6. BUILD + RUNNERY QEMU
###############################################################################
build_image() {
    step "bitbake ${IMAGE_NAME} (MACHINE=${MACHINE})"
    warn "To trwa od kilkudziesieciu minut do kilku godzin."
    in_build_env
    bitbake -c clean "$IMAGE_NAME" >>"$LOG_DIR/clean.log" 2>&1 || true
    local deploy="${BUILD_DIR}/tmp/deploy/images/${MACHINE}"
    if [ -d "$deploy" ]; then
        find "$deploy" -maxdepth 1 -type f -name "${IMAGE_NAME}-${MACHINE}*" -delete
    fi
    bitbake "$IMAGE_NAME" 2>&1 | tee "$LOG_DIR/bitbake-${PROFILE}.log"
    ok "Build zakonczony. Log: $LOG_DIR/bitbake-${PROFILE}.log"
    gen_qemu_runners
}

gen_qemu_runners() {
    w "${WORKDIR}/run-qemu-tpm.sh" <<EOF
#!/usr/bin/env bash
# QEMU ARM64 + programowy TPM (swtpm). Wymaga: build profilu qemu-tpm, swtpm na hoscie.
set -euo pipefail
WORKDIR="${WORKDIR}"; BUILD="${WORKDIR}/build-qemu-tpm"
TPMDIR="\$WORKDIR/swtpm-state"; DATA="\$WORKDIR/qemu-data.img"
mkdir -p "\$TPMDIR"
[ -f "\$TPMDIR/tpm2-00.permall" ] || swtpm_setup --tpm2 --tpmstate "\$TPMDIR" --createek --decryption --pcr-banks sha256 --overwrite
[ -f "\$DATA" ] || truncate -s 1G "\$DATA"        # surowy dysk pod LUKS (/dev/disk/by-id/virtio-LUKSDATA)
swtpm socket --tpm2 --tpmstate dir="\$TPMDIR" --ctrl type=unixio,path="\$TPMDIR/swtpm-sock" \\
    --log file="\$TPMDIR/swtpm.log" --daemon --pid file="\$TPMDIR/swtpm.pid"
trap 'kill "\$(cat "\$TPMDIR/swtpm.pid")" 2>/dev/null || true' EXIT
cd "\$WORKDIR"; set +u; source poky/oe-init-build-env "\$BUILD" >/dev/null; set -u
runqemu qemuarm64 ${IMAGE_NAME} nographic slirp qemuparams="-chardev socket,id=chrtpm,path=\$TPMDIR/swtpm-sock -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis-device,tpmdev=tpm0 -drive file=\$DATA,if=none,format=raw,id=luksdata -device virtio-blk-device,drive=luksdata,serial=LUKSDATA"
EOF
    w "${WORKDIR}/run-qemu-optee.sh" <<EOF
#!/usr/bin/env bash
# QEMU ARMv8 z TF-A + OP-TEE. W gosciu: xtest ; optee-pkcs11-demo
set -euo pipefail
cd "${WORKDIR}"; set +u; source poky/oe-init-build-env "${WORKDIR}/build-qemu-optee" >/dev/null; set -u
CONF=\$(ls -t "${WORKDIR}"/build-qemu-optee/tmp*/deploy/images/qemuarm64-secureboot/${IMAGE_NAME}-qemuarm64-secureboot.rootfs.qemuboot.conf 2>/dev/null | head -1)
[ -n "\$CONF" ] || { echo "brak .qemuboot.conf - zbuduj obraz: ./Yocto.sh build --profile qemu-optee" >&2; exit 1; }
runqemu "\$CONF" nographic slirp
EOF
    chmod +x "${WORKDIR}/run-qemu-tpm.sh" "${WORKDIR}/run-qemu-optee.sh"
}

run_qemu() {
    case "$PROFILE" in
        qemu-tpm)   [ -x "${WORKDIR}/run-qemu-tpm.sh" ]   || gen_qemu_runners; exec "${WORKDIR}/run-qemu-tpm.sh" ;;
        qemu-optee) [ -x "${WORKDIR}/run-qemu-optee.sh" ] || gen_qemu_runners; exec "${WORKDIR}/run-qemu-optee.sh" ;;
        *) die "Profil $PROFILE nie uruchamia sie w QEMU (uzyj qemu-tpm lub qemu-optee)" ;;
    esac
}

###############################################################################
# 7. ZAPIS NA DYSK (rpi5)
###############################################################################
flash_image() {
    [ "$PROFILE" = "rpi5" ] || { info "Profil $PROFILE - brak zapisu na dysk (uzyj etapu run)."; return 0; }
    step "Zapis obrazu na dysk"
    if [ -z "$TARGET_DISK" ]; then
        ask_target_disk
        [ -n "$TARGET_DISK" ] || { info "Nie podano dysku - pomijam zapis."; return 0; }
    fi
    validate_disk "$TARGET_DISK" || die "Dysk odrzucony: $TARGET_DISK"

    local deploy="${BUILD_DIR}/tmp/deploy/images/${MACHINE}" wic
    wic=$(find "$deploy" -maxdepth 1 -name "${IMAGE_NAME}-${MACHINE}*.wic" -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-)
    [ -n "$wic" ] && [ -f "$wic" ] || die "Brak .wic w $deploy - najpierw build."
    case "$wic" in *.bz2|*.gz|*.xz|*.zst) die "Odmowa zapisu skompresowanego pliku: $wic" ;; esac
    wic=$(readlink -f "$wic")
    local size dsize; size=$(stat -c%s "$wic"); dsize=$(sudo blockdev --getsize64 "$TARGET_DISK")
    [ "$size" -le "$dsize" ] || die "Obraz ($size B) wiekszy niz dysk ($dsize B)."
    info "Obraz: $wic ($(du -h "$wic" | cut -f1))"

    echo; lsblk -o NAME,SIZE,TYPE,MODEL,TRAN,RM,MOUNTPOINT "$TARGET_DISK"; echo
    warn "ZA CHWILE NADPISZESZ CALA ZAWARTOSC $TARGET_DISK."
    local c; ask "Aby potwierdzic wpisz dokladnie sciezke urzadzenia (${TARGET_DISK}): " c || c=""
    [ "$c" = "$TARGET_DISK" ] || { warn "Anulowano zapis."; return 0; }

    local part
    for part in $(lsblk -nrpo NAME "$TARGET_DISK" | tail -n +2); do
        grep -q "^$part " /proc/mounts && { info "Odmontowuje $part"; sudo umount "$part" || true; }
    done
    sudo wipefs -a "$TARGET_DISK" >/dev/null 2>&1 || true
    sudo dd if="$wic" of="$TARGET_DISK" bs=4M status=progress conv=fsync oflag=direct
    sync; sudo blockdev --rereadpt "$TARGET_DISK" 2>/dev/null || sudo partprobe "$TARGET_DISK" || true
    sleep 2; udevadm settle 2>/dev/null || true

    step "Weryfikacja zapisu (porownanie calego obrazu)"
    sudo fdisk -l "$TARGET_DISK" || true
    if sudo cmp -n "$size" "$wic" "$TARGET_DISK"; then ok "Zapis zweryfikowany bajt w bajt."
    else err "Zawartosc karty ROZNI SIE od obrazu - nie uzywaj; sprobuj ponownie (inny czytnik/port)."; return 1; fi
    cat <<MSG

Po wlozeniu karty do RPi5:
  1) ssh root@${STATIC_IP%/*}        2) pcr-map         3) tpm-pkcs11-demo
  4) luks-tpm-provision (partycja ${LUKS_DATA_DEV})  5) reboot -> auto-odblokowanie
MSG
}

###############################################################################
# 8. KROKI RECZNE
###############################################################################
print_manual_steps() {
    step "Kroki, ktorych skrypt CELOWO nie robi (szczegoly: $WORKDIR/MANUAL-IRREVERSIBLE.md)"
    cat <<'EOF'

[NIEODWRACALNE] Secure boot RPi5 (OTP) - tylko recznie, wg oficjalnej dokumentacji
    (rpi-sb-provisioner / usbboot secure-boot-recovery5). Wypalenie skrotu klucza w OTP
    nie jest cofalne; zgubiony klucz = brak aktualizacji bootloadera. Najpierw przetestuj
    caly lancuch BEZ secure boot, miej zapasowe RPi.
[DESTRUKCYJNE] luks-tpm-provision (na urzadzeniu) kasuje partycje danych.
[OP-TEE na RPi5] brak dojrzalego portu w Yocto - TEE demonstrowane w QEMU (profil qemu-optee).
[WSKAZOWKA TPM] jesli TPM nie odpowiada (tpm_tis_spi -110 / brak /dev/tpm*): sprawdz okablowanie i sam modul
    (wczesniej przyczyna byl uszkodzony modul); zwykly 'reboot' nie resetuje 3.3V GPIO - odetnij zasilanie 10-15 s.
EOF
}

###############################################################################
# MAIN
###############################################################################
run_all() {
    select_profile
    ask_target_disk
    check_host
    fetch_layers
    create_local_layers
    setup_build
    verify_recipes || true
    print_manual_steps
    echo
    if confirm_yn "Kontynuowac budowe obrazu teraz (bitbake ${IMAGE_NAME})?"; then
        build_image
        if [ "$PROFILE" = "rpi5" ]; then
            if [ -n "$TARGET_DISK" ] && confirm_yn "Zapisac obraz na ${TARGET_DISK} teraz?"; then
                flash_image
            else
                info "Zapis pominiety: $0 flash --disk /dev/sdX"
            fi
        else
            info "Uruchom w QEMU: $0 run --profile $PROFILE"
        fi
    else
        info "Build pominiety: $0 build --profile $PROFILE"
    fi
    ok "Gotowe. Notatka: $WORKDIR/NOTATKA.md"
}

case "$STAGE" in
    all)     run_all ;;
    check)   select_profile; check_host ;;
    layers)  select_profile; check_host; fetch_layers; create_local_layers; setup_build ;;
    gen)     select_profile; create_local_layers; gen_qemu_runners ;;
    notes)   select_profile; gen_docs ;;
    verify)  select_profile; verify_recipes ;;
    build)   select_profile; build_image ;;
    flash)   select_profile; ask_target_disk; flash_image ;;
    rebuild) select_profile; ask_target_disk; build_image; flash_image ;;
    run)     select_profile; run_qemu ;;
esac
