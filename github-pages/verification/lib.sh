#!/usr/bin/env bash
# shellcheck shell=bash
# Wspólna biblioteka procedur weryfikacyjnych (etapy 01-07).
#
# Model wyniku (jedna konwencja dla wszystkich etapów):
#   PASS    automatyczna kontrola przeszła
#   FAIL    automatyczna kontrola nie przeszła            -> kod wyjścia != 0
#   WARN    wynik niejednoznaczny / ograniczenie znane    -> NIE zalicza kryterium samo z siebie
#   MANUAL  krok wymaga człowieka (demo, zrzut, fizyczna akcja) -> etap nie jest zamknięty, dopóki go nie wykonasz
#   SKIP    kontrola nie dotyczy tego poziomu / brak narzędzia
#
# ID kontroli mają postać S<etap>-<poziom><nr> (np. S05-H3), poziomy: H = HOST, V = VM/QEMU, R = RPi5.
# Te same ID występują na stronach github-pages/docs/verification/stage-NN.md.
#
# Użycie w skrypcie etapu:
#   source "$(dirname "$0")/../../github-pages/verification/lib.sh"   (skrypt etapu leży w zadanie-NN/weryfikacja/)
#   vf_begin 05 "$@"            # parsuje: [host|vm|rpi5] [--no-log]
#   vf_section "..." ; vf_check S05-H1 "opis" cmd args... ; vf_end

VF_GUIDED=0; VF_NO_EXPORT=0
VF_PASS=0; VF_FAIL=0; VF_WARN=0; VF_MANUAL=0; VF_SKIP=0
VF_MANUAL_LIST=()
declare -A VF_RES=()
VF_CRIT=()
VF_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# w repo lib.sh leży w github-pages/verification/, a foldery zadań w katalogu głównym (na urządzeniu: /usr/share/embedded-lab)
[[ $(basename "$VF_ROOT") == github-pages ]] && VF_ROOT="$(dirname "$VF_ROOT")"
# katalog dowodów etapu: na urządzeniu (VF_EVIDENCE_DIR ustawia lab-verify) $VF_EVIDENCE_DIR/stage-NN, w repo zadanie-NN/dowody
# (etapy jeszcze nieprzeniesione do zadanie-NN/ mają dowody w github-pages/evidence/stage-NN)
vf_evdir() {
  if [[ -n ${VF_EVIDENCE_DIR:-} ]]; then echo "$VF_EVIDENCE_DIR/stage-$1"
  elif [[ -d $VF_ROOT/zadanie-$1 ]]; then echo "$VF_ROOT/zadanie-$1/dowody"
  else echo "$VF_ROOT/github-pages/evidence/stage-$1"; fi
}

if [[ -t 1 ]]; then
  _c_ok=$'\e[32m'; _c_bad=$'\e[31m'; _c_warn=$'\e[33m'; _c_man=$'\e[36m'; _c_dim=$'\e[2m'; _c_off=$'\e[0m'; _c_b=$'\e[1m'
else _c_ok=""; _c_bad=""; _c_warn=""; _c_man=""; _c_dim=""; _c_off=""; _c_b=""; fi

vf_detect_level() {
  if [[ -r /proc/device-tree/model ]] && tr -d '\000' </proc/device-tree/model 2>/dev/null | grep -qi 'Raspberry Pi 5'; then echo rpi5
  elif grep -qs hypervisor /proc/cpuinfo || [[ "$(systemd-detect-virt 2>/dev/null)" =~ ^(kvm|qemu|oracle|vmware|microsoft|xen)$ ]]; then echo vm
  else echo host; fi
}

