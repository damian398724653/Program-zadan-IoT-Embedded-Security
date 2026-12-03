SUMMARY = "Skrypty OTA: confirm, apply, anti-rollback (licznik w TPM), watchdog"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"
SRC_URI = "file://ota-confirm file://ota-counter file://ota-check-rollback file://ota-apply \
           file://ota-tools.conf file://ota-confirm.service file://fw_env.config file://10-ota-watchdog.conf"
inherit systemd
SYSTEMD_SERVICE:${PN} = "ota-confirm.service"
SYSTEMD_AUTO_ENABLE = "enable"
do_install() {
    install -d ${D}${bindir} ${D}${sysconfdir} ${D}${systemd_system_unitdir} ${D}${sysconfdir}/systemd/system.conf.d
    install -m 0755 ${WORKDIR}/ota-confirm ${WORKDIR}/ota-counter ${WORKDIR}/ota-check-rollback ${WORKDIR}/ota-apply ${D}${bindir}/
    install -m 0644 ${WORKDIR}/ota-tools.conf ${D}${sysconfdir}/
    install -m 0644 ${WORKDIR}/fw_env.config ${D}${sysconfdir}/
    install -m 0644 ${WORKDIR}/ota-confirm.service ${D}${systemd_system_unitdir}/
    install -m 0644 ${WORKDIR}/10-ota-watchdog.conf ${D}${sysconfdir}/systemd/system.conf.d/
}
RDEPENDS:${PN} = "libubootenv-bin tpm2-tools swupdate bash"
