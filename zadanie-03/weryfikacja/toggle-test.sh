#!/usr/bin/env bash
# Etap 03 - kontrolowane wyłączenie i włączenie peryferium przez Device Tree (periph-toggle.sh -> config.txt/dtparam).
# Trzy fazy, między nimi restart. Stan: /var/lib/iot-lab/toggle.state. Dowód: zadanie-03/dowody/toggle-<p>-<czas>.log
#   sudo bash zadanie-03/weryfikacja/toggle-test.sh start <i2c|bt|spi|audio|wifi>
#   (po restarcie)  sudo bash zadanie-03/weryfikacja/toggle-test.sh continue
# Bezpieczny wybór: i2c (nie rusza sieci ani TPM). NIE używaj 'wifi' przez SSH po WiFi; NIE używaj 'spi' z TPM na SPI0 (kolizja z overlayem tpm-slb9670).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../.." && pwd)"
[[ $EUID -eq 0 ]] || { echo "uruchom przez sudo"; exit 1; }
STATE=/var/lib/iot-lab/toggle.state; mkdir -p "$(dirname "$STATE")" "$ROOT/zadanie-03/dowody"
TOGGLE=/usr/local/sbin/periph-toggle.sh
[[ -x $TOGGLE ]] || { echo "brak $TOGGLE (instaluje go gentoo-rpi5-flash.sh)"; exit 1; }

present() { # zwraca 0, gdy peryferium jest widoczne w systemie
  case "$1" in
    i2c)   test -e /dev/i2c-1 ;;   # i2c-1 = GPIO2/3 (i2c_arm); i2c-13/14 to DDC HDMI i są zawsze
    spi)   ls /dev/spidev* >/dev/null 2>&1 ;;
    bt)    ls /sys/class/bluetooth/hci* >/dev/null 2>&1 ;;
    wifi)  ip link show wlan0 >/dev/null 2>&1 ;;
    audio) aplay -l 2>/dev/null | grep -qi 'card' ;;
    *) return 2 ;;
  esac
}
snap() { # <etykieta> -> zrzut DT (jeśli jest dtc) + konfiguracja boot
  local tag="$1"
  grep -vE '^\s*(#|$)' /boot/config.txt /boot/firmware/config.txt 2>/dev/null > "$DIR/config-$tag.txt"
  if command -v dtc >/dev/null 2>&1; then dtc -I fs -O dts -o "$DIR/dt-$tag.dts" /proc/device-tree 2>/dev/null; fi
  { echo "present($P)=$(present "$P" && echo yes || echo no)"; } >> "$LOG"
}
note() { echo "[$(date -u +%T)] $*" | tee -a "$LOG"; }

cmd="${1:-}"
if [[ "$cmd" == start ]]; then
  P="${2:-}"; present "$P"; [[ $? -ne 2 ]] || { echo "nieznane peryferium: $P"; exit 1; }
  DIR="$ROOT/zadanie-03/dowody/toggle-$P-$(date -u +%Y%m%d-%H%M%S)"; mkdir -p "$DIR"; LOG="$DIR/toggle.log"
  printf 'P=%s\nDIR=%s\nPHASE=1\n' "$P" "$DIR" > "$STATE"
  note "FAZA 0: stan wyjściowy"; present "$P" && note "peryferium '$P' WIDOCZNE (oczekiwane przed wyłączeniem)" || { note "peryferium '$P' NIEWIDOCZNE na starcie - włącz je najpierw ($TOGGLE $P on) i zrestartuj"; rm -f "$STATE"; exit 1; }
  snap before; "$TOGGLE" "$P" off | tee -a "$LOG"
  note "ZRESTARTUJ teraz (sudo reboot), potem: sudo bash $0 continue"; exit 0
fi
if [[ "$cmd" == continue ]]; then
  [[ -r $STATE ]] || { echo "brak stanu - zacznij od: start <peryferium>"; exit 1; }
  # shellcheck disable=SC1090
  . "$STATE"; LOG="$DIR/toggle.log"
  case "$PHASE" in
  1) note "FAZA 1: po wyłączeniu przez DT"
     snap off
     if present "$P"; then note "FAIL: '$P' nadal widoczne po wyłączeniu (czy wykonano pełny restart?)"; exit 1; fi
     note "PASS: '$P' zniknęło po zmianie konfiguracji DT"
     [[ -f "$DIR/dt-before.dts" && -f "$DIR/dt-off.dts" ]] && { diff "$DIR/dt-before.dts" "$DIR/dt-off.dts" > "$DIR/dt-before-vs-off.diff"; note "diff DT: $(grep -c '^[<>]' "$DIR/dt-before-vs-off.diff") linii różnicy -> dt-before-vs-off.diff"; }
     "$TOGGLE" "$P" on | tee -a "$LOG"; sed -i 's/^PHASE=.*/PHASE=2/' "$STATE"
     note "ZRESTARTUJ ponownie, potem: sudo bash $0 continue"; ;;
  2) note "FAZA 2: po ponownym włączeniu"
     snap on
     if present "$P"; then note "PASS: '$P' znów widoczne - cykl wyłącz/włącz zakończony"; else note "FAIL: '$P' nie wróciło"; exit 1; fi
     [[ -f "$DIR/dt-off.dts" && -f "$DIR/dt-on.dts" ]] && { diff "$DIR/dt-off.dts" "$DIR/dt-on.dts" > "$DIR/dt-off-vs-on.diff"; note "diff DT: $(grep -c '^[<>]' "$DIR/dt-off-vs-on.diff") linii -> dt-off-vs-on.diff"; }
     /usr/local/sbin/peripherals-test.sh >/dev/null 2>&1; cp /var/log/peripherals-report.txt "$DIR/report-after.txt" 2>/dev/null
     rm -f "$STATE"; note "GOTOWE. Dowód: $DIR (dołącz do evidence, opisz w notatce)"; ;;
  esac
  exit 0
fi
sed -n '2,8p' "$0"; exit 1
