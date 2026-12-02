# shellcheck shell=bash
# shellcheck disable=SC2034  # zmienne używane przez skrypty, które source-ują ten plik
# Wspólna konfiguracja. Na urządzeniu: BACKEND=tpm (domyślnie). Do testów na hoście: BACKEND=softhsm.
BACKEND="${BACKEND:-tpm}"
PKI_DIR="${PKI_DIR:-/data/pki}"                      # partycja danych przeżywa OTA (zadanie 6)
DEVICE_ID="${DEVICE_ID:-$(awk '/Serial/{print $3}' /proc/cpuinfo 2>/dev/null | head -1)}"
DEVICE_ID="${DEVICE_ID:-$(cat /etc/machine-id 2>/dev/null || echo testdev)}"
TOKEN_LABEL="${TOKEN_LABEL:-device}"
USER_PIN="${USER_PIN:-}"                             # na urządzeniu: wczytaj z pliku 0400, nie z historii shella
[ -z "$USER_PIN" ] && [ -r "$PKI_DIR/user-pin" ] && USER_PIN="$(cat "$PKI_DIR/user-pin")"
SO_PIN="${SO_PIN:-$USER_PIN}"
case "$BACKEND" in
  tpm)
    export TPM2_PKCS11_STORE="${TPM2_PKCS11_STORE:-/data/tpm2_pkcs11}"
    export TPM2_PKCS11_TCTI="${TPM2_PKCS11_TCTI:-device:/dev/tpmrm0}"
    PKCS11_MODULE="${PKCS11_MODULE:-/usr/lib/pkcs11/libtpm2_pkcs11.so}" ;;
  softhsm)
    PKCS11_MODULE="${PKCS11_MODULE:-/usr/lib/softhsm/libsofthsm2.so}" ;;
esac
export PKCS11_MODULE_PATH="$PKCS11_MODULE"            # dla silnika libp11
# OpenSSL 3: preferuj pkcs11-provider, awaryjnie silnik libp11
if openssl list -providers -provider pkcs11 -provider default 2>/dev/null | grep -q pkcs11; then
  OSSL_PKCS11=(-provider pkcs11 -provider default); KEYARGS=(-key); KEYFORM=()
else
  OSSL_PKCS11=(-engine pkcs11); KEYARGS=(-keyform engine -key); KEYFORM=(-keyform engine)
fi
key_uri() { echo "pkcs11:token=${TOKEN_LABEL};object=$1;type=private${USER_PIN:+?pin-value=$USER_PIN}"; }
