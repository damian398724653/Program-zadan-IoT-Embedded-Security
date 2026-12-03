#!/usr/bin/env bash
# Etap 03 - peryferia RPi5. Poziomy: rpi5 (pełny test), host (analiza raportu pobranego z płytki). VM: N/D.
#   rpi5:  sudo bash zadanie-03/weryfikacja/verify.sh rpi5
#   host:  PI_SSH=gentoo@192.168.x.y bash zadanie-03/weryfikacja/verify.sh host     (albo REPORT=plik)
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# biblioteka: w repo github-pages/verification/, na urządzeniu katalog wyżej (/usr/share/embedded-lab/verification/)
LIB="$HERE/../../github-pages/verification"; [[ -r $LIB/lib.sh ]] || LIB="$HERE/.."
# shellcheck source=../../github-pages/verification/lib.sh
source "$LIB/lib.sh"
vf_begin 03 "$@"
# kryteria programu -> kontrole i pliki dowodowe (CRITERIA-<poziom>.md)
vf_criterion C1 'Lista peryferiów z dowodem działania każdego (log/test)' 'S03-R1 S03-R2 S03-R3 S03-R4 S03-R5 S03-R6 S03-R7 S03-R8 S03-R9 S03-R10 S03-R15' 'functional-proof.log peripherals-report-*.txt'
vf_criterion C2 'Dla min. dwóch rozumie sterownik i wpis w Device Tree' 'S03-R11 S03-R12' ''
vf_criterion C3 'Jedno peryferium celowo wyłączone i włączone z powrotem przez zmianę DT/konfiguracji kernela (nie raspi-config)' 'S03-R14' 'toggle-*'
NOTE="$VF_ROOT/zadanie-03/notatka.md"
REPORT_DEV=/var/log/peripherals-report.txt

# ---- tryb prowadzony (--guided) ----
vf_prefill PI_SSH "Adres SSH płytki (użytkownik@ip) - tylko dla poziomu host (pobranie raportu)"
guided_S03_R14() {
  local st=/var/lib/iot-lab/toggle.state T="$HERE/toggle-test.sh"
  if [[ -r $st ]]; then
    vf_info "Wykryto rozpoczęty test (faza po restarcie) - kontynuuję."
    vf_confirm "Kontynuować test przełączania?" || return 2
    bash "$T" continue
    if [[ -r $st ]]; then vf_info "Następna faza: sudo reboot, potem znów lab/verify 03 rpi5 --guided."; return 2; fi
    return 0
  fi
  vf_info "Test wyłącza peryferium zmianą Device Tree (config.txt, przez periph-toggle.sh) i włącza z powrotem; wymaga 2 restartów. Zmiana jest odwracalna."
  vf_info "Bezpieczny wybór: i2c. NIE wybieraj wifi przez SSH po WiFi ani spi (TPM na SPI0)."
  local p; vf_ask p "Peryferium (i2c | bt | audio | spi | wifi)" "i2c"
  case "$p" in i2c|bt|audio) ;; spi|wifi) vf_confirm "UWAGA: '$p' może odciąć Ci dostęp. Na pewno?" || return 2 ;; *) vf_info "nieznane peryferium"; return 2 ;; esac
  vf_confirm "Wyłączyć '$p' w DT i przygotować restart?" || return 2
  bash "$T" start "$p" || return 1
  vf_info "Teraz: sudo reboot, po starcie uruchom ten tryb ponownie (2 razy: po wyłączeniu i po ponownym włączeniu)."
  return 2
}
guided_S03_R15() {
  local f; f="$(vf_evfile functional-proof.log)"; : > "$f"; local n=0
  vf_info "Dowody funkcjonalne tylko do odczytu. Dla każdego peryferium odpowiedz t/N (pomiń to, czego nie masz podłączone)."
  fp() { # nazwa polecenie
    vf_confirm "$1?" || return 0
    { echo "## $1 ($(date -u +%T))"; bash -c "$2" 2>&1 | head -30; echo; } | tee -a "$f"; ((n+=1)); return 0
  }
  fp "PCIe / NVMe (lspci, odczyt 64 MiB)" "lspci | head; d=\$(ls /dev/nvme0n1 2>/dev/null); [ -n \"\$d\" ] && dd if=\$d of=/dev/null bs=1M count=64 2>&1 | tail -1 || echo 'brak NVMe'"
  fp "USB (lsusb -t, urządzenia blokowe)" "lsusb -t; lsblk -S"
  fp "GPIO (gpiodetect, gpioinfo)" "gpiodetect; gpioinfo | head -20"
  fp "I2C (i2cdetect na magistrali 1)" "i2cdetect -y 1"
  fp "SPI (węzły spidev)" "ls -l /dev/spidev*; dmesg | grep -i spi | tail -5"
  fp "Audio (aplay -l)" "aplay -l"
  fp "HDMI (stan wyjść DRM)" "for c in /sys/class/drm/card*-HDMI-*; do echo \"\$c: \$(cat \$c/status)\"; done"
  (( n >= 3 )) || { vf_info "Zebrano mniej niż 3 dowody - krok zostaje MANUAL"; return 2; }
  vf_info "Zapisano: $f (dołącz do kryterium C1)"
  return 0
}

