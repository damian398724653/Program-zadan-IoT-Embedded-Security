#!/usr/bin/env bash
# Etap 04 - Yocto + measured boot (TPM) + PKCS#11 + OP-TEE. Poziomy: host (build/warstwy), vm (QEMU ARM64 + swtpm), rpi5.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# biblioteka: w repo github-pages/verification/, na urządzeniu katalog wyżej (/usr/share/embedded-lab/verification/)
LIB="$HERE/../../github-pages/verification"; [[ -r $LIB/lib.sh ]] || LIB="$HERE/.."
# shellcheck source=../../github-pages/verification/lib.sh
source "$LIB/lib.sh"
# shellcheck source=../../github-pages/verification/lib-tpm.sh
source "$LIB/lib-tpm.sh"
vf_begin 04 "$@"
# kryteria programu -> kontrole i pliki dowodowe (CRITERIA-<poziom>.md)
vf_criterion C1 'Własna warstwa Yocto, czysty podział BSP / distro / aplikacje; obraz buduje się powtarzalnie i odpala też pod QEMU ARM64' 'S04-H3 S04-H4 S04-H5 S04-H6 S04-H7 S04-H8 S04-H9 S04-V*' ''
vf_criterion C2 'Measured boot: kolejne etapy rozszerzają PCR-y; umie pokazać i objaśnić mapę PCR 0–7' 'S04-V6 S04-V7 S04-V8 S04-V9 S04-R6 S04-R7 S04-R8 S04-R9' 'pcr-snapshots.txt'
vf_criterion C3 'tpm2-tools + tpm2-pkcs11: klucz w TPM, podpis przez PKCS#11' 'S04-V12 S04-R11' 'pkcs11-tpm.log'
vf_criterion C4 'OP-TEE (RPi lub QEMU ARMv8): xtest przechodzi; PKCS#11 TA spięte z libp11/OpenSC' 'S04-V13 S04-V14 S04-V15 S04-R13' ''
vf_criterion C5 'Notatka: TPM vs TEE — co chroni przed czym, kiedy który' 'S04-H10' ''
WORKDIR="${WORKDIR:-$HOME/yocto-secure}"
NOTE="$VF_ROOT/zadanie-04/notatka.md"