# vf_begin <etap> [host|vm|rpi5] [--no-log]
vf_begin() {
  VF_STAGE="$1"; shift
  VF_LEVEL=""; VF_LOG=1
  local a
  for a in "$@"; do
    case "$a" in
      host|vm|rpi5) VF_LEVEL="$a" ;;
      --no-log) VF_LOG=0 ;;
      --guided|-g) VF_GUIDED=1 ;;
      --no-export) VF_NO_EXPORT=1 ;;
      -h|--help) vf_usage; exit 0 ;;
      *) VF_ARGS+=("$a") ;;
    esac
  done
  VF_DETECTED="$(vf_detect_level)"
  [[ -n "$VF_LEVEL" ]] || VF_LEVEL="$VF_DETECTED"
  VF_STARTED="$(date -u +%FT%TZ)"
  if [[ "$VF_LOG" == 1 ]]; then
    local dir; dir="$(vf_evdir "$VF_STAGE")"; mkdir -p "$dir"
    VF_LOGFILE="$dir/verify-$VF_LEVEL-$(date -u +%Y%m%d-%H%M%S).log"
    umask 077
    exec > >(tee "$VF_LOGFILE") 2>&1
  fi
  printf '%sSTAGE %s · poziom: %s%s\n' "$_c_b" "$VF_STAGE" "$(echo "$VF_LEVEL" | tr a-z A-Z)" "$_c_off"
  printf 'Data (UTC): %s\n' "$VF_STARTED"
  if [[ "$VF_LEVEL" != "$VF_DETECTED" ]]; then
    printf '%sUWAGA: wymuszono poziom %s, a to środowisko wygląda na %s. Wynik NIE jest dowodem dla poziomu %s.%s\n' \
      "$_c_warn" "$(echo "$VF_LEVEL" | tr a-z A-Z)" "$(echo "$VF_DETECTED" | tr a-z A-Z)" "$(echo "$VF_LEVEL" | tr a-z A-Z)" "$_c_off"
  fi
  printf '%sPrzejrzyj log przed commitem (adresy IP, nazwy hostów).%s\n' "$_c_dim" "$_c_off"
}
VF_ARGS=()

vf_usage() {
  cat <<U
Użycie: $0 [host|vm|rpi5] [--guided] [--no-export] [--no-log]
  --guided     tryb prowadzony: kroki ręczne wykonuje skrypt, pytając o decyzje i dane (bezpiecznie, z potwierdzeniem t/N)
  --no-export  nie proponuj zgrania dowodów na PC po zakończeniu
  host   maszyna prowadząca (Ubuntu 24.04): testy statyczne, hostowe, zdalne
  vm     wewnątrz VM / QEMU (Gentoo VM albo obraz Yocto ARM64)
  rpi5   fizyczne Raspberry Pi 5
Bez argumentu poziom jest wykrywany automatycznie. Log: zadanie-NN/dowody/verify-<poziom>-<czas>.log
U
}

vf_section() { printf '\n%s== %s ==%s\n' "$_c_b" "$*" "$_c_off"; }
vf_info()    { printf '   %s%s%s\n' "$_c_dim" "$*" "$_c_off"; }

_vf_line() { # kolor etykieta id opis
  VF_RES["$3"]="$2"
  printf '%s%-6s%s %-8s %s\n' "$1" "$2" "$_c_off" "$3" "$4"
}

# vf_check ID "opis" cmd... — PASS gdy kod 0; na FAIL pokazuje ostatnie linie wyjścia
vf_check() {
  local id="$1" desc="$2"; shift 2
  local out rc
  out="$("$@" 2>&1)"; rc=$?
  if (( rc == 0 )); then _vf_line "$_c_ok" PASS "$id" "$desc"; ((VF_PASS+=1))
  else _vf_line "$_c_bad" FAIL "$id" "$desc"; ((VF_FAIL+=1)); [[ -n "$out" ]] && printf '%s\n' "$out" | tail -5 | sed 's/^/           | /'; fi
  return 0
}

# vf_warn ID "opis" cmd... — PASS gdy kod 0, w przeciwnym razie WARN (nie fail)
vf_warn() {
  local id="$1" desc="$2"; shift 2
  local out rc
  out="$("$@" 2>&1)"; rc=$?
  if (( rc == 0 )); then _vf_line "$_c_ok" PASS "$id" "$desc"; ((VF_PASS+=1))
  else _vf_line "$_c_warn" WARN "$id" "$desc"; ((VF_WARN+=1)); [[ -n "$out" ]] && printf '%s\n' "$out" | tail -3 | sed 's/^/           | /'; fi
  return 0
}

