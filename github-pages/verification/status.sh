#!/usr/bin/env bash
# Stan kryteriów ze wszystkich dotychczasowych przebiegów (pliki CRITERIA-<poziom>.md) + "co dalej".
#   lab-verify status   (na urządzeniu)      bash github-pages/verification/status.sh   (w repo)
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/.." && pwd)"
# w repo: github-pages/verification -> katalog główny repo dwa poziomy wyżej
[[ $(basename "$ROOT") == github-pages ]] && ROOT="$(dirname "$ROOT")"
EV="${VF_EVIDENCE_DIR:-}"
if [[ -z $EV ]]; then
  if [[ -d /data/evidence ]]; then EV=/data/evidence
  elif [[ -d /var/tmp/evidence ]]; then EV=/var/tmp/evidence; fi
fi
# na urządzeniu: $EV/stage-NN, w repo: zadanie-NN/dowody
evd() { if [[ -n $EV ]]; then echo "$EV/stage-$1"; elif [[ -d $ROOT/zadanie-$1 ]]; then echo "$ROOT/zadanie-$1/dowody"; else echo "$ROOT/github-pages/evidence/stage-$1"; fi; }
if [[ -t 1 ]]; then b=$'\e[1m'; d=$'\e[2m'; o=$'\e[0m'; else b=""; d=""; o=""; fi
if command -v lab-verify >/dev/null 2>&1; then run() { echo "lab-verify $((10#$1)) --guided"; }
else run() { if [[ -d $ROOT/zadanie-$1 ]]; then echo "bash zadanie-$1/weryfikacja/verify.sh $2 --guided"; else echo "bash github-pages/verification/stage-$1/verify.sh $2 --guided"; fi; }; fi

printf '%sStan weryfikacji%s  (dowody: %s)\n\n' "$b" "$o" "${EV:-zadanie-NN/dowody, github-pages/evidence/stage-NN}"
printf '%-6s %-6s %-8s %-8s %-8s %s\n' ETAP POZIOM "PASS" "RĘCZNE" "FAIL" "OSTATNI PRZEBIEG"
next=()
for n in 01 02 03 04 05 06 07; do
  shown=0
  for lv in host vm rpi5; do
    f="$(evd "$n")/CRITERIA-$lv.md"; [[ -r $f ]] || continue
    ok=0; op=0; bad=0; hint=""
    while IFS='|' read -r _ crit verdict checks _; do
      case "$verdict" in
        *"[FAIL]"*) ((bad+=1)); hint+="    [FAIL] ${crit// \*\*/ }"$'\n' ;;
        *"[RĘCZNE]"*) ((op+=1)); m="$(grep -oE 'S0[0-9]-[HVR][0-9]+ (MANUAL|WARN)' <<<"$checks" | awk '{print $1}' | tr '\n' ' ')"; hint+="    [RĘCZNE] ${crit//\*\*/} -> ${m:-ostrzeżenia}"$'\n' ;;
        *"[PASS]"*) ((ok+=1)) ;;
      esac
    done < <(grep -E '^\| \*\*C' "$f")
    printf '%-6s %-6s %-8s %-8s %-8s %s\n' "$n" "$(tr a-z A-Z <<<"$lv")" "$ok" "$op" "$bad" "$(date -r "$f" '+%F %H:%M')"
    shown=1
    [[ -n $hint ]] && next+=("Etap $n · $(tr a-z A-Z <<<"$lv"):"$'\n'"$hint    -> $(run "$n" "$lv")")
  done
  (( shown )) || printf '%s%-6s %s%s\n' "$d" "$n" "brak przebiegu" "$o"
done
if (( ${#next[@]} )); then
  printf '\n%sCo dalej%s\n' "$b" "$o"
  for x in "${next[@]}"; do printf '%s\n' "$x"; done
fi
printf '\n%s(kryterium jest zaliczone, gdy komplet poziomów z planu testów jest na PASS, a kroki ręczne mają zapisane dowody)%s\n' "$d" "$o"