# Każde peryferium ma osobne ID. Raport peripherals-test.sh daje PASS/FAIL tylko dla OBECNOŚCI/podstawowego testu;
# dowód FUNKCJONALNY (np. dysk na PCIe, pętla GPIO) dodajesz ręcznie - patrz github-pages/docs/verification/stage-03.md.
report_checks() { # <plik> <litera poziomu H|R>
  local f="$1" L="$2"
  rp() { grep -qE "^\[PASS\] $1" "$f"; }
  vf_check "S03-${L}1"  "Ethernet 1 Gb/s: link + test sieci"        rp '(Ethernet|eth0)'
  vf_check "S03-${L}2"  "WiFi 2.4 GHz: skan widzi sieci"            rp 'WiFi 2.4'
  vf_check "S03-${L}3"  "WiFi 5 GHz: skan widzi sieci"              rp 'WiFi 5 GHz'
  vf_check "S03-${L}4"  "USB: kontrolery/huby widoczne"             rp 'USB'
  vf_check "S03-${L}5"  "PCIe: RP1 widoczny"                        rp 'PCIe: RP1'
  vf_check "S03-${L}6"  "GPIO: gpiochip dostępny"                   rp 'GPIO'
  vf_check "S03-${L}7"  "I2C: magistrala dostępna"                  rp 'I2C'
  vf_check "S03-${L}8"  "SPI: spidev obecny"                        rp 'SPI'
  vf_check "S03-${L}9"  "Audio HDMI: karta dźwiękowa"               rp 'Audio: HDMI'
  vf_check "S03-${L}10" "HDMI: wyjścia DRM (vc4)"                   rp 'HDMI'
  vf_check "S03-${L}11" "≥2 peryferia z nazwą sterownika ORAZ węzłem DT w raporcie (kryterium 'rozumie sterownik i DT')" \
    bash -c "[[ \$(grep -c 'sterownik:' '$f') -ge 2 && \$(grep -c 'DT node' '$f') -ge 2 ]]"
  vf_show "S03-${L}12" "mapowanie sterownik / DT (do omówienia na demo)" bash -c "grep -E '^#{4,}|sterownik:|DT node|compat' '$f' | head -40"
}

case "$VF_LEVEL" in
rpi5)
  vf_section "RPi5: test wszystkich peryferiów (peripherals-test.sh)"
  vf_check S03-R0 "narzędzie testowe zainstalowane przez instalator" test -x /usr/local/sbin/peripherals-test.sh
  if [[ $EUID -ne 0 ]]; then vf_info "uruchom przez sudo - bez roota raport będzie niepełny"; fi
  /usr/local/sbin/peripherals-test.sh >/dev/null 2>&1
  if [[ -r $REPORT_DEV ]]; then report_checks "$REPORT_DEV" R; else vf_check S03-R0b "raport $REPORT_DEV powstał" false; fi
  vf_section "RPi5: ostrzeżenia kernela"
  vf_warn S03-R13 "dmesg bez undervoltage/timeout/fail" bash -c "! dmesg 2>/dev/null | grep -Ei 'under.?voltage|timeout|probe.*failed|fail' | grep -v -i 'direct firmware load'"
  vf_section "Przełączenie peryferium przez Device Tree (bez raspi-config)"
  vf_manual S03-R14 "sudo bash zadanie-03/weryfikacja/toggle-test.sh start i2c  (3 fazy: off -> reboot -> on -> reboot)" "zadanie-03/dowody/toggle-i2c-*.log (zawiera diff DT przed/po)"
  vf_manual S03-R15 "dowód funkcjonalny wzmocniony: dysk NVMe na PCIe, pętla GPIO, loopback SPI, pendrive USB, audio/HDMI (github-pages/docs/verification/stage-03.md)" "zadanie-03/dowody/"
  ;;
host)
  vf_section "HOST: analiza raportu z płytki"
  R=""
  if [[ -n "${REPORT:-}" && -r "$REPORT" ]]; then R="$REPORT"
  elif [[ -n "${PI_SSH:-}" ]]; then
    R="$(mktemp)"; trap 'rm -f "$R"' EXIT
    vf_check S03-H0 "pobrano raport z płytki po SSH (scp $REPORT_DEV)" scp -q -o BatchMode=yes -o ConnectTimeout=8 "$PI_SSH:$REPORT_DEV" "$R"
  fi
  if [[ -n "$R" && -s "$R" ]]; then report_checks "$R" H; cp "$R" "$(vf_evfile "peripherals-report-$(date -u +%Y%m%d-%H%M%S).txt")"
  else vf_manual S03-H0 "uruchom na płytce: sudo peripherals-test.sh, potem tu: PI_SSH=user@rpi5 lub REPORT=<plik> (raport powstaje w /var/log/peripherals-report.txt)"; fi
  vf_check S03-H13 "notatka etapu: sterownik + DT dla ≥2 peryferiów, threat model" bash -c "grep -qi 'device tree\\|DT' '$NOTE' && grep -qi 'threat' '$NOTE'"
  vf_manual S03-H14 "demo 30 min: lista peryferiów z dowodem każdego + przełączenie jednego przez DT + 2-3 pytania 'dlaczego'" "zadanie-03/dowody/"
  ;;
vm) vf_na "peryferia fizyczne (WiFi, PCIe, GPIO, I2C, SPI, HDMI) istnieją tylko na płytce; QEMU ich nie odtwarza" ;;
esac
vf_end