# vf_show ID "opis" cmd... — uruchamia komendę, WYPISUJE wynik (to jest dowód), PASS gdy kod 0
vf_show() {
  local id="$1" desc="$2"; shift 2
  local out rc
  out="$("$@" 2>&1)"; rc=$?
  if (( rc == 0 )); then _vf_line "$_c_ok" PASS "$id" "$desc"; ((VF_PASS+=1))
  else _vf_line "$_c_bad" FAIL "$id" "$desc"; ((VF_FAIL+=1)); fi
  [[ -n "$out" ]] && printf '%s\n' "$out" | head -40 | sed 's/^/           | /'
  return 0
}

# ---- tryb prowadzony (--guided) ----
# Dla kroku MANUAL o ID S05-R14 biblioteka szuka funkcji guided_S05_R14, a potem guided_S05_x14.
# Funkcja zwraca: 0 = PASS, 1 = FAIL, 2 = pominięto (krok zostaje MANUAL).
vf_confirm() { local a; read -r -p "   $1 [t/N] " a || return 1; [[ $a =~ ^[tTyY]$ ]]; }
vf_ask() { # zmienna "pytanie" [domyślna]
  local __v="$1" __q="$2" __d="${3:-}" __a
  read -r -p "   $__q${__d:+ [$__d]}: " __a || __a=""
  printf -v "$__v" '%s' "${__a:-$__d}"
}
vf_ask_secret() { local __a; read -r -s -p "   $2: " __a; echo; printf -v "$1" '%s' "$__a"; }
vf_evfile() { local f; f="$(vf_evdir "$VF_STAGE")/$1"; mkdir -p "$(dirname "$f")"; echo "$f"; }
# vf_run_log plik-dowodu komenda... — uruchamia, pokazuje wynik i zapisuje go jako dowód; zwraca kod komendy
vf_run_log() {
  local f; f="$(vf_evfile "$1")"; shift
  { echo "# $(date -u +%FT%TZ)  $*"; } > "$f"
  "$@" 2>&1 | tee -a "$f"
  return "${PIPESTATUS[0]}"
}
_vf_guided_fn() { # ID -> nazwa funkcji lub nic
  local id="$1" stg="${1%%-*}" suf="${1#*-}" fn
  for fn in "guided_${stg}_${suf}" "guided_${stg}_x${suf#?}"; do
    if declare -F "$fn" >/dev/null; then echo "$fn"; return 0; fi
  done
  return 1
}

vf_manual() { # ID "co zrobić" ["jaki dowód zapisać"]
  if (( VF_GUIDED )) && [[ -t 0 ]]; then
    local fn rc
    if fn="$(_vf_guided_fn "$1")"; then
      printf '\n%s%-6s%s %-8s %s\n' "$_c_man" GUIDED "$_c_off" "$1" "$2"
      "$fn"; rc=$?
      case $rc in
        0) _vf_line "$_c_ok" PASS "$1" "(tryb prowadzony) $2"; ((VF_PASS+=1)); return 0 ;;
        1) _vf_line "$_c_bad" FAIL "$1" "(tryb prowadzony) $2"; ((VF_FAIL+=1)); return 0 ;;
      esac
    fi
  fi
  _vf_line "$_c_man" MANUAL "$1" "$2"
  [[ -n "${3:-}" ]] && printf '           %s-> dowód: %s%s\n' "$_c_dim" "$3" "$_c_off"
  VF_MANUAL_LIST+=("$1 $2"); ((VF_MANUAL+=1))
}

vf_skip() { _vf_line "$_c_dim" SKIP "$1" "$2"; ((VF_SKIP+=1)); }
vf_na()   { printf '%sPoziom %s nie dotyczy etapu %s: %s%s\n' "$_c_dim" "$(echo "$VF_LEVEL" | tr a-z A-Z)" "$VF_STAGE" "$*" "$_c_off"; exit 0; }

have() { command -v "$1" >/dev/null 2>&1; }
# vf_need cmd... — SKIP całej kontroli, gdy brak narzędzia; użycie: vf_need virsh || return
vf_need() { local c; for c in "$@"; do have "$c" || return 1; done; }

