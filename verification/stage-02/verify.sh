#!/usr/bin/env bash
# Etap 02 - Gentoo na Raspberry Pi 5. Poziomy: host (zdalnie po SSH + statyka), rpi5 (na płytce). VM: N/D.
#   PI_SSH=gentoo@192.168.x.y bash verification/stage-02/verify.sh host
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../lib.sh
source "$HERE/../lib.sh"
vf_begin 02 "$@"
# kryteria programu -> kontrole i pliki dowodowe (CRITERIA-<poziom>.md)
vf_criterion C1 'System bootuje na płytce' 'S02-R1 S02-R2 S02-R3 S02-R4 S02-R16' 'restart-ssh.log'
vf_criterion C2 'Cross-kompilacja (crossdev lub binhost) zamiast kompilowania wszystkiego na RPi — umie wyjaśnić dlaczego' 'S02-R12 S02-R13 S02-R14 S02-R15 S02-R17' 'dlaczego-binhost.txt'
vf_criterion C3 'Dostęp po SSH, konto nie-root, porządek w systemie' 'S02-H5 S02-H6 S02-H7 S02-H8 S02-R5 S02-R6 S02-R7 S02-R8 S02-R9 S02-R10 S02-R11' 'restart-ssh.log'
NOTE="$VF_ROOT/docs/engineering-notes/stage-02.md"

