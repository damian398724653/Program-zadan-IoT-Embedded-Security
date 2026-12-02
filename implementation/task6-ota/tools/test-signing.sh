#!/usr/bin/env bash
# Test: podpis PKCS#11 -> weryfikacja jak w SWUpdate (CMS, cert jako zaufany). Sprawdza: dobry podpis OK,
# zmieniony sw-description odrzucony, podpis cudzym kluczem odrzucony, brak podpisu odrzucony.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
for cmd in softhsm2-util pkcs11-tool openssl; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "ERROR: brakuje $cmd (zainstaluj SoftHSM2, OpenSC i OpenSSL PKCS#11 engine)" >&2; exit 2; }
done
openssl engine pkcs11 -t >/dev/null 2>&1 || { echo "ERROR: OpenSSL nie ma engine pkcs11 (np. libengine-pkcs11-openssl)" >&2; exit 2; }
W=$(mktemp -d); cd "$W"
# Generator wypisuje eksporty powłoki; eval zachowuje je w procesie testu.
eval "$("$HERE/gen-dev-signing-key.sh" "$W/k" 2>/dev/null)"
: "${OTA_PKCS11_MODULE:?generator did not set OTA_PKCS11_MODULE}"
: "${OTA_PKCS11_URI:?generator did not set OTA_PKCS11_URI}"
: "${OTA_PKCS11_PIN:?generator did not set OTA_PKCS11_PIN}"
: "${OTA_SIGN_CERT:?generator did not set OTA_SIGN_CERT}"
[[ -r "$OTA_PKCS11_MODULE" ]] || { echo "ERROR: moduł PKCS#11 nie istnieje: $OTA_PKCS11_MODULE" >&2; exit 1; }
[[ -r "$OTA_SIGN_CERT" ]] || { echo "ERROR: brak certyfikatu: $OTA_SIGN_CERT" >&2; exit 1; }
export OTA_PKCS11_MODULE OTA_PKCS11_URI OTA_PKCS11_PIN OTA_SIGN_CERT
printf 'software = { version = "1.0.1"; counter = 5; }\n' > sw-description
"$HERE/sign-sw-description.sh" sw-description sw-description.sig
v(){ openssl cms -verify -binary -inform DER -in "$2" -content "$1" -CAfile "$OTA_SIGN_CERT" -purpose any -out /dev/null 2>/dev/null; }
v sw-description sw-description.sig && echo "PASS: poprawny podpis zaakceptowany" || { echo FAIL; exit 1; }
echo 'software = { version = "9.9.9"; counter = 0; }' > tampered
v tampered sw-description.sig && { echo "FAIL: zmieniony plik zaakceptowany"; exit 1; } || echo "PASS: zmieniony sw-description odrzucony"
# obcy klucz (osobny cert) 
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout evil.key -subj /CN=evil -days 2 -out evil.crt 2>/dev/null
openssl cms -sign -binary -in sw-description -signer evil.crt -inkey evil.key -outform DER -nosmimecap -out evil.sig
v sw-description evil.sig && { echo "FAIL: obcy podpis zaakceptowany"; exit 1; } || echo "PASS: podpis obcym kluczem odrzucony"
: > empty.sig; v sw-description empty.sig && { echo FAIL; exit 1; } || echo "PASS: brak podpisu odrzucony"
echo "OK"
