---
stage: 10
level: PRODUCTION
group: Produkcja
state: not-started
---
# 10 · Network hardening

<div class="lab-source-panel">
  <div class="lab-source-panel__bar"><span class="lab-source-panel__dots"><i></i><i></i><i></i></span><span>REPOSITORY // STAGE 10</span><span class="lab-source-panel__state">SOURCE MAP</span></div>
  <div class="lab-source-panel__body">
    <div class="lab-source-panel__prompt">root@iot-lab:~/Program-zadan-IoT-Embedded-Security$ tree --links</div>
    <ul>
      <li><span class="lab-source-panel__path">github-pages/scripts/check-secrets.sh</span><a href="https://github.com/damian398724653/Program-zadan-IoT-Embedded-Security/blob/main/github-pages/scripts/check-secrets.sh" target="_blank" rel="noopener">Kontrola sekretów ↗</a></li>
    </ul>
  </div>
</div>

## Objectives

- Minimalny obraz systemu i audyt pakietów/usług.
- nftables z polityką default drop.
- WireGuard lub Tailscale oraz strongSwan/IPsec.

## Kryteria ukończenia

- [ ] Audyt obrazu: lista pakietów/usług **z uzasadnieniem każdej pozycji**; wszystko zbędne wycięte **w konfiguracji Yocto** (nie ręcznie na urządzeniu).
- [ ] nftables: domyślnie drop, otwarte tylko wymagane porty; przetestowane skanerem (np. nmap) z zapisanym wynikiem.
- [ ] **Wdrożone**: WireGuard lub Tailscale do urządzenia **oraz** wariant strongSwan/IPsec; notatka: kiedy który w środowisku enterprise/OT.

<!-- stage-evidence -->

[Notatka projektowa](../engineering-notes/stage-10.md)
