#!/usr/bin/env bash
# Pełny test na hoście: SoftHSM udaje TPM (ten sam interfejs PKCS#11), prawdziwe CA, REST mTLS, mosquitto mTLS,
# rotacja bez przestoju i odwołanie. Na RPi te same device/*.sh działają z BACKEND=tpm.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"; W="$(mktemp -d)"; cd "$W"
TEST_PIN="$(openssl rand -hex 6)"   # losowy PIN testowy (nic zaszytego w repo)
export CA_DIR="$W/ca" PKI_DIR="$W/pki" BACKEND=softhsm DEVICE_ID=rpi5-test01 USER_PIN="$TEST_PIN" SO_PIN="$TEST_PIN"
export SOFTHSM2_CONF="$W/softhsm.conf"; mkdir -p "$W/tokens"
echo "directories.tokendir = $W/tokens" > "$SOFTHSM2_CONF"
pass(){ echo "  PASS: $*"; }; fail(){ echo "  FAIL: $*"; exit 1; }
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT

echo "== CA"; "$HERE/ca/ca.sh" init >/dev/null
"$HERE/ca/ca.sh" server localhost "DNS:localhost,IP:127.0.0.1" >/dev/null 2>&1
softhsm2-util --init-token --free --label device --so-pin "$TEST_PIN" --pin "$TEST_PIN" >/dev/null

echo "== enroll (klucz w tokenie PKCS#11, CSR podpisany tym kluczem)"
CA_SIGN_CMD="cat > $W/in.csr; cat \$($HERE/ca/ca.sh sign $W/in.csr 30)" "$HERE/device/enroll.sh" | tail -1
K1=$(cat "$PKI_DIR/current.key-label")
openssl verify -CAfile "$CA_DIR/ca.crt" "$PKI_DIR/current.crt" >/dev/null && pass "cert zweryfikowany przez CA"

echo "== prove-key"; "$HERE/device/prove-key-in-tpm.sh" "$K1" || true

. "$HERE/device/pki-env.sh"
curlc(){ curl -sS --max-time 5 --cacert "$CA_DIR/ca.crt" --cert "$PKI_DIR/current.crt" --key "$(key_uri "$(cat "$PKI_DIR/current.key-label")")" \
         --engine pkcs11 --key-type ENG https://localhost:18443/hello 2>&1; }

echo "== REST mTLS"
python3 "$HERE/services/rest_api.py" --cert "$CA_DIR/certs/localhost.crt" --key "$CA_DIR/private/localhost.key" \
  --ca "$CA_DIR/ca.crt" --crl "$CA_DIR/ca.crl" --port 18443 --host 127.0.0.1 > rest.log 2>&1 &
RESTPID=$!; sleep 1
out=$(curlc) && echo "$out" | grep -q rpi5-test01 && pass "klient z kluczem w PKCS#11 uwierzytelniony: $out" || fail "REST: $out"
curl -sS --max-time 5 --cacert "$CA_DIR/ca.crt" https://localhost:18443/ >/dev/null 2>&1 && fail "bez certu klienta wpuszczony" || pass "bez certu klienta odrzucony"

echo "== MQTT mTLS (mosquitto)"
mkdir -p mq; cp "$CA_DIR/ca.crt" mq/ca.crt; cp "$CA_DIR/ca.crl" mq/ca.crl
cp "$CA_DIR/certs/localhost.crt" mq/broker.crt; cp "$CA_DIR/private/localhost.key" mq/broker.key
echo 'pattern readwrite devices/%u/#' > mq/acl
cat > mq/m.conf <<MC
per_listener_settings true
listener 18883 127.0.0.1
cafile $W/mq/ca.crt
certfile $W/mq/broker.crt
keyfile $W/mq/broker.key
crlfile $W/mq/ca.crl
require_certificate true
use_identity_as_username true
allow_anonymous false
acl_file $W/mq/acl
MC
chmod a+x "$W"; chmod -R a+rX mq
mosquitto -c mq/m.conf > mq.log 2>&1 & MQPID=$!; sleep 1
pub(){ mosquitto_pub -h localhost -p 18883 --cafile "$CA_DIR/ca.crt" --cert "$PKI_DIR/current.crt" \
   --tls-engine pkcs11 --keyform engine --key "$(key_uri "$(cat "$PKI_DIR/current.key-label")")" -t "$1" -m hi -d 2>&1; }
o=$(pub devices/rpi5-test01/status || true); echo "$o" | grep -q "CONNACK (0)" && pass "MQTT publish na własny temat" || { echo "$o" | tail -5; fail "MQTT"; }
# ACL: MQTT v5 + QoS 1 zwraca kod przyczyny w PUBACK (v3.1.1 odrzuca po cichu). RC:135 = Not authorized.
pub5(){ mosquitto_pub -V mqttv5 -q 1 -h localhost -p 18883 --cafile "$CA_DIR/ca.crt" --cert "$PKI_DIR/current.crt" \
   --tls-engine pkcs11 --keyform engine --key "$(key_uri "$(cat "$PKI_DIR/current.key-label")")" -t "$1" -m hi -d 2>&1; }
o=$(pub5 devices/rpi5-test01/status || true); echo "$o" | grep -qE "PUBACK .*RC:(0|16)\)" && pass "ACL: publish na własny temat dozwolony" || { echo "$o" | tail -3; fail "ACL: własny temat"; }
o=$(pub5 devices/inne-urzadzenie/status || true); echo "$o" | grep -q "RC:135" && pass "ACL: publish na CUDZY temat odrzucony (RC:135 Not authorized)" || { echo "$o" | tail -3; fail "ACL: cudzy temat nie został odrzucony"; }

echo "== rotacja bez przestoju"
# w tle: pętla żądań co 100 ms z AKTUALNYM certem; rotujemy w trakcie
( fails=0; for _ in $(seq 1 60); do curlc >/dev/null 2>&1 || fails=$((fails+1)); sleep 0.1; done; echo $fails > "$W/fails" ) &
LOOP=$!
sleep 1
OLD=$(readlink "$PKI_DIR/current.crt")
CA_SIGN_CMD="cat > $W/in2.csr; cat \$($HERE/ca/ca.sh sign $W/in2.csr 30)" "$HERE/device/rotate.sh" new | tail -1
NEW=$(readlink "$PKI_DIR/current.crt"); [ "$OLD" != "$NEW" ] && pass "przełączono $OLD -> $NEW"
wait $LOOP; f=$(cat "$W/fails"); [ "$f" = 0 ] && pass "0 nieudanych żądań w trakcie rotacji" || fail "$f nieudanych żądań podczas rotacji"
curlc | grep -q rpi5-test01 && pass "nowy cert działa"

echo "== odwołanie"
"$HERE/ca/ca.sh" revoke "$PKI_DIR/$NEW" >/dev/null
"$HERE/ca/ca.sh" status "$PKI_DIR/$NEW"
cp "$CA_DIR/ca.crl" mq/ca.crl; chmod a+r mq/ca.crl; kill -HUP $RESTPID $MQPID; sleep 1
rm -f "$W/fails"
out=$(curlc || true); echo "$out" | grep -q rpi5-test01 && fail "REST wpuszcza odwołany cert" || pass "REST odrzuca odwołany cert"
pub devices/rpi5-test01/status | grep -q CONNACK && fail "MQTT wpuszcza odwołany cert" || pass "MQTT odrzuca odwołany cert"
echo "OK (workdir: $W)"
