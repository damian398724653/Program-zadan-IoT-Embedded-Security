#!/usr/bin/env bash
# Etap 06 - podpisane aktualizacje OTA (SWUpdate, A/B + rescue, bootcount, anti-rollback).
# Poziomy: host (model + podpisy + logika anti-rollback), vm (QEMU), rpi5 (fizycznie).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../lib.sh
source "$HERE/../lib.sh"
# shellcheck source=../lib-tpm.sh
source "$HERE/../lib-tpm.sh"
vf_begin 06 "$@"
# kryteria programu -> kontrole i pliki dowodowe (CRITERIA-<poziom>.md)
vf_criterion C1 'Urządzenie odrzuca niepodpisany lub przepodpisany złym kluczem artefakt' 'S06-H2 S06-V10 S06-R10' 'negatives-*.log'
vf_criterion C2 'Zerwanie zasilania w połowie update'\''u → stary slot (bootcount + watchdog w U-Boocie, automatyczny rollback — zademonstrowane)' 'S06-H1 S06-H7 S06-V12 S06-V13 S06-R12 S06-R13' 'powerloss-*.log rollback-*.log'
vf_criterion C3 'Anti-rollback: instalacja starszej wersji niż licznik — odmowa' 'S06-H3 S06-H4 S06-H5 S06-V14 S06-R14' 'antirollback.log'
vf_criterion C4 'Dane provisioningu przeżywają upgrade' 'S06-H6 S06-V15 S06-R15' 'provisioning-survives.log'

# ---- tryb prowadzony (--guided) ----
OTA_SC="$HERE/ota-scenarios.sh"
guided_negatives() {
  vf_info "Negatywy OTA: każdy zły artefakt ma być ODRZUCONY, a zmienne U-Boot i nieaktywny slot nietknięte."
  vf_info "Potrzebne pliki .swu: good, unsigned, tampered, wrongkey (przygotowanie: github-pages/docs/verification/stage-06)."
  vf_confirm "Mam pliki i chcę uruchomić test (nic nie jest instalowane, slot się nie zmienia)?" || return 2
  local g u t w; vf_ask g "Ścieżka good.swu"; vf_ask u "Ścieżka unsigned.swu"; vf_ask t "Ścieżka tampered.swu"; vf_ask w "Ścieżka wrongkey.swu"
  local x; for x in "$g" "$u" "$t" "$w"; do [[ -r $x ]] || { vf_info "brak pliku: $x"; return 2; }; done
  VF_EVIDENCE_DIR="${VF_EVIDENCE_DIR:-}" bash "$OTA_SC" negatives "$g" "$u" "$t" "$w"
}
guided_S06_x10() { guided_negatives; }
guided_positive() {
  local ua; ua="$(fw_printenv -n upgrade_available 2>/dev/null || echo 0)"
  if [[ $ua == 1 ]]; then
    vf_info "Wykryto zainstalowaną, niepotwierdzoną aktualizację (upgrade_available=1) - to krok po restarcie."
    vf_confirm "Pokazać stan i potwierdzić (confirm)?" || return 2
    bash "$OTA_SC" confirm
    return
  fi
  vf_info "Instalacja poprawnego artefaktu na NIEAKTYWNY slot (aktywny działa dalej). Potem restart i ponowne uruchomienie tego trybu."
  vf_confirm "Zainstalować good.swu na nieaktywny slot?" || return 2
  local g; vf_ask g "Ścieżka good.swu"
  [[ -r $g ]] || { vf_info "brak pliku: $g"; return 2; }
  bash "$OTA_SC" positive "$g" || return 1
  vf_info "Teraz: reboot, po starcie odczekaj i uruchom ponownie: lab-verify 6 --guided (potwierdzi aktualizację)."
  return 2
}
guided_S06_x11() { guided_positive; }
guided_provisioning() {
  local m=/data/provisioning.marker f; f="$(vf_evfile provisioning-survives.log)"
  if [[ ! -e $m ]]; then
    vf_info "Znacznik nie istnieje - tworzę go PRZED aktualizacją, potem sprawdzisz go po update."
    vf_confirm "Utworzyć $m?" || return 2
    echo ok > "$m"; { echo "# $(date -u +%FT%TZ) utworzono $m: $(cat "$m")"; } >> "$f"
    vf_info "Po aktualizacji (i po rollbacku) uruchom ten tryb ponownie."
    return 2
  fi
  { echo "# $(date -u +%FT%TZ) $m istnieje, zawartość: $(cat "$m")"; } >> "$f"; cat "$f"
  [[ "$(cat "$m")" == ok ]]
}
guided_S06_x15() { guided_provisioning; }
T6="$VF_ROOT/github-pages/implementation/task6-ota"
OTA="$T6/meta-rpi5-ota"
NOTE="$VF_ROOT/github-pages/docs/engineering-notes/stage-06.md"
FILES="$OTA/recipes-core/ota-tools/files"

