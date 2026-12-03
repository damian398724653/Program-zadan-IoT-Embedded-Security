#!/usr/bin/env bash
# Etap 05 - LUKS + TPM sealing. Poziomy: host (swtpm: logika PCR/seal/update), vm i rpi5 (diagnostyka tylko-odczyt + scenariusze ręczne).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# biblioteka: w repo github-pages/verification/, na urządzeniu katalog wyżej (/usr/share/embedded-lab/verification/)
LIB="$HERE/../../github-pages/verification"; [[ -r $LIB/lib.sh ]] || LIB="$HERE/.."
# shellcheck source=../../github-pages/verification/lib.sh
source "$LIB/lib.sh"
# shellcheck source=../../github-pages/verification/lib-tpm.sh
source "$LIB/lib-tpm.sh"
vf_begin 05 "$@"
# kryteria programu -> kontrole i pliki dowodowe (CRITERIA-<poziom>.md)
vf_criterion C1 'Partycja otwiera się automatycznie wyłącznie przy nienaruszonym łańcuchu bootowania' 'S05-H4 S05-H5 S05-V12 S05-R12' 'positive.log provision.log'
vf_criterion C2 'Po manipulacji (zmiana kernela/konfiguracji): odmowa + ścieżka recovery z passphrase' 'S05-H7 S05-H8 S05-H9 S05-V13 S05-V14 S05-R13 S05-R14' 'recovery.log negative-cmdline.log da-lockout.log'
vf_criterion C3 'Scenariusz aktualizacji: nowe PCR → re-sealing wpisany w procedurę update'\''u, opisany w notatce' 'S05-H11 S05-H12 S05-H13 S05-H14 S05-H15 S05-V15 S05-R15' 'update.log update-refused-untrusted.log'
CONF=/etc/luks-tpm.conf; STATE_DIR=/var/lib/luks-tpm
# shellcheck disable=SC1090
[[ -r $CONF ]] && . "$CONF"
DEV="${LUKS_DATA_DEV:-/dev/disk/by-label/data}"

# ---- tryb prowadzony (--guided) ----
guided_provision() {
  vf_info "Świeży nośnik: luks-tpm-provision KASUJE $DEV (luksFormat), ustawia passphrase recovery i pieczętuje klucz w TPM pod BIEŻĄCE PCR."
  vf_info "Rób to raz, po starcie po odcięciu zasilania (PCR od zera). Zapisz passphrase poza urządzeniem."
  vf_confirm "Rozumiem, że $DEV zostanie skasowane. Kontynuować?" || return 2
  vf_run_log provision.log luks-tpm-provision; local rc=$?
  # shellcheck disable=SC2034
  VF_NO_EXPORT=1
  if (( rc == 0 )); then vf_info "Gotowe. Log tego przebiegu leży na starym rootfs (zasłonięty nowym /data) - odetnij zasilanie i uruchom: lab-verify 5 --guided"; fi
  return $(( rc != 0 ))
}
guided_S05_R2() { guided_provision; }
guided_S05_V2() { guided_provision; }
guided_positive() {
  vf_info "Dowód: po czystym starcie TPM sam otworzył /data (bez pytania o hasło)."
  vf_confirm "Ten rozruch był po odcięciu zasilania i bez zmian w /boot?" || return 2
  vf_run_log positive.log bash -c "cat /run/luks-tpm.status; findmnt /data"
  grep -q '^UNLOCKED' /run/luks-tpm.status 2>/dev/null && findmnt -n /data >/dev/null
}
guided_S05_R12() { guided_positive; }
guided_S05_V12() { guided_positive; }
guided_S05_R14() {
  vf_info "Dowód ścieżki recovery BEZ odmontowywania /data: sprawdzamy, że passphrase otwiera slot 1 (cryptsetup --test-passphrase)."
  vf_info "Odmowę TPM przy zmienionym PCR5 pokazuje S05-R13."
  vf_confirm "Podać passphrase recovery i sprawdzić slot 1?" || return 2
  vf_run_log recovery.log bash -c "echo '# slot 1 (passphrase recovery)'; cryptsetup open --test-passphrase --key-slot 1 -v '$DEV' && echo 'passphrase OK (slot 1)'"
}
guided_S05_R15() {
  vf_info "Sucha próba update (BEZ wgrywania kernela): przewidywane PCR z /boot = żywe PCR. Tworzy tylko next.* w $STATE_DIR."
  vf_confirm "Uruchomić?" || return 2
  vf_run_log update.log bash -c "luks-tpm-update prepare --boot-dir /boot && luks-tpm-update status"
  local f; f="$(vf_evfile update.log)"
  [[ $(grep -c ': ZGODNE' "$f") -ge 1 ]] && ! grep -q ': rozne' "$f"
}
guided_S05_R16() {
  vf_info "Licznik DA (lockout) po serii negatywów."
  vf_run_log da-lockout.log bash -c "tpm2_getcap properties-variable | grep -i lockout"
  tpm_lockout_zero && return 0
  vf_confirm "Licznik > 0. Wyzerować (tpm2_dictionarylockout --clear-lockout)?" || return 2
  vf_run_log da-lockout.log tpm2_dictionarylockout --clear-lockout && tpm_lockout_zero
}
guided_S05_V16() { guided_S05_R16; }