# ---- tryb prowadzony (--guided) ----
vf_prefill PI_SSH "Adres SSH płytki (użytkownik@ip, np. gentoo@192.168.50.2) - do sprawdzenia SSH, konta nie-root, braku roota"
guided_S02_R16() {
  local m; m="$(vf_evfile .restart-marker)"
  local bid; bid="$(cat /proc/sys/kernel/random/boot_id)"
  if [[ ! -e $m ]]; then
    vf_info "Dowód twardego restartu składa się z 2 uruchomień: teraz zapisuję znacznik rozruchu, po restarcie sprawdzam, że wrócił inny rozruch."
    vf_confirm "Zapisać znacznik i przejść do restartu?" || return 2
    printf '%s %s\n' "$(date -u +%FT%TZ)" "$bid" > "$m"
    vf_info "Teraz: odetnij zasilanie (poweroff, odłącz ~10 s), podłącz, połącz się po SSH i uruchom ten tryb ponownie."
    return 2
  fi
  local old; old="$(awk '{print $2}' "$m")"
  if [[ $old == "$bid" ]]; then vf_info "To nadal ten sam rozruch co przy zapisie znacznika - restart się nie odbył."; return 2; fi
  vf_run_log restart-ssh.log bash -c "echo 'znacznik: '\$(cat '$m'); echo 'nowy boot_id: $bid'; uptime -p; who -b; id -un; echo 'SSH po restarcie: OK (ta sesja)'"
  rm -f "$m"
  return 0
}
guided_S02_R17() {
  vf_info "Zapisz własnymi słowami, dlaczego binhost/crossdev zamiast kompilacji na RPi 5 (czas, RAM 2 GB, SD, powtarzalność, toolchain)."
  local a; vf_ask a "Uzasadnienie (1-3 zdania)"
  if (( ${#a} < 40 )); then vf_info "Za krótko (min. 40 znaków) - pominięto"; return 2; fi
  { echo "# $(date -u +%FT%TZ) deklaracja uzasadnienia (kryterium C2)"; printf '%s\n' "$a"; } > "$(vf_evfile dlaczego-binhost.txt)"
  return 0
}

case "$VF_LEVEL" in
host)
  vf_section "HOST: instalator + dostęp zdalny z maszyny prowadzącej"
  vf_check S02-H1 "instalator karty: składnia bash" bash -n "$VF_ROOT/scripts/gentoo-rpi5-flash.sh"
  if have shellcheck; then vf_check S02-H2 "shellcheck instalatora" shellcheck -S warning "$VF_ROOT/scripts/gentoo-rpi5-flash.sh"; else vf_skip S02-H2 "brak shellcheck"; fi
  vf_check S02-H3 "instalator używa binhosta (getbinpkg) zamiast kompilacji na RPi" grep -q 'getbinpkg' "$VF_ROOT/scripts/gentoo-rpi5-flash.sh"
  vf_check S02-H4 "instalator blokuje roota po SSH i tworzy konto nie-root" bash -c "grep -q 'PermitRootLogin no' '$VF_ROOT/scripts/gentoo-rpi5-flash.sh' && grep -q 'useradd' '$VF_ROOT/scripts/gentoo-rpi5-flash.sh'"
  if [[ -n "${PI_SSH:-}" ]]; then
    HOSTPART="${PI_SSH#*@}"; SSHO=(-o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=accept-new)
    vf_show  S02-H5 "SSH kluczem z hosta na konto nie-root (uname -a z płytki)" ssh "${SSHO[@]}" "$PI_SSH" 'uname -a'
    vf_check S02-H6 "konto zdalne ma UID != 0" bash -c "[[ \$(ssh ${SSHO[*]} '$PI_SSH' id -u) != 0 ]]"
    vf_check S02-H7 "logowanie roota po SSH odrzucone" bash -c "! ssh ${SSHO[*]} root@'$HOSTPART' true 2>/dev/null"
    vf_warn  S02-H8 "uwierzytelnianie hasłem wyłączone (komunikat odmowy nie wymienia 'password')" bash -c "! ssh -o BatchMode=yes -o PubkeyAuthentication=no -o PreferredAuthentications=password -o ConnectTimeout=8 '$PI_SSH' true 2>&1 | grep -q 'password'"
  else
    vf_manual S02-H5 "ustaw PI_SSH=<user>@<adres-RPi5> i powtórz: sprawdzę SSH kluczem, konto nie-root, brak roota i haseł" "log z tego uruchomienia"
  fi
  vf_check S02-H9 "notatka etapu: binhost vs crossdev (dlaczego nie kompilujemy na RPi) + threat model" bash -c "grep -qi 'binhost' '$NOTE' && grep -qi 'crossdev' '$NOTE' && grep -qi 'threat' '$NOTE'"
  vf_manual S02-H10 "demo 30 min: zimny start z karty, SSH z hosta, emerge --pretend z binhosta, odpowiedź 'dlaczego binhost/crossdev'" "evidence/stage-02/"
  ;;
vm) vf_na "Gentoo ARM64 dla RPi5 nie ma sensownego odpowiednika w VM (firmware, kernel i DT są specyficzne dla płytki). Ścieżka VM to etap 01." ;;
rpi5)
  vf_section "RPi5: platforma i system"
  vf_check S02-R1 "model z Device Tree: Raspberry Pi 5" bash -c "tr -d '\\000' </proc/device-tree/model | grep -qi 'Raspberry Pi 5'"
  vf_show  S02-R2 "userland ARM64 (uname -m = aarch64)" bash -c "uname -a; [[ \$(uname -m) == aarch64 ]]"
  vf_check S02-R3 "Gentoo (/etc/gentoo-release)" test -r /etc/gentoo-release
  vf_show  S02-R4 "kernel RPi i cmdline (log do evidence)" bash -c "uname -r; cat /proc/cmdline"
  vf_section "RPi5: konto, SSH, porządek"
  vf_check S02-R5 "istnieje konto nie-root (UID>=1000) w grupie wheel" bash -c "u=\$(getent passwd | awk -F: '\$3>=1000&&\$3<60000{print \$1}' | head -1); [[ -n \$u ]] && id -nG \"\$u\" | grep -qw wheel"
  vf_check S02-R6 "konto root zablokowane (passwd -S = L)" bash -c "passwd -S root | awk '{print \$2}' | grep -qx L"
  vf_check S02-R7 "sshd działa (OpenRC)" bash -c "rc-service sshd status | grep -q started"
  vf_show  S02-R8 "polityka sshd (PermitRootLogin no; hasło wg decyzji)" bash -c "sshd -T 2>/dev/null | grep -iE '^(permitrootlogin|passwordauthentication|pubkeyauthentication) '; sshd -T 2>/dev/null | grep -qi '^permitrootlogin no'"
  vf_check S02-R9 "usługi w stanie crashed: brak" bash -c "command -v rc-status >/dev/null && [[ -z \$(rc-status --crashed 2>/dev/null) ]]"
  vf_warn  S02-R10 "czas zsynchronizowany (chronyd uruchomiony)" bash -c "rc-service chronyd status | grep -q started"
  vf_warn  S02-R11 "zasilanie: vcgencmd get_throttled = 0x0 (brak undervoltage)" bash -c "vcgencmd get_throttled | grep -q '0x0'"
  vf_section "RPi5: binhost zamiast kompilacji na płytce (kryterium: umie wyjaśnić dlaczego)"
  vf_check S02-R12 "skonfigurowany binhost Gentoo (binrepos.conf)" bash -c "ls /etc/portage/binrepos.conf/* >/dev/null 2>&1"
  vf_check S02-R13 "FEATURES zawiera getbinpkg" bash -c "portageq envvar FEATURES | tr ' ' '\\n' | grep -qx getbinpkg"
  vf_show  S02-R14 "dowód: pakiety zainstalowane z binarek (BINPKGMD5 w /var/db/pkg) vs wszystkie" bash -c "b=\$(ls /var/db/pkg/*/*/BINPKGMD5 2>/dev/null | wc -l); a=\$(ls -d /var/db/pkg/*/* | wc -l); echo \"z binhosta: \$b z \$a\"; [[ \$b -gt 0 ]]"
  vf_warn  S02-R15 "brak świeżych katalogów kompilacji w /var/tmp/portage (nic nie kompilowano na płytce)" bash -c "test -d /var/tmp/portage && [[ -z \$(ls -A /var/tmp/portage 2>/dev/null) ]]"
  vf_manual S02-R16 "twardy restart (odetnij zasilanie) -> płytka wraca i SSH z hosta działa bez interakcji" "evidence/stage-02/: log SSH po restarcie"
  vf_manual S02-R17 "odpowiedz ustnie: dlaczego binhost/crossdev zamiast kompilacji na RPi 5 (czas, RAM 2 GB, SD, powtarzalność, toolchain)" "docs/engineering-notes/stage-02.md"
  ;;
esac
vf_end
