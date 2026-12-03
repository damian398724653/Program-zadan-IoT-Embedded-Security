#!/usr/bin/env bash
# Uruchamia kolejne etapy jednym poleceniem, na końcu pokazuje stan i raz proponuje zgranie dowodów.
#   bash github-pages/verification/run-all.sh [host|vm|rpi5] [--guided] [--no-export] [etapy...]
#   na urządzeniu: lab-verify all [--guided] [etapy...]
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/.." && pwd)"
# w repo: github-pages/verification -> katalog główny repo dwa poziomy wyżej
[[ $(basename "$ROOT") == github-pages ]] && ROOT="$(dirname "$ROOT")"
# skrypt etapu: na urządzeniu i dla etapów jeszcze nieprzeniesionych $HERE/stage-NN/verify.sh, w repo zadanie-NN/weryfikacja/verify.sh
vpath() { if [[ -r $HERE/stage-$1/verify.sh ]]; then echo "$HERE/stage-$1/verify.sh"; else echo "$ROOT/zadanie-$1/weryfikacja/verify.sh"; fi; }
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
  for n in 01 02 03 04 05 06 07; do [[ -r $(vpath "$n") ]] && stages+=("$n"); done
fi
echo "Poziom: ${level^^} · etapy: ${stages[*]} ${guided[*]}"
worst=0
for n in "${stages[@]}"; do
  [[ -r $(vpath "$n") ]] || { echo "brak etapu $n"; continue; }
  printf '\n━━━━━━━━━━━━━━━━━━━━ ETAP %s ━━━━━━━━━━━━━━━━━━━━\n' "$n"
  bash "$(vpath "$n")" "$level" "${guided[@]}" --no-export || worst=1
done
echo
bash "$HERE/status.sh"
(( noexp )) || vf_export ""
exit $worst
