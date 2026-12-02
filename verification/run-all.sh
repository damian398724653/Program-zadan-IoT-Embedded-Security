#!/usr/bin/env bash
# Uruchamia kolejne etapy jednym poleceniem, na końcu pokazuje stan i raz proponuje zgranie dowodów.
#   bash verification/run-all.sh [host|vm|rpi5] [--guided] [--no-export] [etapy...]
#   na urządzeniu: lab-verify all [--guided] [etapy...]
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib.sh
source "$HERE/lib.sh"
level=""; guided=(); noexp=0; stages=()
for a in "$@"; do
  case "$a" in
    host|vm|rpi5) level="$a" ;;
    --guided|-g) guided=(--guided) ;;
    --no-export) noexp=1 ;;
    [1-7]|0[1-7]) stages+=("$(printf '%02d' "$((10#$a))")") ;;
    *) echo "nieznany argument: $a"; exit 2 ;;
  esac
done
[[ -n $level ]] || level="$(vf_detect_level)"
if (( ${#stages[@]} == 0 )); then
  for d in "$HERE"/stage-*/; do stages+=("$(basename "$d" | sed 's/stage-//')"); done
fi
echo "Poziom: ${level^^} · etapy: ${stages[*]} ${guided[*]}"
worst=0
for n in "${stages[@]}"; do
  [[ -x $HERE/stage-$n/verify.sh || -r $HERE/stage-$n/verify.sh ]] || { echo "brak etapu $n"; continue; }
  printf '\n━━━━━━━━━━━━━━━━━━━━ ETAP %s ━━━━━━━━━━━━━━━━━━━━\n' "$n"
  bash "$HERE/stage-$n/verify.sh" "$level" "${guided[@]}" --no-export || worst=1
done
echo
bash "$HERE/status.sh"
(( noexp )) || vf_export ""
exit $worst
