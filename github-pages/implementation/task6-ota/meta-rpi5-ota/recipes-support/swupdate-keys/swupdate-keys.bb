SUMMARY = "Klucz publiczny (certyfikat) do weryfikacji podpisu .swu - wkompilowany w obraz"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"
# files/public.crt generuje tools/gen-dev-signing-key.sh (SoftHSM) albo kopiujesz cert klucza z TPM
SRC_URI = "file://public.crt"
S = "${WORKDIR}"
do_install() {
    install -d ${D}${sysconfdir}/swupdate
    install -m 0644 ${WORKDIR}/public.crt ${D}${sysconfdir}/swupdate/public.crt
}
FILES:${PN} = "${sysconfdir}/swupdate/public.crt"
