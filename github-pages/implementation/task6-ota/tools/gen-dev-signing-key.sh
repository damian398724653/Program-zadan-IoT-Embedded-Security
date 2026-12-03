#!/usr/bin/env bash
# Tworzy token SoftHSM z kluczem podpisującym (ECC P-256, nieeksportowalny) i samopodpisany cert.
# Wynik: $OUT/public.crt (do swupdate-keys) + eksport zmiennych do source'owania.
#   source <(tools/gen-dev-signing-key.sh ~/ota-keys)
set -euo pipefail
OUT="${1:-$HOME/ota-keys}"; mkdir -p "$OUT/tokens"; cd "$OUT"
export SOFTHSM2_CONF="$OUT/softhsm.conf"; echo "directories.tokendir = $OUT/tokens" > "$SOFTHSM2_CONF"
PIN="${OTA_PKCS11_PIN:-$(head -c9 /dev/urandom | base64 | tr -d '=+/')}"
MOD="${OTA_PKCS11_MODULE:-}"
if [[ -z "$MOD" ]]; then
  for candidate in /usr/lib/softhsm/libsofthsm2.so /usr/lib/x86_64-linux-gnu/softhsm/libsofthsm2.so /usr/lib/aarch64-linux-gnu/softhsm/libsofthsm2.so; do
    [[ -r "$candidate" ]] && { MOD="$candidate"; break; }
  done
fi
if [[ -z "$MOD" ]] && command -v ldconfig >/dev/null 2>&1; then
  MOD="$(ldconfig -p 2>/dev/null | awk '/libsofthsm2\.so/ {print $NF; exit}')"
fi
[[ -n "$MOD" && -r "$MOD" ]] || { echo "ERROR: nie znaleziono libsofthsm2.so; ustaw OTA_PKCS11_MODULE" >&2; exit 1; }
softhsm2-util --init-token --free --label ota-signing --so-pin "$PIN" --pin "$PIN" >&2
pkcs11-tool --module "$MOD" --token-label ota-signing --login --pin "$PIN" --keypairgen \
    --key-type EC:prime256v1 --label ota-key --id 01 >&2
export PKCS11_MODULE_PATH=$MOD
openssl req -new -x509 -engine pkcs11 -keyform engine -key "pkcs11:token=ota-signing;object=ota-key;type=private?pin-value=$PIN" \
    -subj "/CN=RPi5 OTA signing (DEV)/O=RPi5 Lab" -days 3650 -out public.crt \
    -addext "keyUsage=critical,digitalSignature" -addext "extendedKeyUsage=codeSigning,emailProtection" >&2
cat <<EXP
export SOFTHSM2_CONF=$SOFTHSM2_CONF
export OTA_PKCS11_MODULE=$MOD
export OTA_PKCS11_URI='pkcs11:token=ota-signing;object=ota-key;type=private'
export OTA_PKCS11_PIN=$PIN
export OTA_SIGN_CERT=$OUT/public.crt
EXP
echo "Skopiuj: cp $OUT/public.crt meta-rpi5-ota/recipes-support/swupdate-keys/files/public.crt" >&2
