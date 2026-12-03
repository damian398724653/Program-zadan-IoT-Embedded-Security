#!/usr/bin/env bash
# shellcheck shell=bash
# Wspólne kontrole TPM dla etapów 04-07 (poziomy vm i rpi5). Wymaga lib.sh.

tpm_present()   { [[ -e /dev/tpm0 || -e /dev/tpmrm0 ]]; }
tpm_rm_present(){ [[ -e /dev/tpmrm0 ]]; }
tpm_random()    { tpm2_getrandom 8 --hex; }
tpm_pcrs()      { tpm2_pcrread sha256:0,1,2,3,4,5,6,7; }
tpm_mfr()       { tpm2_getcap properties-fixed 2>/dev/null | grep -A1 -E 'TPM2_PT_MANUFACTURER|TPM2_PT_VENDOR_STRING_1|TPM2_PT_FIRMWARE_VERSION_1'; }
# licznik DA (lockout): >0 po serii nieudanych autoryzacji LUB nieczystych wyłączeń (odcięcie zasilania)
tpm_lockout()   { tpm2_getcap properties-variable 2>/dev/null | grep -E 'inLockout|TPM2_PT_LOCKOUT_COUNTER'; }
tpm_lockout_ok(){ ! tpm2_getcap properties-variable 2>/dev/null | grep -qE 'inLockout: +1'; }
tpm_lockout_zero(){ tpm2_getcap properties-variable 2>/dev/null | grep -q 'TPM2_PT_LOCKOUT_COUNTER: 0x0'; }
# PCR 0-7 wszystkie zerowe = nikt (firmware ani userspace) niczego nie zmierzył
tpm_pcrs_nonzero() { tpm2_pcrread sha256:0,1,2,3,4,5,6,7 2>/dev/null | awk '/^ +[0-7] *:/{ if ($3 !~ /^0x0+$/) n++ } END{exit !(n>0)}'; }
tpm_baseline_zero() { # baseline zapisany przez measured-boot PRZED jego extend: zera => firmware nie mierzy
  local f="${STATE_DIR:-/var/lib/luks-tpm}/pcr-baseline.txt"
  [[ -r "$f" ]] && ! awk '$2 !~ /^0+$/' "$f" | grep -q .; }
tpm_eventlog_present() { [[ -r /sys/kernel/security/tpm0/binary_bios_measurements ]]; }
tpm_eventlog_summary() {
  tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements 2>/dev/null \
   | awk '/^  PCRIndex:/{p=$2} /^  EventType:/{t[p" "$2]++} END{for(k in t) printf "PCR %s  %s  x%d\n", substr(k,1,index(k," ")-1), substr(k,index(k," ")+1), t[k]}' | sort -n -k2 | head -40
}
