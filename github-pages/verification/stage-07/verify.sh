#!/usr/bin/env bash
# Etap 07 - tożsamość urządzenia i PKI. Poziomy: host (SoftHSM: CA, enroll, mTLS MQTT+REST, ACL, rotacja, CRL), vm (swtpm + tpm2-pkcs11), rpi5 (fizyczny TPM).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../lib.sh
source "$HERE/../lib.sh"
# shellcheck source=../lib-tpm.sh
source "$HERE/../lib-tpm.sh"
vf_begin 07 "$@"
# kryteria programu -> kontrole i pliki dowodowe (CRITERIA-<poziom>.md)
vf_criterion C1 'Klucz prywatny nigdy nie opuszcza TPM (umie to udowodnić, nie tylko zadeklarować)' 'S07-H2 S07-H3 S07-H4 S07-H5 S07-V4 S07-V5 S07-V9 S07-R4 S07-R5 S07-R9' 'transplant.log'
vf_criterion C2 'mTLS do brokera MQTT (mosquitto) i do przykładowego REST API, z kluczem klienta przez tpm2-pkcs11' 'S07-H6 S07-H7 S07-H8 S07-H9 S07-H10 S07-V10 S07-V11 S07-R10 S07-R11' 'mqtt-mtls.log rest-mtls.log'
vf_criterion C3 'Rotacja certyfikatu urządzenia bez przestoju; rewokacja po stronie CA przetestowana' 'S07-H11 S07-H12 S07-H13 S07-H14 S07-V12 S07-V13 S07-R12 S07-R13' 'rotation.log revocation.log'
T7="$VF_ROOT/github-pages/implementation/task7-pki"
NOTE="$VF_ROOT/github-pages/docs/engineering-notes/stage-07.md"
PKI_DIR="${PKI_DIR:-/data/pki}"

case "$VF_LEVEL" in
host)
  vf_section "HOST: pełny przepływ na SoftHSM (to NIE jest dowód dla fizycznego TPM)"
  for b in openssl mosquitto mosquitto_pub softhsm2-util pkcs11-tool; do have "$b" || { echo "brak $b (sudo apt install openssl mosquitto mosquitto-clients softhsm2 opensc libengine-pkcs11-openssl)"; exit 2; }; done
  T7OUT="$(bash "$T7/test/local-test.sh" 2>&1)"; T7RC=$?
  have_pass() { grep -q "PASS: $1" <<<"$T7OUT"; }
  vf_check S07-H1 "CA + CSR z urządzenia: cert zweryfikowany przez CA"        have_pass 'cert zweryfikowany przez CA'
  vf_check S07-H2 "klucz CKA_SENSITIVE"                                        have_pass 'CKA_SENSITIVE'
  vf_check S07-H3 "klucz CKA_NEVER_EXTRACTABLE"                                have_pass 'CKA_NEVER_EXTRACTABLE'
  vf_check S07-H4 "odczyt wartości klucza (CKA_VALUE) odrzucony"               have_pass 'odczyt CKA_VALUE odrzucony'
  vf_check S07-H5 "podpis z tokena weryfikuje się kluczem z certyfikatu"       have_pass 'podpis z TPM weryfikuje'
  vf_check S07-H6 "mTLS do REST: klient z kluczem w PKCS#11 uwierzytelniony"   have_pass 'klient z kluczem w PKCS#11 uwierzytelniony'
  vf_check S07-H7 "REST: połączenie bez certyfikatu klienta odrzucone"         have_pass 'bez certu klienta odrzucony'
  vf_check S07-H8 "mTLS do MQTT (mosquitto): publish na własny temat"          have_pass 'MQTT publish na własny temat'
  vf_check S07-H9 "ACL MQTT: własny temat dozwolony"                           have_pass 'ACL: publish na własny temat dozwolony'
  vf_check S07-H10 "ACL MQTT: cudzy temat odrzucony (RC:135)"                  have_pass 'ACL: publish na CUDZY temat odrzucony'
  vf_check S07-H11 "rotacja certyfikatu: przełączenie bez przestoju (0 nieudanych żądań)" have_pass '0 nieudanych żądań w trakcie rotacji'
  vf_check S07-H12 "nowy certyfikat po rotacji działa"                         have_pass 'nowy cert działa'
  vf_check S07-H13 "rewokacja: REST odrzuca odwołany certyfikat"               have_pass 'REST odrzuca odwołany cert'
  vf_check S07-H14 "rewokacja: MQTT odrzuca odwołany certyfikat"               have_pass 'MQTT odrzuca odwołany cert'
  local_ok() { [[ $T7RC -eq 0 ]] && grep -q "^OK" <<<"$T7OUT"; }
  vf_check S07-H15 "cały local-test.sh zakończył się OK" local_ok
  [[ $T7RC -ne 0 ]] && printf '%s\n' "$T7OUT" | tail -15 | sed 's/^/           | /'
  vf_check S07-H16 "notatka 07: dowód 'klucz nie opuszcza TPM', rotacja, rewokacja, threat model" bash -c "grep -qi 'threat' '$NOTE' && grep -qiE 'rewokac|odwołan' '$NOTE' && grep -qi 'rotac' '$NOTE'"
  vf_manual S07-H17 "demo: local-test.sh na żywo + pokaż certyfikat (openssl x509 -text): EKU clientAuth, ważność, ścieżka do CA" "evidence/stage-07/"
  ;;
