#!/usr/bin/env bash
# Dodaje meta-swupdate (scarthgap) i meta-rpi5-ota do istniejącego builda Yocto. Nic nie instaluje w systemie.
#   tools/integrate.sh <katalog-poky> <katalog-build>     (po `source oe-init-build-env <build>` też zadziała bitbake-layers)
set -euo pipefail
POKY="$(realpath "${1:?katalog poky}")"; BUILD="$(realpath "${2:?katalog build}")"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
[ -d "$POKY/meta-swupdate" ] || git clone -b scarthgap https://github.com/sbabic/meta-swupdate.git "$POKY/meta-swupdate"
# shellcheck disable=SC1091
. "$POKY/oe-init-build-env" "$BUILD" >/dev/null
for l in "$POKY/meta-swupdate" "$HERE/meta-rpi5-ota"; do bitbake-layers add-layer "$l" || true; done
grep -q 'conf/ota.inc' conf/local.conf || printf '\n# --- OTA (zadanie 6) ---\nrequire conf/ota.inc\n' >> conf/local.conf
echo "Gotowe. Dalej: source <(tools/gen-dev-signing-key.sh ~/ota-keys); cp ~/ota-keys/public.crt $HERE/meta-rpi5-ota/recipes-support/swupdate-keys/files/;"
echo "bitbake core-image-ota rpi5-update   # .wic do flashowania + podpisany .swu"
