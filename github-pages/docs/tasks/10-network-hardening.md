---
stage: 10
level: PRODUCTION
group: Produkcja
state: not-started
---
# 10 · Network hardening

**Repo:** [`github-pages/scripts/check-secrets.sh`](https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/github-pages/scripts/check-secrets.sh)

## Objectives

- Minimalny obraz systemu i audyt pakietów/usług.
- nftables z polityką default drop.
- WireGuard lub Tailscale oraz strongSwan/IPsec.

## Kryteria ukończenia

- [ ] Audyt obrazu: lista pakietów/usług **z uzasadnieniem każdej pozycji**; wszystko zbędne wycięte **w konfiguracji Yocto** (nie ręcznie na urządzeniu).
- [ ] nftables: domyślnie drop, otwarte tylko wymagane porty; przetestowane skanerem (np. nmap) z zapisanym wynikiem.
- [ ] **Wdrożone**: WireGuard lub Tailscale do urządzenia **oraz** wariant strongSwan/IPsec; notatka: kiedy który w środowisku enterprise/OT.

<!-- stage-evidence -->