vm|rpi5)
  L=$([[ $VF_LEVEL == vm ]] && echo V || echo R)
  vf_section "Urządzenie ($VF_LEVEL): klucz w TPM (BACKEND=tpm)"
  vf_check "S07-${L}1" "TPM dostępny (/dev/tpmrm0)" tpm_rm_present
  vf_check "S07-${L}2" "moduł PKCS#11 tpm2-pkcs11 i tpm2_ptool zainstalowane" bash -c 'tpm2_ptool --help >/dev/null 2>&1 && ls /usr/lib/*/libtpm2_pkcs11.so* /usr/lib/libtpm2_pkcs11.so* 2>/dev/null | grep -q .'
  vf_check "S07-${L}3" "PKI_DIR na partycji /data ($PKI_DIR): cert + CA + etykieta klucza" bash -c "test -s '$PKI_DIR/current.crt' && test -s '$PKI_DIR/current.key-label'"
  vf_check "S07-${L}4" "w PKI_DIR i store BRAK klucza prywatnego w postaci PEM" bash -c "! grep -rl 'PRIVATE KEY' '$PKI_DIR' '${TPM2_PKCS11_STORE:-/data/tpm2_pkcs11}' 2>/dev/null | grep -q ."
  vf_show  "S07-${L}5" "prove-key-in-tpm.sh: atrybuty SENSITIVE/NEVER_EXTRACTABLE, odmowa odczytu, podpis" bash "$T7/device/prove-key-in-tpm.sh"
  vf_check "S07-${L}6" "certyfikat urządzenia ważny i podpisany przez nasze CA" bash -c "openssl verify -CAfile '$PKI_DIR/ca.crt' '$PKI_DIR/current.crt'"
  vf_show  "S07-${L}7" "profil certyfikatu (EKU, ważność, algorytm klucza)" bash -c "openssl x509 -in '$PKI_DIR/current.crt' -noout -subject -issuer -dates -ext extendedKeyUsage -ext keyUsage; openssl x509 -in '$PKI_DIR/current.crt' -noout -text | grep -E 'Public Key Algorithm|ASN1 OID'"
  vf_warn  "S07-${L}8" "licznik DA (lockout) = 0" tpm_lockout_zero
  vf_section "Dowód mocny (ręcznie) i usługi"
  vf_manual "S07-${L}9"  "TRANSPLANT: skopiuj store tpm2_pkcs11 na INNĄ maszynę/swtpm -> próba podpisu MUSI się nie udać (klucz związany z seedem tego TPM)" "evidence/stage-07/transplant.log"
  vf_manual "S07-${L}10" "mTLS MQTT z kluczem z TPM: mosquitto_pub --tls-engine pkcs11 ... (broker z hosta) -> CONNACK 0; cudzy temat -> RC:135" "evidence/stage-07/mqtt-mtls.log"
  vf_manual "S07-${L}11" "mTLS REST z kluczem z TPM: curl --engine pkcs11 --key pkcs11:... -> 200 i JSON z CN urządzenia; bez certu -> odrzucone" "evidence/stage-07/rest-mtls.log"
  vf_manual "S07-${L}12" "ROTACJA bez przestoju: device/rotate.sh przy pętli żądań (0 błędów) - log pętli + przełączenie current.crt" "evidence/stage-07/rotation.log"
  vf_manual "S07-${L}13" "REWOKACJA: ca.sh revoke <serial> -> CRL na brokerze/REST -> stary cert odrzucony, nowy działa" "evidence/stage-07/revocation.log"
  ;;
esac
vf_end