antirollback_case() { # <licznik w TPM> <licznik artefaktu> <oczekiwany rc>
  local d; d="$(mktemp -d)"
  sed 's|\[ -c /dev/tpmrm0 \]|true|' "$FILES/ota-check-rollback" > "$d/ota-check-rollback"
  printf '#!/bin/sh\necho %s\n' "$1" > "$d/ota-counter"; chmod +x "$d/ota-counter" "$d/ota-check-rollback"
  PATH="$d:$PATH" sh "$d/ota-check-rollback" preinst "$2" >/dev/null 2>&1; local rc=$?
  rm -rf "$d"; [[ $rc -eq $3 ]]
}

case "$VF_LEVEL" in
host)
  vf_section "HOST: logika, podpisy, układ obrazu"
  vf_check S06-H1 "model logiki A/B + bootcount + rollback (Python) - wszystkie scenariusze" python3 "$T6/tools/model-bootlogic.py"
  vf_show  S06-H2 "podpisy: poprawny OK; zmieniony / obcy klucz / niepodpisany ODRZUCONE (OpenSSL CMS + SoftHSM)" bash "$T6/tools/test-signing.sh"
  vf_check S06-H3 "anti-rollback: licznik artefaktu NIŻSZY niż w TPM -> odmowa (rc=1)"  antirollback_case 5 3 1
  vf_check S06-H4 "anti-rollback: licznik RÓWNY -> przyjęty"                           antirollback_case 5 5 0
  vf_check S06-H5 "anti-rollback: licznik WYŻSZY -> przyjęty"                          antirollback_case 5 7 0
  vf_check S06-H6 "układ dysku: boot, rootA, rootB, rescue, data (data poza obrazem rootfs)" bash -c "f='$OTA/wic/rpi5-ota-ab.wks.in'; for l in boot rootA rootB rescue data; do grep -q -- \"--label \$l\" \$f || exit 1; done"
  vf_check S06-H7 "U-Boot: bootlimit + saveenv PRZED startem + watchdog (wdt start)" bash -c "b='$OTA/recipes-bsp/u-boot/rpi-u-boot-scr/boot.cmd.in'; grep -q bootlimit \$b && grep -q saveenv \$b && grep -q 'wdt start' \$b"
  vf_check S06-H8 "sw-description wymaga podpisu i sprawdza licznik anty-rollback" bash -c "grep -rqi 'ota-check-rollback' '$OTA/recipes-ota' && grep -rqi 'sha256' '$OTA/recipes-ota'"
  if have shellcheck; then vf_check S06-H9 "shellcheck narzędzi OTA" shellcheck -S warning "$FILES/ota-apply" "$FILES/ota-check-rollback" "$FILES/ota-confirm" "$FILES/ota-counter"; else vf_skip S06-H9 "brak shellcheck"; fi
  vf_check S06-H10 "notatka 06: model zagrożeń (3 zdania), alternatywy (SWUpdate vs Mender), anti-rollback" bash -c "grep -qi 'threat' '$NOTE' && grep -qi 'mender' '$NOTE' && grep -qi 'rollback' '$NOTE'"
  vf_manual S06-H11 "demo: pokaż model + test-signing na żywo i opisz granicę (SWUpdate/U-Boot/power-loss testujesz na VM i RPi5)" "evidence/stage-06/"
  ;;
