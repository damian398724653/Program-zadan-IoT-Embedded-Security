#!/usr/bin/env bash
# Narzędzie podpisujące dla meta-swupdate (SWUPDATE_SIGNING="CUSTOM"): sign-sw-description.sh <sw-description> <sw-description.sig>
# Klucz prywatny jest w tokenie PKCS#11 (SoftHSM teraz; TPM hosta później) - NIGDY na dysku.
# Konfiguracja przez zmienne środowiskowe (przekazane przez BB_ENV_PASSTHROUGH_ADDITIONS):
#   OTA_PKCS11_MODULE  np. /usr/lib/softhsm/libsofthsm2.so  (TPM: /usr/lib/.../libtpm2_pkcs11.so)
#   OTA_PKCS11_URI     np. "pkcs11:token=ota-signing;object=ota-key;type=private"
#   OTA_PKCS11_PIN     PIN użytkownika tokenu
#   OTA_SIGN_CERT      certyfikat podpisujący (PEM), ten sam co w swupdate-keys/files/public.crt
set -euo pipefail
IN="$1"; OUT="$2"
: "${OTA_PKCS11_MODULE:?Ustaw OTA_PKCS11_MODULE (ścieżka do modułu PKCS#11)}"
: "${OTA_PKCS11_URI:?Brak OTA_PKCS11_URI}"
: "${OTA_PKCS11_PIN:?Brak OTA_PKCS11_PIN}"
: "${OTA_SIGN_CERT:?Brak OTA_SIGN_CERT}"
[[ -r "$OTA_PKCS11_MODULE" ]] || { echo "ERROR: moduł PKCS#11 nie istnieje: $OTA_PKCS11_MODULE" >&2; exit 1; }
[[ -r "$OTA_SIGN_CERT" ]] || { echo "ERROR: certyfikat podpisujący nie istnieje: $OTA_SIGN_CERT" >&2; exit 1; }
export PKCS11_MODULE_PATH="$OTA_PKCS11_MODULE"
URI="${OTA_PKCS11_URI}?pin-value=${OTA_PKCS11_PIN}"
openssl cms -sign -engine pkcs11 -keyform engine -inkey "$URI" -signer "$OTA_SIGN_CERT" \
    -in "$IN" -out "$OUT" -outform DER -nosmimecap -binary -md sha256
echo "podpisano $IN -> $OUT" >&2
