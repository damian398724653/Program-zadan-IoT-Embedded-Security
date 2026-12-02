SUMMARY = "Obraz produkcyjny z OTA (SWUpdate), TPM, PKCS#11, mTLS"
LICENSE = "MIT"
# Jeśli masz już własny obraz (core-image-tpm-tee / obraz z setup-yocto-secure.sh) - zamień poniższy require na swój
# i zostaw tylko IMAGE_INSTALL z sekcji OTA.
require recipes-core/images/core-image-minimal.bb
IMAGE_FEATURES += "ssh-server-openssh"
IMAGE_INSTALL:append = " \
    swupdate \
    libubootenv-bin \
    ota-tools swupdate-keys \
    tpm2-tools tpm2-tss tpm2-pkcs11 tpm2-pkcs11-tools libp11 opensc openssl-bin \
    mosquitto-clients curl e2fsprogs-resize2fs \
"
# /data musi istnieć jako punkt montowania; jest osobną partycją (wic), nie jest nadpisywana przez OTA
ROOTFS_POSTPROCESS_COMMAND += "ota_fstab;"
ota_fstab() {
    echo "LABEL=data   /data  ext4  defaults,nofail  0 2" >> ${IMAGE_ROOTFS}${sysconfdir}/fstab
    echo "/dev/mmcblk0p1 /boot vfat defaults,nofail 0 2" >> ${IMAGE_ROOTFS}${sysconfdir}/fstab
    install -d ${IMAGE_ROOTFS}/data
    echo "OTA_VERSION=${OTA_VERSION}"                   >  ${IMAGE_ROOTFS}${sysconfdir}/ota-release
    echo "OTA_ROLLBACK_COUNTER=${OTA_ROLLBACK_COUNTER}" >> ${IMAGE_ROOTFS}${sysconfdir}/ota-release
}