vm|rpi5)
  L=$([[ $VF_LEVEL == vm ]] && echo V || echo R)
  vf_section "Urządzenie ($VF_LEVEL): stan A/B, narzędzia, klucze (tylko odczyt)"
  vf_check "S06-${L}1" "swupdate i narzędzia ota-* zainstalowane" bash -c 'command -v swupdate && command -v ota-apply && command -v ota-confirm && command -v ota-counter'
  vf_check "S06-${L}2" "układ partycji: boot, rootA, rootB, rescue, data" bash -c 'for l in boot rootA rootB rescue data; do test -e /dev/disk/by-label/$l || { echo "brak $l"; exit 1; }; done'
  vf_show  "S06-${L}3" "zmienne U-Boot: active/bootcount/bootlimit/upgrade_available" bash -c "fw_printenv active bootcount bootlimit upgrade_available 2>&1"
  vf_check "S06-${L}4" "klucz publiczny do weryfikacji artefaktów obecny na urządzeniu" bash -c 'ls /etc/swupdate/*.crt /etc/swupdate/*.pem >/dev/null 2>&1'
  vf_check "S06-${L}5" "watchdog: /dev/watchdog + RuntimeWatchdogSec w systemd" bash -c 'test -e /dev/watchdog && grep -rq RuntimeWatchdogSec /etc/systemd/system.conf.d /usr/lib/systemd/system.conf.d 2>/dev/null'
  vf_check "S06-${L}6" "ota-confirm.service włączony (potwierdza udany start)" systemctl is-enabled --quiet ota-confirm.service
  vf_check "S06-${L}7" "dane provisioningu na osobnej partycji /data (przeżywają zamianę rootfs)" bash -c "findmnt -no SOURCE /data | grep -q . && [[ \$(findmnt -no SOURCE /data) != \$(findmnt -no SOURCE /) ]]"
  if [[ $VF_LEVEL == rpi5 ]] && tpm_present; then
    vf_show  S06-R8 "licznik anty-rollback w TPM NV (ota-counter read)" ota-counter read
    vf_warn  S06-R9 "licznik DA (lockout) = 0: twarde odcięcia zasilania go podbijają - sprawdzaj PRZED i PO testach power-loss" tpm_lockout_zero
  else vf_skip "S06-${L}8" "licznik NV: sprawdzany na RPi5 (w QEMU opcjonalnie z swtpm)"; fi
  vf_section "Scenariusze (automat negatywów: ota-scenarios.sh)"
  vf_manual "S06-${L}10" "bash verification/stage-06/ota-scenarios.sh negatives good.swu unsigned.swu tampered.swu wrongkey.swu  -> każdy zły: odrzucony, slot nietknięty" "evidence/stage-06/negatives-*.log"
  vf_manual "S06-${L}11" "bash verification/stage-06/ota-scenarios.sh positive good.swu -> reboot -> ota-confirm; potwierdź zmianę slotu" "evidence/stage-06/positive-*.log"
  if [[ $VF_LEVEL == vm ]]; then
    vf_manual S06-V12 "power-loss w QEMU: w trakcie ota-apply wykonaj 'kill -9' procesu qemu (dysk = overlay qcow2); start ponownie -> stary slot (bootcount+rollback)" "evidence/stage-06/powerloss-qemu.log"
  else
    vf_manual S06-R12 "NIE odcinaj zasilania w trakcie zapisu (ryzyko uszkodzenia karty) - power-loss dowodzi S06-V12 (QEMU). Na RPi5: symulacja nieudanego startu jak w S06-R13, potem licznik DA TPM" "evidence/stage-06/powerloss-rpi5.log"
  fi
  vf_manual "S06-${L}13" "rollback bootcount: zainstaluj poprawnie podpisany artefakt z celowo zepsutym userlandem (nie wołający ota-confirm) -> po 3 próbach wraca stary slot" "evidence/stage-06/rollback-*.log"
  vf_manual "S06-${L}14" "anti-rollback: artefakt z niższym licznikiem niż 'ota-counter read' -> odmowa w logu swupdate" "evidence/stage-06/antirollback.log"
  vf_manual "S06-${L}15" "znacznik w /data/provisioning.marker istnieje przed i po update" "evidence/stage-06/provisioning-survives.log"
  ;;
esac
vf_end