# ---- tryb prowadzony (--guided) ----
guided_pkcs11() {
  vf_info "Demo tworzy token PKCS#11 i klucz WEWNĄTRZ TPM, podpisuje przez PKCS#11 i weryfikuje openssl."
  vf_info "PIN-y podajesz teraz (nie są wyświetlane ani zapisywane w logu)."
  vf_confirm "Uruchomić demo?" || return 2
  local so up
  vf_ask_secret so "SOPIN (min. 6 znaków)"; vf_ask_secret up "USERPIN (min. 6 znaków)"
  if (( ${#so} < 6 || ${#up} < 6 )); then vf_info "PIN-y za krótkie - pominięto"; return 2; fi
  SOPIN="$so" USERPIN="$up" vf_run_log pkcs11-tpm.log tpm-pkcs11-demo; local rc=$?
  local f c; f="$(vf_evfile pkcs11-tpm.log)"; c="$(cat "$f")"; c="${c//"$so"/***}"; c="${c//"$up"/***}"; printf '%s\n' "$c" > "$f"
  return $(( rc != 0 ))
}
guided_S04_R11() { guided_pkcs11; }
guided_S04_V12() { guided_pkcs11; }
guided_S04_R12() {
  local f n u; f="$(vf_evfile pcr-snapshots.txt)"
  vf_info "Zapis PCR tego rozruchu do $f i porównanie z poprzednimi. Potrzebne 3 zapisy po STARCIE PO ODCIĘCIU ZASILANIA."
  vf_confirm "Zapisać snapshot PCR tego rozruchu?" || return 2
  bash "$HERE/pcr-snapshot.sh"
  n=$(grep -c '^### ' "$f" 2>/dev/null || echo 0)
  if (( n < 3 )); then
    vf_info "Masz zapisów: $n/3. Teraz: poweroff -> odłącz zasilanie na ~10 s -> po starcie (odczekaj ~2 min): lab-verify 4 --guided"
    return 2
  fi
  u=$(awk '/^### /{if(b)print b; b=""; next}{b=b $0}END{print b}' "$f" | tail -3 | sort -u | wc -l)
  (( u == 1 ))
}

device_tpm_checks() { # wspólne dla vm i rpi5; L = V|R
  local L="$1"
  vf_section "TPM i mapa PCR 0-7"
  vf_check "S04-${L}1" "węzły TPM: /dev/tpm0 i /dev/tpmrm0 (resource manager)" bash -c 'test -e /dev/tpm0 && test -e /dev/tpmrm0'
  vf_show  "S04-${L}2" "producent/wersja TPM (RPi5: Infineon 'IFX')" bash -c "$(declare -f tpm_mfr); tpm_mfr"
  vf_check "S04-${L}3" "tpm2_getrandom działa" tpm_random
  vf_show  "S04-${L}4" "PCR 0-7 (zapisz do evidence)" tpm_pcrs
  vf_warn  "S04-${L}5" "licznik DA (lockout) = 0 (nieczyste wyłączenia i błędy autoryzacji go podbijają)" tpm_lockout_zero
}

case "$VF_LEVEL" in
host)
  vf_section "HOST: warstwy Yocto i powtarzalność"
  vf_check S04-H1 "Yocto.sh: składnia + shellcheck" bash -c "bash -n '$VF_ROOT/zadanie-04/artefakty/Yocto.sh' && { ! command -v shellcheck >/dev/null || shellcheck -S warning '$VF_ROOT/zadanie-04/artefakty/Yocto.sh'; }"
  vf_warn  S04-H2 "Yocto.sh check --profile qemu-tpm (zależności hosta)" timeout 120 "$VF_ROOT/zadanie-04/artefakty/Yocto.sh" check --profile qemu-tpm
  if [[ ! -d $WORKDIR/meta-rpi5-bsp ]]; then
    for id in S04-H3a S04-H3b S04-H3c S04-H4 S04-H5 S04-H6; do
      vf_manual "$id" "warstwy Yocto nie istnieją w $WORKDIR - uruchom ./zadanie-04/artefakty/Yocto.sh init (WORKDIR=... jeśli inny katalog), potem powtórz" "zadanie-04/dowody/"
    done
  else
    n=0; for l in bsp distro apps; do n=$((n+1)); sfx=$(echo abc | cut -c$n)
      vf_check "S04-H3$sfx" "warstwa meta-rpi5-$l istnieje i ma conf/layer.conf (czysty podział BSP/distro/aplikacje)" test -f "$WORKDIR/meta-rpi5-$l/conf/layer.conf"
    done
    vf_check S04-H4 "rewizje warstw upstream przypięte (layers.lock) - warunek powtarzalności" test -s "$WORKDIR/layers.lock"
    vf_check S04-H5 "podział odpowiedzialności: IMAGE_INSTALL tylko w warstwie aplikacji (nie w BSP/distro)" bash -c "test -d '$WORKDIR/meta-rpi5-bsp' && test -d '$WORKDIR/meta-rpi5-distro' && ! grep -rl 'IMAGE_INSTALL' '$WORKDIR/meta-rpi5-bsp' '$WORKDIR/meta-rpi5-distro' 2>/dev/null | grep -q ."
    vf_check S04-H6 "DISTRO=secure-rpi5 zdefiniowane w warstwie distro" bash -c "ls '$WORKDIR'/meta-rpi5-distro/conf/distro/*.conf >/dev/null 2>&1"
  fi
  vf_manual S04-H7 "bitbake-layers show-layers: 3 warstwy rpi5 + upstream z priorytetami" "zadanie-04/dowody/layers.txt"
  vf_manual S04-H8 "powtarzalny build: rm -rf build-qemu-tpm/tmp; ponowny bitbake; porównaj *.manifest i sha256 rootfs z poprzednim buildem" "zadanie-04/dowody/build-1.manifest vs build-2.manifest (diff pusty)"
  vf_manual S04-H9 "obraz startuje pod QEMU ARM64: ./zadanie-04/artefakty/Yocto.sh run --profile qemu-tpm (potem poziom VM)" "zadanie-04/dowody/qemu-boot.log"
  vf_check S04-H10 "notatka 04: TPM vs TEE + tabela mapy PCR 0-7 (8 wierszy) + threat model" bash -c "grep -qi 'TPM vs TEE\\|różnica TPM' '$NOTE' && [[ \$(grep -cE '^\| *(PCR ?)?[0-7] *\|' '$NOTE') -ge 8 ]] && grep -qi 'threat' '$NOTE'"
  ;;
vm)
  vf_section "VM (QEMU ARM64 + swtpm): obraz z Yocto.sh run --profile qemu-tpm"
  device_tpm_checks V
  vf_check S04-V6 "PCR 0-7 niezerowe: UEFI/firmware w QEMU faktycznie mierzy rozruch" tpm_pcrs_nonzero
  vf_check S04-V7 "log zdarzeń TCG dostępny (/sys/kernel/security/tpm0/binary_bios_measurements)" tpm_eventlog_present
  vf_show  S04-V8 "kto rozszerzył który PCR (tpm2_eventlog) - to jest 'mapa PCR' z dowodem" tpm_eventlog_summary
  vf_show  S04-V9 "pcr-map: mapa PCR 0-7 z objaśnieniem" bash -c "command -v pcr-map >/dev/null && pcr-map"
  vf_warn  S04-V10 "measured-boot.service (pomiar w userspace) aktywny" systemctl is-active --quiet measured-boot.service
  vf_section "PKCS#11 na TPM i na TEE"
  vf_check S04-V11 "tpm2_ptool DZIAŁA (nie tylko istnieje: wymaga python3-tpm2-pytss; brak = przebuduj obraz nowym Yocto.sh)" bash -c "tpm2_ptool --help >/dev/null 2>&1"
  if [[ -n "${SOPIN:-}" && -n "${USERPIN:-}" ]]; then vf_show S04-V12 "klucz w TPM + podpis przez PKCS#11 (tpm-pkcs11-demo)" tpm-pkcs11-demo
  else vf_manual S04-V12 "SOPIN=… USERPIN=… tpm-pkcs11-demo (klucz wygenerowany w TPM, podpis przez pkcs11-tool, weryfikacja openssl)" "zadanie-04/dowody/pkcs11-tpm.log"; fi
  vf_warn  S04-V13 "OP-TEE: /dev/teepriv0 i /dev/tee0 (profil qemu-optee)" bash -c "test -e /dev/tee0 && test -e /dev/teepriv0"
  vf_manual S04-V14 "xtest -> 'of which 0 failed' (profil qemu-optee, jako root)" "zadanie-04/dowody/xtest.log"
  vf_manual S04-V15 "PKCS#11 TA przez libckteec/OpenSC: pkcs11-tool --module <libckteec.so> -L, potem podpis" "zadanie-04/dowody/pkcs11-optee.log"
  ;;
rpi5)
  vf_section "RPi5 + fizyczny TPM (LetsTrust, Infineon SPI)"
  device_tpm_checks R
  vf_warn  S04-R6 "PCR 0-7 niezerowe (UWAGA: na RPi5 niezerowe PCR to efekt measured-boot.service w userspace, nie firmware)" tpm_pcrs_nonzero
  vf_warn  S04-R7 "baseline PCR PRZED pomiarem = 0 => potwierdza, że firmware RPi5 niczego nie mierzy" tpm_baseline_zero
  vf_check S04-R8 "measured-boot.service aktywny, events.log zawiera zdarzenia PCR 0-7" bash -c "systemctl is-active --quiet measured-boot.service && [[ \$(wc -l < /var/lib/luks-tpm/events.log) -ge 7 ]]"
  vf_show  S04-R9 "pcr-map: mapa PCR 0-7 + zdarzenia, które je rozszerzyły" bash -c "command -v pcr-map >/dev/null && pcr-map"
  vf_check S04-R10 "tpm2_ptool DZIAŁA (nie tylko istnieje: wymaga python3-tpm2-pytss; brak = przebuduj obraz nowym Yocto.sh)" bash -c "tpm2_ptool --help >/dev/null 2>&1"
  if [[ -n "${SOPIN:-}" && -n "${USERPIN:-}" ]]; then vf_show S04-R11 "klucz w TPM + podpis przez PKCS#11" tpm-pkcs11-demo
  else vf_manual S04-R11 "SOPIN=… USERPIN=… tpm-pkcs11-demo na fizycznym TPM" "zadanie-04/dowody/pkcs11-tpm.log"; fi
  vf_manual S04-R12 "powtarzalność PCR: 3 starty PO ODCIĘCIU ZASILANIA (poweroff, ~10 s; sam reboot może nie zerować PCR) -> bash /usr/share/embedded-lab/verification/stage-04/pcr-snapshot.sh (porównuje z poprzednimi)" "zadanie-04/dowody/pcr-snapshots.txt"
  vf_warn  S04-R13 "OP-TEE na RPi5: /dev/tee0 (port niedojrzały; zaliczenie przez QEMU ARMv8 jest dopuszczalne wg programu)" test -e /dev/tee0
  ;;
esac
vf_end
