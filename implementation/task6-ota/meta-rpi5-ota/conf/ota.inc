# Dołącz do local.conf:  require conf/ota.inc   (po dodaniu warstw meta-swupdate i meta-rpi5-ota)
# --- U-Boot jako bootloader RPi5 (firmware RPi ładuje u-boot.bin, U-Boot ładuje kernel wg boot.scr) ---
RPI_USE_U_BOOT = "1"
PREFERRED_PROVIDER_u-boot-default-script = "rpi-u-boot-scr"
KERNEL_IMAGETYPE_DIRECT = "Image"
# --- SWUpdate ---
DISTRO_FEATURES:append = " systemd usrmerge"
VIRTUAL-RUNTIME_init_manager = "systemd"
DISTRO_FEATURES_BACKFILL_CONSIDERED:remove = "sysvinit"
# --- układ dysku A/B + rescue + data ---
WKS_FILE = "rpi5-ota-ab.wks.in"
IMAGE_FSTYPES:append = " wic wic.bz2 ext4.gz"
do_image_wic[depends] += "core-image-rescue:do_image_complete"
# --- wersja i licznik anti-rollback wgrywanej aktualizacji (zwiększaj przy każdym wydaniu!) ---
OTA_VERSION ?= "1.0.0"
OTA_ROLLBACK_COUNTER ?= "1"
# --- podpisywanie artefaktów przez PKCS#11 (SoftHSM teraz, TPM później) ---
SWUPDATE_SIGNING = "CUSTOM"
SWUPDATE_SIGN_TOOL = "${OTA_LAYERDIR}/../tools/sign-sw-description.sh"
# zmienne środowiskowe przekazywane do narzędzia podpisującego (BB_ENV_PASSTHROUGH_ADDITIONS w local.conf/środowisku):
BB_ENV_PASSTHROUGH_ADDITIONS:append = " OTA_PKCS11_MODULE OTA_PKCS11_URI OTA_PKCS11_PIN OTA_SIGN_CERT SOFTHSM2_CONF"
