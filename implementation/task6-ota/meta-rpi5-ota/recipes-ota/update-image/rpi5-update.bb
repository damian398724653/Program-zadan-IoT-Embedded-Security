SUMMARY = "Podpisany pakiet aktualizacji .swu (rootfs core-image-ota)"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"
inherit swupdate
SRC_URI = "file://sw-description file://ota-check-rollback"
SWUPDATE_IMAGES = "core-image-ota"
SWUPDATE_IMAGES_FSTYPES[core-image-ota] = ".ext4.gz"
# podpis sw-description przez PKCS#11: patrz conf/ota.inc (SWUPDATE_SIGNING = "CUSTOM")
COMPATIBLE_MACHINE = "raspberrypi5"