# ---- kryteria programu -> dowody ----
# vf_criterion <C#> "treść kryterium" "ID kontroli (spacja; dopuszczalne S04-V*)" "pliki dowodowe (wzorce, spacja)"
vf_criterion() { VF_CRIT+=("$1|$2|$3|$4"); }
vf_write_criteria() {
  (( ${#VF_CRIT[@]} )) || return 0
  local dir; dir="$(vf_evdir "$VF_STAGE")"; mkdir -p "$dir"
  local out="$dir/CRITERIA-$VF_LEVEL.md" row cid text ids globs pat k st verdict n_fail n_pass n_open det g f
  {
    printf '# Etap %s · poziom %s · dowody wg kryteriów\n\n' "$VF_STAGE" "$(echo "$VF_LEVEL" | tr a-z A-Z)"
    printf 'Wygenerowano: %s. Log przebiegu: %s\n\n' "$(date -u +%FT%TZ)" "$(basename "${VF_LOGFILE:-brak}")"
    printf '| Kryterium | Stan (ten poziom) | Kontrole | Pliki dowodowe |\n|---|---|---|---|\n'
    for row in "${VF_CRIT[@]}"; do
      IFS='|' read -r cid text ids globs <<<"$row"
      n_fail=0; n_pass=0; n_open=0; det=""
      for pat in $ids; do
        for k in "${!VF_RES[@]}"; do
          # shellcheck disable=SC2053
          [[ $k == $pat ]] || continue
          st="${VF_RES[$k]}"; det+="$k $st; "
          case "$st" in PASS) ((n_pass+=1)) ;; FAIL) ((n_fail+=1)) ;; SKIP) ;; *) ((n_open+=1)) ;; esac
        done
      done
      if (( n_fail )); then verdict="[FAIL]"
      elif (( n_pass + n_open == 0 )); then verdict="— (nie dotyczy tego poziomu)"
      elif (( n_open )); then verdict="[RĘCZNE] kroki ręczne / ostrzeżenia"
      else verdict="[PASS] automaty"; fi
      f=""
      for g in $globs "verify-$VF_LEVEL-*.log"; do
        for k in "$dir"/$g; do [[ -e $k ]] && f+="$(basename "$k"), "; done
      done
      printf '| **%s** %s | %s | %s | %s |\n' "$cid" "$text" "$verdict" "${det%; }" "${f%, }"
    done
    printf '\nUwaga: PASS dotyczy tylko kontroli uruchomionych na tym poziomie. Kryterium jest zaliczone, gdy komplet poziomów z planu testów jest na PASS, a kroki ręczne mają zapisane dowody.\n'
  } > "$out"
  vf_info "dowody wg kryteriów: ${out#"$VF_ROOT"/}"
}
# vf_prefill ZMIENNA "pytanie" — w trybie prowadzonym dopytuje o brakującą daną (np. adres SSH) i eksportuje ją
vf_prefill() {
  local var="$1" q="$2" v
  (( VF_GUIDED )) && [[ -t 0 ]] && [[ -z "${!var:-}" ]] || return 0
  vf_ask v "$q (Enter = pomiń)"
  [[ -n $v ]] && export "$var=$v"
  return 0
}

