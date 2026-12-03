#!/usr/bin/env bash
# Prosty strażnik: blokuje commit/CI, gdy w repo są klucze prywatne, tokeny SoftHSM lub zaszyte PIN-y.
# Użycie: scripts/check-secrets.sh [katalog]   (kod wyjścia 1 = znaleziono problem)
set -uo pipefail
ROOT="${1:-.}"; rc=0
excl=(--exclude-dir=.git --exclude-dir=.venv --exclude-dir=site --exclude=check-secrets.sh --exclude=prove-key-in-tpm.sh)
if grep -rIn "${excl[@]}" -E -e '-----BEGIN ([A-Z ]+ )?PRIVATE KEY-----' "$ROOT"; then echo "BŁĄD: klucz prywatny w repo"; rc=1; fi
if grep -rIn "${excl[@]}" -E -e '(ghp|gho|github_pat)_[A-Za-z0-9_]{20,}' -e 'AKIA[0-9A-Z]{16}' -e 'xox[baprs]-[A-Za-z0-9-]{10,}' "$ROOT"; then echo "BŁĄD: token w repo"; rc=1; fi
if grep -rIn "${excl[@]}" -E -e "pin-value=[A-Za-z0-9]{4,}" -e '(USER_PIN|SO_PIN)=["'\'']?[0-9A-Za-z]{4,}' "$ROOT" | grep -vE 'pin-value=\$|PIN=\$|PIN="\$|PIN:-' ; then echo "BŁĄD: zaszyty PIN"; rc=1; fi
bad=$(find "$ROOT" -not -path '*/.git/*' -not -path '*/.venv/*' \( -name '*.key' -o -name '*.p12' -o -name '*.pfx' -o -name 'user-pin' -o -name 'softhsm2.conf' -o -path '*/tokens/*' -o -name '*.wic' -o -name '*.wic.bz2' -o -name '*.img' \) -type f 2>/dev/null)
[ -n "$bad" ] && { echo "$bad"; echo "BŁĄD: plik klucza/obrazu w repo"; rc=1; }
[ $rc -eq 0 ] && echo "check-secrets: OK"
exit $rc
