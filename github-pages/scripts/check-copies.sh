#!/usr/bin/env bash
# Skrypty wspólne dla dwóch zadań leżą w obu folderach zadanie-NN/artefakty/. Kopie muszą być identyczne.
# Zmieniasz skrypt? Edytuj pierwszą kopię i skopiuj: cp zadanie-04/artefakty/Yocto.sh zadanie-05/artefakty/
set -u
cd "$(dirname "$0")/../.." || exit 1
rc=0
while read -r a b; do
  cmp -s "$a" "$b" || { echo "RÓŻNE KOPIE: $a != $b (cp $a $b)"; rc=1; }
done <<'L'
zadanie-02/artefakty/gentoo-rpi5-flash.sh zadanie-03/artefakty/gentoo-rpi5-flash.sh
zadanie-04/artefakty/Yocto.sh zadanie-05/artefakty/Yocto.sh
L
[ $rc -eq 0 ] && echo "check-copies: OK"
exit $rc