# ---- (Dla Developerów) zgranie dowodów na PC przez scp ----
# vf_export [etap]   bez argumentu: cały katalog dowodów; z numerem etapu: tylko stage-NN
vf_export() {
  local only="${1:-}" what dest dir
  [[ -t 0 ]] || return 0
  have scp || { vf_info "brak scp w systemie - zgraj ręcznie (patrz github-pages/docs/verification)"; return 0; }
  if [[ -n $only ]]; then what="$(vf_evdir "$only")"; else what="${VF_EVIDENCE_DIR:-$VF_ROOT}"; fi
  [[ -d $what ]] || { vf_info "brak katalogu dowodów: $what"; return 0; }
  printf '\n%s(Dla Developerów)%s Zgrać dowody z %s na PC przez scp?\n' "$_c_b" "$_c_off" "$what"
  vf_confirm "Zgrać teraz?" || { echo "   pominięto (zgrasz później: lab-verify --export)"; return 0; }
  vf_ask dest "Adres PC (użytkownik@ip, np. jan@192.168.50.10)"
  [[ -n $dest ]] || { echo "   anulowano (brak adresu)"; return 0; }
  vf_ask dir "Katalog docelowy na PC (ścieżka względem katalogu domowego albo bezwzględna)" "evidence-rpi5"
  printf '   Wyślę: %s  ->  %s:%s/\n' "$what" "$dest" "$dir"
  vf_confirm "Potwierdzasz?" || { echo "   anulowano"; return 0; }
  local o=(-o ControlMaster=auto -o "ControlPath=/tmp/lab-scp-%C" -o ControlPersist=60 -o StrictHostKeyChecking=accept-new)
  if ssh "${o[@]}" "$dest" "mkdir -p '$dir'" && scp "${o[@]}" -r "$what" "$dest:$dir/"; then
    printf '%s   OK: dowody są na PC w ~/%s (plik CRITERIA-*.md opisuje, który dowód należy do którego kryterium; przejrzyj logi pod kątem IP/hostów/PIN-ów)%s\n' "$_c_ok" "$dir" "$_c_off"
  else printf '%s   BŁĄD zgrywania: PC musi mieć działający serwer SSH i być osiągalny z RPi5. Alternatywa: na PC scp -r <user>@<ip-rpi5>:<katalog-evidence> ./zadanie-NN/dowody/%s\n' "$_c_bad" "$_c_off"; fi
}

vf_end() {
  printf '\n%s== PODSUMOWANIE · etap %s · %s ==%s\n' "$_c_b" "$VF_STAGE" "$(echo "$VF_LEVEL" | tr a-z A-Z)" "$_c_off"
  printf 'PASS=%d  FAIL=%d  WARN=%d  MANUAL=%d  SKIP=%d\n' "$VF_PASS" "$VF_FAIL" "$VF_WARN" "$VF_MANUAL" "$VF_SKIP"
  if (( VF_MANUAL > 0 )); then
    printf '\nDo wykonania ręcznie (etap NIE jest zamknięty, dopóki nie zapiszesz dowodów):\n'
    local m; for m in "${VF_MANUAL_LIST[@]}"; do printf '  - %s\n' "$m"; done
  fi
  if (( VF_MANUAL > 0 && ! VF_GUIDED )); then
    printf '\n%sWskazówka: dodaj --guided - skrypt sam przeprowadzi kroki ręczne (pytania t/N, zapis dowodów).%s\n' "$_c_dim" "$_c_off"
  fi
  if (( VF_FAIL > 0 )); then printf '\n%sWYNIK: FAIL%s - napraw i powtórz.\n' "$_c_bad" "$_c_off"
  elif (( VF_MANUAL > 0 || VF_WARN > 0 )); then printf '\n%sWYNIK: AUTOMATY OK, ale są kroki ręczne/ostrzeżenia - to NIE jest zaliczenie etapu.%s\n' "$_c_warn" "$_c_off"
  else printf '\n%sWYNIK: PASS%s (automatyczne kontrole tego poziomu).\n' "$_c_ok" "$_c_off"; fi
  [[ -n "${VF_LOGFILE:-}" ]] && printf 'Log: %s\n' "${VF_LOGFILE#"$VF_ROOT"/}"
  sleep 0.2   # pozwól tee dopisać końcówkę logu
  local rc=0; (( VF_FAIL == 0 )) || rc=1
  [[ -n "${VF_LOGFILE:-}" ]] && vf_write_criteria
  [[ -n "${VF_LOGFILE:-}" ]] && vf_info "stan wszystkich etapów: $(command -v lab-verify >/dev/null 2>&1 && echo 'lab-verify status' || echo 'bash github-pages/verification/status.sh')"
  if [[ -n "${VF_LOGFILE:-}" ]] && (( ! VF_NO_EXPORT )); then vf_export "$VF_STAGE"; fi
  exit $rc
}
