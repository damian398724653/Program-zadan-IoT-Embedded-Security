#!/usr/bin/env bash
# Etap 06 - scenariusze OTA na urządzeniu (VM/RPi5). Dowód zapisuje się w evidence/stage-06/.
#   negatives <good.swu> <unsigned.swu> <tampered.swu> <wrongkey.swu>   - każdy zły artefakt ma być ODRZUCONY, slot nietknięty
#   positive  <good.swu>                                                  - instaluje; po tym zrestartuj i uruchom: confirm
#   confirm                                                               - pokazuje stan po restarcie (slot, bootcount, upgrade_available)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; OUT="${VF_EVIDENCE_DIR:-$ROOT/evidence}/stage-06"; mkdir -p "$OUT"
[[ $EUID -eq 0 ]] || { echo "uruchom przez sudo"; exit 1; }
LOG="$OUT/${1:-run}-$(date -u +%Y%m%d-%H%M%S).log"; exec > >(tee "$LOG") 2>&1
env_state() { fw_printenv active bootcount upgrade_available 2>&1 | tr '\n' ' '; echo; }
inactive_label() { [[ "$(fw_printenv -n active 2>/dev/null)" == B ]] && echo rootA || echo rootB; }
slot_hash() { dd if="/dev/disk/by-label/$(inactive_label)" bs=1M count=128 2>/dev/null | sha256sum | cut -d' ' -f1; }
pass=0; fail=0; ok() { echo "PASS  $*"; pass=$((pass+1)); }; bad() { echo "FAIL  $*"; fail=$((fail+1)); }

case "${1:-}" in
negatives)
  shift; [[ $# -ge 4 ]] || { sed -n '2,6p' "$0"; exit 1; }
  names=(good unsigned tampered wrongkey); files=("$@")
  for i in 1 2 3; do f="${files[$i]}"; n="${names[$i]}"
    [[ -r $f ]] || { bad "brak pliku $f"; continue; }
    before_env="$(env_state)"; before_hash="$(slot_hash)"
    echo "--- $n: $f"; ota-apply "$f" >"$OUT/.last-$n.txt" 2>&1; rc=$?; tail -3 "$OUT/.last-$n.txt" | sed 's/^/    | /'
    after_env="$(env_state)"; after_hash="$(slot_hash)"
    [[ $rc -ne 0 ]] && ok "$n: odrzucony (rc=$rc)" || bad "$n: ZAAKCEPTOWANY (rc=0)!"
    [[ "$before_env" == "$after_env" ]] && ok "$n: zmienne U-Boot bez zmian" || bad "$n: zmieniono zmienne U-Boot: [$before_env] -> [$after_env]"
    [[ "$before_hash" == "$after_hash" ]] && ok "$n: nieaktywny slot nietknięty (sha256 pierwszych 128 MiB)" || bad "$n: nieaktywny slot ZMODYFIKOWANY"
  done
  echo "(plik 'good' służy tylko do potwierdzenia, że poprawny artefakt przechodzi: zrób to komendą 'positive')"
  ;;
positive)
  f="${2:?podaj good.swu}"; echo "stan przed: $(env_state)"
  ota-apply "$f" && ok "poprawny artefakt zainstalowany" || bad "poprawny artefakt ODRZUCONY"
  echo "stan po: $(env_state)"; echo "Zrestartuj (reboot). Po starcie: sudo $0 confirm"
  ;;
confirm)
  echo "stan: $(env_state)"; systemctl status ota-confirm.service --no-pager | head -8
  [[ "$(fw_printenv -n upgrade_available 2>/dev/null)" == 0 ]] && ok "upgrade_available=0 (zatwierdzone)" || bad "upgrade_available != 0 (niepotwierdzone / trwa próba)"
  ;;
*) sed -n '2,6p' "$0"; exit 1 ;;
esac
echo "PASS=$pass FAIL=$fail  log: ${LOG#"$ROOT"/}"; (( fail == 0 ))
