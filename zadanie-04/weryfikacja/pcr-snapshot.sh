#!/usr/bin/env bash
# Zapisuje PCR 0-7 bieżącego rozruchu i porównuje z poprzednimi zapisami (dowód powtarzalności measured boot).
# Uruchom po KAŻDYM z 3 czystych restartów (na RPi5: poweroff + odcięcie zasilania na ~10 s; sam reboot może nie zerować PCR).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
# na urządzeniu (obraz Yocto) dowody trafiają tam, gdzie logi lab-verify: /data/evidence
if [[ -z "${VF_EVIDENCE_DIR:-}" && -d /data && -w /data ]]; then VF_EVIDENCE_DIR=/data/evidence; fi
if [[ -n "${VF_EVIDENCE_DIR:-}" ]]; then OUT="$VF_EVIDENCE_DIR/stage-04/pcr-snapshots.txt"; else OUT="$ROOT/zadanie-04/dowody/pcr-snapshots.txt"; fi; mkdir -p "$(dirname "$OUT")"
command -v tpm2_pcrread >/dev/null || { echo "brak tpm2_pcrread"; exit 1; }
cur="$(tpm2_pcrread sha256:0,1,2,3,4,5,6,7 | awk '/^ +[0-7] *:/{gsub(/ /,""); print}')"
boot_id="$(cat /proc/sys/kernel/random/boot_id)"
# ten sam rozruch zapisany drugi raz nie jest dowodem powtarzalności
if grep -q "boot_id=$boot_id\$" "$OUT" 2>/dev/null; then echo "-> ten rozruch (boot_id=$boot_id) jest już zapisany; wyłącz zasilanie na ~10 s i uruchom ponownie"; exit 1; fi
last="$(awk '/^### /{blk=""} {blk=blk $0 "\n"} END{printf "%s", blk}' "$OUT" 2>/dev/null | grep -E '^[0-7]:' || true)"
{ echo "### $(date -u +%FT%TZ) boot_id=$boot_id"; echo "$cur"; } >> "$OUT"
echo "$cur"; echo "(zapis: $OUT)"
if [[ -z "$last" ]]; then echo "-> pierwszy zapis"; exit 0; fi
if [[ "$last" == "$cur" ]]; then echo "-> IDENTYCZNE jak poprzedni rozruch (powtarzalne)"; else echo "-> RÓŻNE od poprzedniego rozruchu:"; diff <(echo "$last") <(echo "$cur") | grep '^[<>]'; echo "   (jeśli zmieniałeś kernel/cmdline/config - to oczekiwane; jeśli nie - pomiar nie jest powtarzalny)"; fi
