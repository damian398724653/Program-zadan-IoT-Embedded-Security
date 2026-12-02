#!/usr/bin/env bash
# Zbiera logi dowodowe na urządzeniu (RPi5/VM) do jednego pliku tekstowego.
#   sudo scripts/collect-evidence.sh <01..07> [katalog-wyjściowy]
# Wynik: <katalog>/stage-NN/<etap>-<data>.log  (domyślnie ./evidence). Maskuje MAC i numery seryjne.
# Nie zbiera haseł, PIN-ów ani kluczy; i tak przejrzyj plik przed commitem.
set -uo pipefail
umask 077
STAGE="${1:-}"; [[ "$STAGE" =~ ^(0[1-7])$ ]] || { sed -n '2,5p' "$0"; exit 1; }
OUT_ROOT="${2:-evidence}"; DIR="$OUT_ROOT/stage-$STAGE"; mkdir -p "$DIR"
FILE="$DIR/stage-$STAGE-$(date +%Y-%m-%d_%H%M).log"

redact() { sed -E 's/([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}/XX:XX:XX:XX:XX:XX/g; s/(Serial[^:=]*[:=] *)[0-9A-Za-z]+/\1<redacted>/g; s/(pin|PIN|password|passwd|secret)([^ =:]*[=:] *)[^ ]+/\1\2<redacted>/g'; }
run() {  # run <opis> <komenda...>
    local desc="$1"; shift
    { echo; echo "### $desc"; echo "\$ $*"; } >> "$FILE"
    if command -v "$1" >/dev/null 2>&1 || [[ "$1" == bash || "$1" == cat || "$1" == ls ]]; then
        "$@" 2>&1 | redact >> "$FILE"
    else
        echo "(brak polecenia: $1)" >> "$FILE"
    fi
}

{ echo "# Evidence stage-$STAGE"; echo "# Data: $(date -u +%FT%TZ)"; echo "# Host: $(hostname)"; } > "$FILE"
run "Jądro i system" uname -a
run "Model płytki" bash -c 'tr -d "\0" < /proc/device-tree/model 2>/dev/null; echo'
run "System" cat /etc/os-release
run "Dyski" lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT
run "Cmdline" cat /proc/cmdline
run "Usługi z błędem" systemctl --failed --no-pager

case "$STAGE" in
  01) run "Profil Gentoo" eselect profile show
      run "make.conf" bash -c "grep -E '^(COMMON_FLAGS|CFLAGS|CXXFLAGS|MAKEOPTS|USE)=' /etc/portage/make.conf"
      run "Opcje kernela" bash -c "zcat /proc/config.gz | grep -E 'CONFIG_(EFI_STUB|VIRTIO_BLK|VIRTIO_NET|EXT4_FS|DEVTMPFS)='"
      run "Mounty" findmnt / ;;
  02) run "Architektura" uname -m
      run "Użytkownik" id
      run "SSH" bash -c "rc-service sshd status || systemctl status sshd --no-pager"
      run "Interfejsy" ip -br link ;;
  03) run "Raport peryferiów" bash -c "cat /var/log/peripherals-report.txt"
      run "PCI" lspci -k
      run "USB" lsusb -t
      run "Konfiguracja boot" bash -c "grep -vE '^\s*(#|$)' /boot/config.txt /boot/firmware/config.txt 2>/dev/null" ;;
  04) run "Urządzenia TPM" bash -c "ls -l /dev/tpm*"
      run "TPM producent/wersja" bash -c "tpm2_getcap properties-fixed | grep -A2 -E 'TPM2_PT_MANUFACTURER|TPM2_PT_FIRMWARE_VERSION_1'"
      run "PCR 0-7" tpm2_pcrread sha256:0,1,2,3,4,5,6,7
      run "PCR 9-10" tpm2_pcrread sha256:9,10
      run "Losowość TPM" tpm2_getrandom 8 --hex
      run "Komunikaty TPM" bash -c "dmesg | grep -i tpm"
      run "Overlaye" bash -c "ls /boot/overlays /boot/firmware/overlays 2>/dev/null | grep -iE 'tpm|bcm2712d0'"
      run "tpm2_ptool" bash -c "command -v tpm2_ptool || echo BRAK"
      run "OP-TEE" bash -c "ls /dev/tee* 2>&1; command -v xtest || echo 'xtest: brak'" ;;
  05) run "PCR 0-10" tpm2_pcrread sha256:0,1,2,3,4,5,6,7,8,9,10
      run "Nagłówek LUKS (bez sekretów)" bash -c "for d in \$(lsblk -pnlo NAME,FSTYPE | awk '\$2==\"crypto_LUKS\"{print \$1}'); do cryptsetup luksDump \"\$d\" | sed -E 's/(UUID|Salt|Digest|MK digest|MK salt)[^:]*:.*/\1: <redacted>/'; done"
      run "Mapowania dm-crypt" bash -c "dmsetup ls --target crypt" ;;
  06) run "Zmienne U-Boot" bash -c "fw_printenv active upgrade_available bootcount bootlimit"
      run "Wersja OTA" cat /etc/ota-release
      run "Licznik anti-rollback (TPM)" ota-counter read
      run "Etykiety partycji" bash -c "ls -l /dev/disk/by-label"
      run "ota-confirm" systemctl status ota-confirm.service --no-pager
      run "swupdate" bash -c "swupdate -h 2>&1 | head -3" ;;
  07) run "Sloty tokenów PKCS#11" bash -c "pkcs11-tool --module \${PKCS11_MODULE:-/usr/lib/pkcs11/libtpm2_pkcs11.so} --list-token-slots"
      run "Certyfikat urządzenia (publiczny)" bash -c "openssl x509 -in \${PKI_DIR:-/data/pki}/current.crt -noout -subject -issuer -dates -serial -fingerprint -sha256"
esac

echo "Zapisano: $FILE"; echo "Przejrzyj plik przed commitem (adresy IP, nazwy hostów)."
