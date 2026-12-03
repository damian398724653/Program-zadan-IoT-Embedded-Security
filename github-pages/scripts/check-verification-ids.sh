#!/usr/bin/env bash
# Sprawdza, czy ID kontroli z github-pages/docs/verification/stage-NN.md istnieją w skryptach etapu (i odwrotnie):
# zadanie-NN/weryfikacja/*.sh, a dla etapów jeszcze nieprzeniesionych verification/stage-NN/*.sh.
set -u
cd "$(dirname "$0")/../.." || exit 1
rc=0
for n in 01 02 03 04 05 06 07; do
  doc=github-pages/docs/verification/stage-$n.md
  [ -f "$doc" ] || { echo "BRAK $doc"; rc=1; continue; }
  s=${n#0}
  # ID w dokumencie: S07-H1, S07-x4 (x = V lub R), z zakresami "H2 … H5" ignorujemy
  grep -o "S0$s-[HVRx][0-9]\+" "$doc" | sort -u > /tmp/ids-doc.$$
  vdir=zadanie-$n/weryfikacja; [ -d "$vdir" ] || vdir=github-pages/verification/stage-$n
  grep -vh "^vf_criterion" "$vdir"/*.sh 2>/dev/null | grep -o "S0$s-[HVR][0-9]\+" | sort -u > /tmp/ids-sh.$$
  # rozwiń x -> V i R w dokumencie
  sed -E 's/-x/-V/' /tmp/ids-doc.$$ > /tmp/ids-doc2.$$; sed -E 's/-x/-R/' /tmp/ids-doc.$$ >> /tmp/ids-doc2.$$
  sort -u /tmp/ids-doc2.$$ -o /tmp/ids-doc2.$$
  # skrypt -> dok: każde ID ze skryptu musi być w dokumencie (H bezpośrednio; V/R też przez x)
  miss=$(comm -13 /tmp/ids-doc2.$$ /tmp/ids-sh.$$ | tr '\n' ' ')
  [ -n "$miss" ] && { echo "Etap $n: ID w skryptach bez opisu w docs: $miss"; rc=1; }
  # dok -> skrypt tylko dla H (V/R mogą być rozszerzone wariantami)
  gone=$(comm -23 <(grep -- '-H' /tmp/ids-doc.$$) <(grep -- '-H' /tmp/ids-sh.$$) | tr '\n' ' ')
  [ -n "$gone" ] && { echo "Etap $n: ID w docs bez kontroli w skrypcie: $gone"; rc=1; }
  rm -f /tmp/ids-*.$$
done
[ $rc -eq 0 ] && echo "check-verification-ids: OK"
exit $rc
