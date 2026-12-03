SUMMARY = "Minimalny system ratunkowy (partycja rescue): sieć, ssh, swupdate - do ponownego wgrania aktualizacji"
LICENSE = "MIT"
require recipes-core/images/core-image-minimal.bb
IMAGE_FEATURES += "ssh-server-openssh"
IMAGE_INSTALL:append = " swupdate libubootenv-bin ota-tools swupdate-keys e2fsprogs"
# UWAGA: rescue NIE instaluje ota-confirm.service - tryb rescue nie zeruje bootcount.
ROOTFS_POSTPROCESS_COMMAND += "rescue_fstab;"
rescue_fstab() {
    echo "LABEL=data   /data  ext4  defaults,nofail  0 2" >> ${IMAGE_ROOTFS}${sysconfdir}/fstab
    echo "/dev/mmcblk0p1 /boot vfat defaults,nofail 0 2" >> ${IMAGE_ROOTFS}${sysconfdir}/fstab
    install -d ${IMAGE_ROOTFS}/data
    rm -f ${IMAGE_ROOTFS}${sysconfdir}/systemd/system/multi-user.target.wants/ota-confirm.service
}
