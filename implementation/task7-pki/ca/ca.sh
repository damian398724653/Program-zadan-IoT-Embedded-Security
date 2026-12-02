#!/usr/bin/env bash
# Mini-CA (OpenSSL) dla zadania 7. Uruchamiać na HOŚCIE (nie na RPi).
#   ca.sh init                       - root CA (ECC P-256) + pusta CRL
#   ca.sh server <CN> [SAN,...]      - cert serwera (mosquitto / REST)
#   ca.sh sign <csr.pem> [dni]       - podpisz CSR urządzenia (clientAuth)
#   ca.sh revoke <cert.pem>          - unieważnij cert + przegeneruj CRL
#   ca.sh crl                        - przegeneruj CRL (cron co 1h)
#   ca.sh status <cert.pem>          - sprawdź czy cert jest na CRL
set -euo pipefail
CA_DIR="${CA_DIR:-$(cd "$(dirname "$0")" && pwd)/data}"
cd "$(mkdir -p "$CA_DIR" && echo "$CA_DIR")"
mkdir -p certs newcerts private csr
umask 077

cat > openssl-ca.cnf <<CNF
[ca]
default_ca = CA_default
[CA_default]
dir = $CA_DIR
database = \$dir/index.txt
new_certs_dir = \$dir/newcerts
serial = \$dir/serial
crlnumber = \$dir/crlnumber
certificate = \$dir/ca.crt
private_key = \$dir/private/ca.key
default_md = sha256
default_days = 30
default_crl_days = 7
policy = policy_any
copy_extensions = none
unique_subject = no
[policy_any]
commonName = supplied
organizationName = optional
[req]
distinguished_name = dn
prompt = no
[dn]
CN = Device Root CA
O = RPi5 Lab
[v3_ca]
basicConstraints = critical,CA:TRUE,pathlen:0
keyUsage = critical,keyCertSign,cRLSign
subjectKeyIdentifier = hash
[v3_client]
basicConstraints = CA:FALSE
keyUsage = critical,digitalSignature
extendedKeyUsage = clientAuth
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid
[v3_server]
basicConstraints = CA:FALSE
keyUsage = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = \${ENV::SAN}
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid
CNF

export SAN="${SAN:-DNS:localhost}"
cmd="${1:-}"; shift || true
case "$cmd" in
  init)
    [ -f ca.crt ] && { echo "CA już istnieje w $CA_DIR"; exit 1; }
    : > index.txt; echo 1000 > serial; echo 01 > crlnumber
    openssl ecparam -name prime256v1 -genkey -noout -out private/ca.key
    openssl req -new -x509 -key private/ca.key -out ca.crt -days 3650 \
      -config openssl-ca.cnf -extensions v3_ca
    openssl ca -config openssl-ca.cnf -gencrl -out ca.crl
    echo "OK: $CA_DIR/ca.crt, ca.crl"
    ;;
  server)
    cn="$1"; export SAN="${2:-DNS:$cn}"
    openssl ecparam -name prime256v1 -genkey -noout -out "private/$cn.key"
    openssl req -new -key "private/$cn.key" -subj "/CN=$cn" -out "csr/$cn.csr"
    openssl ca -batch -config openssl-ca.cnf -in "csr/$cn.csr" -out "certs/$cn.crt" \
      -days 365 -extensions v3_server -notext
    echo "OK: certs/$cn.crt private/$cn.key"
    ;;
  sign)
    csr="$(realpath "$1")"; days="${2:-30}"
    openssl req -in "$csr" -noout -verify 2>/dev/null   # sprawdza proof-of-possession (podpis CSR)
    out="certs/$(openssl req -in "$csr" -noout -subject -nameopt multiline | awk '/commonName/{print $3}')-$(date +%s).crt"
    openssl ca -batch -config openssl-ca.cnf -in "$csr" -out "$out" \
      -days "$days" -extensions v3_client -notext >/dev/null 2>&1
    echo "$PWD/$out"
    ;;
  revoke)
    openssl ca -config openssl-ca.cnf -revoke "$1" -crl_reason keyCompromise
    openssl ca -config openssl-ca.cnf -gencrl -out ca.crl
    echo "Odwołano; CRL: $CA_DIR/ca.crl (skopiuj na serwery i zrób reload)"
    ;;
  crl)
    openssl ca -config openssl-ca.cnf -gencrl -out ca.crl ;;
  status)
    serial=$(openssl x509 -in "$1" -noout -serial | cut -d= -f2)
    if openssl crl -in ca.crl -noout -text | grep -qi "Serial Number: $serial"; then
      echo "REVOKED ($serial)"; else echo "GOOD ($serial)"; fi
    ;;
  *) sed -n '2,10p' "$0"; exit 1;;
esac
