#!/usr/bin/env bash
# (Dla Developerów) Zgrywa dowody z urządzenia na ten komputer przez scp.
#   scripts/pull-evidence.sh [ip-rpi5] [użytkownik]     (domyślnie root)
# Pyta o potwierdzenie (t/N), zgrywa /data/evidence i /var/tmp/evidence do ./evidence-rpi5/,
# a następnie proponuje skopiowanie do evidence/ w repozytorium.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ip="${1:-}"; user="${2:-root}"
[[ -n $ip ]] || read -r -p "Adres IP urządzenia: " ip
[[ -n $ip ]] || { echo "brak adresu"; exit 1; }
tmp="${PULL_DIR:-$HOME/evidence-rpi5}"
read -r -p "Zgrać dowody z ${user}@${ip}:/data/evidence do ${tmp}? [t/N] " a
[[ $a =~ ^[tTyY]$ ]] || { echo "anulowano"; exit 0; }
mkdir -p "$tmp"
scp -r "${user}@${ip}:/data/evidence/." "$tmp/" || { echo "BŁĄD scp (sprawdź adres, SSH, czy /data jest odblokowane)"; exit 1; }
scp -r "${user}@${ip}:/var/tmp/evidence/." "$tmp/" 2>/dev/null || true
echo; ls -R "$tmp" | head -40
echo
read -r -p "Skopiować stage-* do ${ROOT}/evidence/ ? [t/N] " b
if [[ $b =~ ^[tTyY]$ ]]; then
  cp -rv "$tmp"/stage-* "$ROOT/evidence/"
  echo
  echo "Przejrzyj logi przed commitem (IP, hosty, PIN-y):"
  echo "  grep -rnEi '192\\.168\\.|pin|password|secret' evidence/stage-0* | grep -v README"
  echo "Uwaga: verify-*.log są w .gitignore; dodaj wybrane: git add -f evidence/stage-NN/verify-*.log"
fi