case "$VF_LEVEL" in
host) exec bash "$HERE/host-swtpm-test.sh" host ;;
vm|rpi5)
  L=$([[ $VF_LEVEL == vm ]] && echo V || echo R)
  vf_section "Stan (tylko odczyt)"
  vf_check "S05-${L}1" "cryptsetup i tpm2-tools w obrazie" bash -c 'command -v cryptsetup && command -v tpm2_unseal'
  vf_show  "S05-${L}7" "status odblokowania (UNLOCKED = TPM otworzył; LOCKED = odmowa; NOT-PROVISIONED = świeży obraz)" bash -c "cat /run/luks-tpm.status"
  prov=0; [[ -s $STATE_DIR/current.pub ]] && cryptsetup isLuks "$DEV" 2>/dev/null && prov=1
  if (( prov )); then
    vf_check "S05-${L}2" "partycja danych jest LUKS2" cryptsetup isLuks "$DEV"
    vf_check "S05-${L}3" "≥2 sloty LUKS (TPM + passphrase recovery)" bash -c "[[ \$(cryptsetup luksDump '$DEV' | grep -cE '^ +[0-9]+: luks2') -ge 2 ]]"
    vf_check "S05-${L}4" "zapieczętowany klucz: current.{pub,priv,sel}" bash -c "for e in pub priv sel; do test -s $STATE_DIR/current.\$e || exit 1; done"
    vf_show  "S05-${L}8" "mapowanie i montowanie /data" bash -c "cryptsetup status securedata | head -6; findmnt /data"
    vf_show  "S05-${L}9" "luks-tpm-update status: przewidywane vs żywe PCR" luks-tpm-update status
  else
    vf_manual "S05-${L}2" "Partycja $DEV nie jest zainicjowana. Inicjalizacja (luks-tpm-provision) KASUJE ją - rób to świadomie, raz, na świeżym obrazie / nośniku testowym, potem powtórz weryfikację" "zadanie-05/dowody/provision.log"
    for k in 3 4 8 9; do vf_skip "S05-${L}$k" "wymaga zainicjowanego LUKS (S05-${L}2)"; done
  fi
  vf_show  "S05-${L}5" "polityka PCR (które PCR są w sealingu)" bash -c "cat $STATE_DIR/current.sel 2>/dev/null; echo; grep -h SEAL_PCRS $CONF 2>/dev/null"
  vf_check "S05-${L}6" "measured-boot wykonany w tym rozruchu (events.log, pcr-after)" bash -c "test -s $STATE_DIR/events.log && test -s $STATE_DIR/pcr-after.txt"
  vf_warn  "S05-${L}10" "licznik DA (lockout) = 0 - po serii testów odmowy sprawdź" tpm_lockout_zero
  vf_warn  "S05-${L}11" "PCR baseline = 0 (czysty start przed pomiarem; inaczej PCR nie będą powtarzalne)" tpm_baseline_zero
  vf_section "Scenariusze"
  vf_manual "S05-${L}12" "POZYTYW: po czystym starcie /run/luks-tpm.status = UNLOCKED i /data zamontowane bez pytania o hasło" "zadanie-05/dowody/positive.log"
  if [[ $VF_LEVEL == vm ]]; then
    vf_manual "S05-V13" "NEGATYW: zmień cmdline.txt (np. dopisz 'init=/bin/sh') -> reboot -> LOCKED, /data niedostępne; backup pliku i przywróć (obraz QEMU - bez ryzyka dla sprzętu)" "zadanie-05/dowody/negative-cmdline.log"
    vf_manual "S05-V14" "RECOVERY: w stanie LOCKED luks-tpm-recover (passphrase) -> /data otwarte (re-seal ćwicz na HOST/VM)" "zadanie-05/dowody/recovery.log"
    vf_manual "S05-V15" "UPDATE: luks-tpm-update prepare --boot-dir <nowy> -> wgraj nowy kernel -> reboot -> UNLOCKED przez 'next', promocja next->current" "zadanie-05/dowody/update.log"
  else
    vf_manual "S05-R15" "UPDATE (bez wgrywania kernela): luks-tpm-update prepare --boot-dir /boot, potem luks-tpm-update status = ZGODNE; pełny scenariusz z nowym kernelem jest symulowany na HOST (S05-H11…H15)" "zadanie-05/dowody/update.log"
    vf_manual "S05-R14" "RECOVERY: passphrase otwiera slot 1 (cryptsetup open --test-passphrase --key-slot 1); pełne luks-tpm-recover w stanie LOCKED opcjonalnie" "zadanie-05/dowody/recovery.log"
    if (( prov )); then
      # Bezpieczny negatyw na RPi5: bez ruszania /boot i partycji - PCR5 zmieniamy w TPM (do reboota)
      vf_check "S05-R13" "NEGATYW (bezpieczny): po 'tpm2_pcrextend' PCR5 unseal odmawia; /boot i dane nietknięte; PCR wracają po reboocie" bash -c "
        tpm_ok() ( . \"\${LUKS_TPM_LIB:-/usr/lib/luks-tpm}/luks-tpm-lib.sh\"; unseal_key '$STATE_DIR/current' >/dev/null 2>&1 )
        tpm_ok || { echo 'stan już niezaufany (po poprzednim teście? odetnij zasilanie)'; exit 1; }
        tpm2_getcap properties-variable | grep -q 'TPM2_PT_LOCKOUT_COUNTER: 0x0' || { echo 'licznik DA > 0 - pomijam'; exit 1; }
        tpm2_pcrextend 5:sha256=\$(printf '%064d' 0) || exit 1
        ! tpm_ok && echo 'odmowa po zmianie PCR5 - OK; odetnij zasilanie (poweroff), aby przywrócić stan'"
    else
      vf_skip "S05-R13" "wymaga zainicjowanego LUKS (S05-R2)"
    fi
  fi
  vf_manual "S05-${L}16" "po serii negatywów: tpm2_getcap properties-variable | grep LOCKOUT; w razie blokady tpm2_dictionarylockout --clear-lockout" "zadanie-05/dowody/da-lockout.log"
  ;;
esac
vf_end
