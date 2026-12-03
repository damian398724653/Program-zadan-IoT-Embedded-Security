#!/usr/bin/env bash
# Pierwsza rejestracja: generuje klucz W TPM (tpm2-pkcs11), robi CSR, podpisuje w CA.
#   enroll.sh              -> tworzy token+klucz (jeśli brak), CSR w $PKI_DIR/device.csr
#   CA_SIGN_CMD="ssh host /opt/ca/ca.sh sign /dev/stdin" enroll.sh   -> pełny automat
set -euo pipefail
. "$(dirname "$0")/pki-env.sh"
mkdir -p "$PKI_DIR"; chmod 700 "$PKI_DIR"
KEY_LABEL="${KEY_LABEL:-devkey-$(date +%Y%m%d%H%M%S)}"

if [ "$BACKEND" = tpm ]; then
  command -v tpm2_ptool >/dev/null || { echo "BRAK tpm2_ptool - doinstaluj pakiet tpm2-pkcs11-tools (+python3-pyyaml/cryptography/pyasn1-modules/tpm2-pytss)"; exit 1; }
  [ -n "$USER_PIN" ] || { USER_PIN=$(head -c12 /dev/urandom | base64 | tr -d '=+/'); (umask 077; echo "$USER_PIN" > "$PKI_DIR/user-pin"); SO_PIN=$USER_PIN; }
  mkdir -p "$TPM2_PKCS11_STORE"
  tpm2_ptool listtokens >/dev/null 2>&1 | grep -q . || true
  if ! tpm2_ptool listtokens 2>/dev/null | grep -q "label: $TOKEN_LABEL"; then
    tpm2_ptool init >/dev/null 2>&1 || tpm2_ptool init --path "$TPM2_PKCS11_STORE" >/dev/null
    tpm2_ptool addtoken --pid=1 --label="$TOKEN_LABEL" --sopin="$SO_PIN" --userpin="$USER_PIN" --path "$TPM2_PKCS11_STORE"
  fi
  # ECC P-256, klucz generowany WEWNĄTRZ TPM; prywatna część istnieje tylko jako blob owinięty kluczem TPM
  tpm2_ptool addkey --label="$TOKEN_LABEL" --userpin="$USER_PIN" --algorithm=ecc256 --key-label="$KEY_LABEL" --path "$TPM2_PKCS11_STORE"
else
  # softhsm: tylko do testów lokalnych (klucz tworzy test/local-test.sh)
  pkcs11-tool --module "$PKCS11_MODULE" --token-label "$TOKEN_LABEL" --login --pin "$USER_PIN" \
    --keypairgen --key-type EC:prime256v1 --label "$KEY_LABEL" --id "$(printf %08x "$(date +%s)")" >/dev/null
fi

openssl req -new "${OSSL_PKCS11[@]}" "${KEYARGS[@]}" "$(key_uri "$KEY_LABEL")" \
  -subj "/CN=${DEVICE_ID}/O=RPi5 Lab" -out "$PKI_DIR/device-$KEY_LABEL.csr"
echo "$KEY_LABEL" > "$PKI_DIR/pending-key-label"
echo "CSR: $PKI_DIR/device-$KEY_LABEL.csr  (klucz: $KEY_LABEL)"

if [ -n "${CA_SIGN_CMD:-}" ]; then
  # CA_SIGN_CMD czyta CSR ze stdin i wypisuje certyfikat PEM na stdout
  bash -c "$CA_SIGN_CMD" < "$PKI_DIR/device-$KEY_LABEL.csr" > "$PKI_DIR/device-$KEY_LABEL.crt"
  "$(dirname "$0")/rotate.sh" activate "$KEY_LABEL"
fi
