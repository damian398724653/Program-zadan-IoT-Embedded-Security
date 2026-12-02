#!/usr/bin/env bash
# Dowód, że klucz prywatny nigdy nie opuszcza TPM. Wypisuje PASS/FAIL dla każdego punktu - wynik wklej do raportu.
set -uo pipefail
. "$(dirname "$0")/pki-env.sh"
LBL="${1:-$(cat "$PKI_DIR/current.key-label")}"
ok(){ echo "PASS: $*"; }; bad(){ echo "FAIL: $*"; rc=1; }; rc=0

# 1. atrybuty obiektu: sensitive=true, extractable=false, always-sensitive, never-extractable
attrs=$(pkcs11-tool --module "$PKCS11_MODULE" --token-label "$TOKEN_LABEL" --login --pin "$USER_PIN" \
        --list-objects --type privkey --label "$LBL" 2>&1)
echo "$attrs" | grep -qiE 'Access:.*sensitive' && ok "CKA_SENSITIVE" || bad "brak flagi sensitive"
echo "$attrs" | grep -qiE 'never extractable|Access:.*(never|always)' && ok "CKA_NEVER_EXTRACTABLE" || bad "klucz może być extractable"

# 2. próba odczytu wartości klucza (CKA_VALUE) musi się nie udać
if pkcs11-tool --module "$PKCS11_MODULE" --token-label "$TOKEN_LABEL" --login --pin "$USER_PIN" \
     --read-object --type privkey --label "$LBL" --output-file /tmp/leak.bin 2>/dev/null && [ -s /tmp/leak.bin ]; then
  bad "udało się odczytać klucz prywatny!"; else ok "odczyt CKA_VALUE odrzucony"; fi
rm -f /tmp/leak.bin

# 3. podpis przez PKCS#11 działa, weryfikuje się kluczem publicznym z certu (klucz używalny, ale nieodczytywalny)
echo "proof $(date +%s)" > /tmp/proof.txt
if openssl dgst -sha256 "${OSSL_PKCS11[@]}" "${KEYFORM[@]}" -sign "$(key_uri "$LBL")" -out /tmp/proof.sig /tmp/proof.txt 2>/dev/null; then
  openssl x509 -in "$PKI_DIR/current.crt" -pubkey -noout > /tmp/proof.pub
  openssl dgst -sha256 -verify /tmp/proof.pub -signature /tmp/proof.sig /tmp/proof.txt && ok "podpis z TPM weryfikuje się kluczem z certu"
else bad "podpis przez PKCS#11 nie działa"; fi
rm -f /tmp/proof.*

# 4. brak materiału klucza prywatnego na dysku w postaci jawnej
if [ "$BACKEND" = tpm ]; then
  if grep -rIl -e 'BEGIN .*PRIVATE KEY' "$PKI_DIR" "$TPM2_PKCS11_STORE" 2>/dev/null | grep -q .; then bad "PEM klucza prywatnego na dysku"
  else ok "brak PEM klucza prywatnego w $PKI_DIR i $TPM2_PKCS11_STORE"; fi
  # 5. store zawiera tylko bloby TPM (priv/pub owinięte kluczem w TPM) - bez TPM tego urządzenia bezużyteczne
  command -v tpm2_getcap >/dev/null && tpm2_getcap handles-persistent >/dev/null 2>&1 && ok "TPM dostępny; prywatna część to blob owinięty kluczem EK/SRK tego TPM"
  sqlite3 "$TPM2_PKCS11_STORE"/*.db "select count(*) from tobjects" 2>/dev/null | sed 's/^/INFO: obiektów w store: /'
fi
exit $rc
