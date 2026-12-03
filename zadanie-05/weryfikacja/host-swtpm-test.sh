#!/usr/bin/env bash
# Etap 05 / HOST: test LOGIKI polityki PCR na programowym TPM (swtpm) - bez RPi5 i bez dm-crypt.
#
# Co jest testowane NAPRAWDĘ: te same skrypty, które trafiają do obrazu (measure-lib.sh, luks-tpm-lib.sh,
# measured-boot.sh, luks-tpm-update.sh) są WYCIĘTE z zadanie-05/artefakty/Yocto.sh i uruchomione na swtpm:
#   seal pod PCR -> unseal w stanie zaufanym -> odmowa po zmianie cmdline/kernela/config.txt
#   -> przewidywanie PCR i re-sealing "next" przed aktualizacją -> rollback kernela.
# Czego NIE testuje: dm-crypt/LUKS (slot z passphrase), prawdziwego firmware RPi5, sprzętowego TPM.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# biblioteka: w repo github-pages/verification/, na urządzeniu katalog wyżej (/usr/share/embedded-lab/verification/)
LIB="$HERE/../../github-pages/verification"; [[ -r $LIB/lib.sh ]] || LIB="$HERE/.."
# shellcheck source=../../github-pages/verification/lib.sh
source "$LIB/lib.sh"
vf_begin 05 host "$@"
YOCTO="$VF_ROOT/zadanie-05/artefakty/Yocto.sh"

for b in swtpm swtpm_setup swtpm_ioctl tpm2_startup tpm2_shutdown tpm2_pcrread tpm2_createprimary openssl awk; do
  have "$b" || { echo "Brak '$b'. Ubuntu: sudo apt install swtpm swtpm-tools tpm2-tools openssl"; exit 2; }
done

W="$(mktemp -d)"; PORT=$((20000 + RANDOM % 20000))
cleanup() { [[ -f "$W/swtpm.pid" ]] && kill "$(cat "$W/swtpm.pid")" 2>/dev/null; rm -rf "$W"; }
trap cleanup EXIT
mkdir -p "$W"/{lib,tpm,state,tmp}

extract() { # wycina treść heredoc-a:  w "$R/files/<nazwa>" <<'EOF' ... EOF
  awk -v n="/files/$1\"" 'f==0 && index($0,n) && index($0,"<<'"'"'EOF'"'"'"){f=1; next} f==1 && $0=="EOF"{exit} f==1' "$YOCTO"
}
for f in measure-lib.sh luks-tpm-lib.sh measured-boot.sh luks-tpm-update.sh; do
  extract "$f" > "$W/lib/$f"
  [[ -s "$W/lib/$f" ]] || { echo "Nie udało się wyciąć $f z Yocto.sh"; exit 2; }
