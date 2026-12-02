#!/usr/bin/env bash
# Rotacja certyfikatu bez przestoju.
#   rotate.sh new       - nowy klucz w TPM + CSR (stary cert/klucz nadal aktywne)
#   rotate.sh activate <key-label> - po otrzymaniu certu: atomowe przełączenie symlinków
#   rotate.sh cleanup   - usuń klucze starsze niż poprzedni (po okresie przejściowym)
# Zero przestoju: stary cert jest ważny do notAfter, serwer ufa tej samej CA, więc
# połączenia na starym certyfikacie działają, a nowe używają nowego. Odpal z timera przy 2/3 życia certu.
set -euo pipefail
. "$(dirname "$0")/pki-env.sh"
case "${1:-}" in
  new) exec "$(dirname "$0")/enroll.sh" ;;
  activate)
    lbl="$2"; crt="$PKI_DIR/device-$lbl.crt"
    [ -s "$crt" ] || { echo "brak $crt (podpisany cert z CA)"; exit 1; }
    # cert musi pasować do klucza publicznego z tokenu (PKCS#11) - inaczej nie przełączamy
    pkcs11-tool --module "$PKCS11_MODULE" --token-label "$TOKEN_LABEL" --login --pin "$USER_PIN" \
      --read-object --type pubkey --label "$lbl" -o "$PKI_DIR/.tok.der" >/dev/null 2>&1
    t=$(openssl pkey -pubin -inform DER -in "$PKI_DIR/.tok.der" -pubout -outform DER | sha256sum)
    c=$(openssl x509 -in "$crt" -pubkey -noout | openssl pkey -pubin -pubout -outform DER | sha256sum)
    rm -f "$PKI_DIR/.tok.der"
    [ "$t" = "$c" ] || { echo "cert NIE pasuje do klucza $lbl w tokenie"; exit 1; }
    [ -L "$PKI_DIR/current.crt" ] && ln -sfn "$(readlink "$PKI_DIR/current.crt")" "$PKI_DIR/previous.crt"
    [ -L "$PKI_DIR/current.key-label" ] && cp -P "$PKI_DIR/current.key-label" "$PKI_DIR/previous.key-label"
    ln -sfn "device-$lbl.crt" "$PKI_DIR/current.crt.new"  && mv -T "$PKI_DIR/current.crt.new" "$PKI_DIR/current.crt"   # atomowe rename
    echo "$lbl" > "$PKI_DIR/current.key-label.new" && mv -T "$PKI_DIR/current.key-label.new" "$PKI_DIR/current.key-label"
    echo "Aktywny: $lbl ($(openssl x509 -in "$crt" -noout -enddate))"
    ;;
  cleanup) echo "TODO ręcznie po okresie przejściowym: tpm2_ptool rmobject --label $TOKEN_LABEL --key-label <stary> --userpin ..." ;;
  *) sed -n '2,8p' "$0"; exit 1;;
esac
