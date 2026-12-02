# O projekcie

**Twórca projektu: Damian Reclaf**

Osobista baza wiedzy i dokumentacja ścieżki IoT / Embedded Security: projektowanie, implementacja, testy i weryfikacja kolejnych etapów (od Gentoo i Yocto, przez TPM, OTA i PKI, po integrację z chmurą i HABv4).

## Środowisko testowe

- **Host:** Ubuntu 24.04.4 LTS — skrypty, build dokumentacji i poziom „HOST" weryfikacji (swtpm, SoftHSM, QEMU/KVM).
- **VM:** Gentoo (etap 01) i obrazy Yocto w QEMU.
- **Sprzęt:** Raspberry Pi 5 z TPM 2.0 (etapy 02–07).

## Stanowisko laboratoryjne

- Raspberry Pi 5 z modułem TPM 2.0 (SPI), podłączone przez adapter micro-HDMI do monitora.
- Sieć: kabel Ethernet; sterowanie przez klawiaturę oraz SSH.
- Zasilanie: oryginalny zasilacz Raspberry Pi.