done
if [[ $EUID -ne 0 ]]; then   # skrypty wymagają root; TPM jest programowy, więc to bezpieczne
  sed -i 's/"\$(id -u)" = 0/"0" = 0/' "$W"/lib/*.sh
  vf_info "uruchomiono bez root: kontrola 'wymaga root' pominięta w kopii testowej (TPM jest programowy)"
fi
chmod +x "$W"/lib/*.sh

tpm_start() {
  swtpm socket --tpmstate "dir=$W/tpm" --tpm2 --server "type=tcp,port=$PORT" --ctrl "type=tcp,port=$((PORT+1))" \
        --flags not-need-init,startup-clear --daemon --pid "file=$W/swtpm.pid" || return 1
  for _ in $(seq 1 50); do tpm2_getrandom 1 >/dev/null 2>&1 && return 0; sleep 0.1; done
  return 1
}
# "czysty reboot": Shutdown(CLEAR) + CMD_INIT przez port sterujący + Startup(CLEAR) => PCR wracają do 0, klucze/seed zostają.
# Bez Shutdown TPM uznałby to za awaryjne wyłączenie i zwiększył licznik DA (lockout) - to ważne przy testach "power loss".
tpm_cycle() {
  tpm2_shutdown -c >/dev/null 2>&1
  swtpm_ioctl --tcp "127.0.0.1:$((PORT+1))" -i >/dev/null 2>&1 || return 1
  tpm2_startup -c >/dev/null 2>&1
}
swtpm_setup --tpmstate "$W/tpm" --tpm2 --createek --create-ek-cert --create-platform-cert --lock-nvram --overwrite >/dev/null 2>&1 \
  || { echo "swtpm_setup nie powiódł się"; exit 2; }

export LUKS_TPM_CONF=/nonexistent LUKS_TPM_LIB="$W/lib" STATE_DIR="$W/state" TMPBASE="$W/tmp"
export MEASURE_DONE_FILE="$W/measured.done" DT_MODEL_FILE="$W/model" SECUREBOOT_STATE_FILE="$W/sb"
export TPM2TOOLS_TCTI="swtpm:port=$PORT" SEAL_PCRS="0,1,4,5,7" PCR_BANK=sha256
printf 'Raspberry Pi 5 Model B Rev 1.0' > "$W/model"; printf 'disabled' > "$W/sb"

mkboot() { # <katalog> <seed>
  mkdir -p "$1/overlays"
  printf 'dtoverlay=bcm2712d0\ndtoverlay=tpm-slb9670\n' > "$1/config.txt"
  printf 'overlay-%s' "$2" > "$1/overlays/tpm-slb9670.dtbo"
  printf 'dtb-%s' "$2" > "$1/bcm2712-rpi-5-b.dtb"
  head -c 4096 /dev/zero | tr '\0' "$(printf '%d' $((97 + $2)) | awk '{printf "%c",$1}')" > "$1/kernel_2712.img"
  printf 'console=tty1 root=/dev/mmcblk0p2 rootwait ota.slot=A\n' > "$1/cmdline.txt"
}
mkboot "$W/bootA" 1; mkboot "$W/bootB" 2
echo 'console=tty1 root=/dev/mmcblk0p2 rootwait ota.slot=A quiet\n' > "$W/bootB/cmdline.txt"

boot() { # "restart" TPM (PCR=0) i uruchom measured-boot na wskazanym katalogu
  tpm_cycle || return 1
  rm -f "$MEASURE_DONE_FILE"; export BOOT_DIR="$1"
  "$W/lib/measured-boot.sh" >/dev/null
}
pcrs() { for p in 0 1 2 3 4 5 6 7; do tpm2_pcrread -Q -o "$W/p" "sha256:$p" && echo "$p $(od -An -v -tx1 "$W/p" | tr -d ' \n')"; done; }
pcr() { pcrs | awk -v p="$1" '$1==p{print $2}'; }
# shellcheck disable=SC1091
lib() { ( . "$W/lib/luks-tpm-lib.sh"; "$@" ); }
unseal() { lib unseal_key "$STATE_DIR/${1:-current}"; }

# --- predykaty (funkcje są widoczne w vf_check, bo kontrola idzie w subshellu) ---
ZERO=0000000000000000000000000000000000000000000000000000000000000000
t_pcrs_zero()   { ! pcrs | awk -v z="$ZERO" '$2 != z' | grep -q .; }
t_pcrs_set()    { local p; for p in 0 1 4 5 7; do [[ "$(pcr "$p")" != "$ZERO" ]] || return 1; done; }
t_events()      { [[ "$(wc -l < "$STATE_DIR/events.log")" -ge 7 ]]; }
t_unseal_ok()   { unseal "${1:-current}" >/dev/null 2>&1; }
t_unseal_deny() { ! unseal "${1:-current}" >/dev/null 2>&1; }
t_key_is()      { [[ "$(unseal "$1" 2>/dev/null)" == "$(cat "$KEY")" ]]; }
t_same_pcrs()   { [[ "$P_A" == "$(pcrs)" ]]; }
t_status_ok()   { local o; o="$(BOOT_DIR="$1" "$W/lib/luks-tpm-update.sh" status)"; grep -q ZGODNE <<<"$o" && ! grep -q rozne <<<"$o"; }
t_next_files()  { [[ -f "$STATE_DIR/next.pub" && -f "$STATE_DIR/next.priv" && -f "$STATE_DIR/next.sel" ]]; }

vf_section "Przygotowanie: swtpm + skrypty wycięte z Yocto.sh"
tpm_start
vf_check S05-H1 "swtpm startuje czysto: PCR 0-7 = 0 (tak wygląda start bez żadnych pomiarów)" t_pcrs_zero

vf_section "Stan zaufany: pomiar, sealing, auto-unlock"
boot "$W/bootA"
vf_check S05-H2 "measured-boot zapisał ≥7 zdarzeń w events.log" t_events
vf_check S05-H2b "measured-boot rozszerzył PCR 0,1,4,5,7 (różne od zera)" t_pcrs_set
P_A="$(pcrs)"
KEY="$W/key"; openssl rand -hex 32 | tr -d '\n' > "$KEY"
vf_check S05-H3 "seal: klucz zapieczętowany pod polityką PCR 0,1,4,5,7" lib seal_key "$KEY" "$STATE_DIR/current" "sha256:$SEAL_PCRS"
vf_check S05-H4 "auto-unlock w stanie zaufanym: odpieczętowany klucz == oryginał" t_key_is current

vf_section "Powtarzalność"
boot "$W/bootA"
vf_check S05-H5 "ten sam stan po ponownym starcie => identyczne PCR" t_same_pcrs
vf_check S05-H6 "ten sam stan po ponownym starcie => unseal działa" t_unseal_ok current

vf_section "Odmowa po manipulacji (sedno etapu 05)"
tamper_case() { # <etykieta> <PCR który ma się zmienić> <polecenie modyfikujące kopię bootA>
  rm -rf "$W/bootT"; cp -a "$W/bootA" "$W/bootT"; eval "$3"; boot "$W/bootT"
  [[ "$(pcr "$2")" != "$(awk -v p="$2" '$1==p{print $2}' <<<"$P_A")" ]] || { echo "PCR$2 się nie zmienił po: $1"; return 1; }
  t_unseal_ok current && { echo "unseal NIE odmówił po: $1"; return 1; }
  return 0
}
vf_check S05-H7  "zmiana cmdline.txt => PCR5 inny => odmowa unseal"         tamper_case cmdline 5 "echo ' init=/bin/sh' >> '$W/bootT/cmdline.txt'"
vf_check S05-H8  "zmiana kernela => PCR4 inny => odmowa unseal"             tamper_case kernel  4 "echo x >> '$W/bootT/kernel_2712.img'"
vf_check S05-H9  "zmiana config.txt/overlay => PCR1 inny => odmowa unseal"  tamper_case config  1 "echo 'dtoverlay=spi1-1cs' >> '$W/bootT/config.txt'"
boot "$W/bootA"
vf_check S05-H10 "powrót do stanu zaufanego => auto-unlock znów działa" t_unseal_ok current

vf_section "Aktualizacja: przewidywanie PCR + re-sealing 'next' PRZED rebootem"
BOOT_DIR="$W/bootA" "$W/lib/luks-tpm-update.sh" prepare --boot-dir "$W/bootB" >/dev/null 2>&1
vf_check S05-H11 "luks-tpm-update prepare tworzy next.{pub,priv,sel}" t_next_files
boot "$W/bootB"
vf_check S05-H12 "start z NOWYM kernelem: stara polityka (current) odmawia" t_unseal_deny current
vf_check S05-H13 "start z NOWYM kernelem: nowa polityka (next) odblokowuje ten SAM klucz" t_key_is next
vf_check S05-H14 "przewidziane PCR == żywe PCR (luks-tpm-update status: ZGODNE)" t_status_ok "$W/bootB"
boot "$W/bootA"
vf_check S05-H15 "rollback kernela: current nadal działa, bez ponownego sealingu" t_unseal_ok current

vf_section "Znane ograniczenie (świadomie pokazane)"
forged() { # kod z uprawnieniami roota powtarza ZAUFANE skróty z events.log mimo zmanipulowanego /boot
  rm -rf "$W/bootT"; cp -a "$W/bootA" "$W/bootT"; echo ' init=/bin/sh' >> "$W/bootT/cmdline.txt"
  tpm_cycle
  while read -r pcr dig _; do tpm2_pcrextend "$pcr:sha256=$dig" >/dev/null; done < "$STATE_DIR/events.log"
  t_unseal_ok current
}
t_forgery_blocked() { ! forged; }   # FAIL tej kontroli = podszycie zadziałało = znane ograniczenie
# WARN (nie FAIL): to ograniczenie ma trafić do threat modelu w notatce 05
vf_warn S05-H16 "pomiar w userspace NIE jest odporny na kod z uprawnieniami roota (pełny measured boot = firmware/UEFI, etap 04)" t_forgery_blocked
vf_info "Obejmuje: logikę PCR/sealing/update. Nie obejmuje: LUKS (passphrase recovery), RPi5, fizyczny TPM -> poziomy VM i RPi5."
vf_end
