<div class="lab-hero lab-term" markdown="0">
  <div class="lab-term__line"><span class="lab-term__p">$</span> cat vision.txt</div>
  <div class="lab-term__out">Od Linuxa i sprzętu do bezpiecznego urządzenia embedded gotowego na środowisko produkcyjne.</div>
  <div class="lab-term__line"><span class="lab-term__p">$</span> status --author</div>
  <div class="lab-term__out lab-term__ok">● PROJEKT W TOKU · AUTOR: DAMIAN RECLAF<span class="lab-term__cur">_</span></div>
</div>

<!-- stages:progress -->

!!! success "Zaliczone etapy"
    **01 · Gentoo VM**, **04 · Yocto + measured boot + TEE + PKCS#11** i **05 · LUKS + TPM sealing** mają komplet dowodów z VM, z Raspberry Pi 5 z fizycznym TPM i z QEMU ARMv8. Zobacz [Dowody](evidence/index.md).

<div class="lab-grid" markdown="0">
  <a class="lab-card" href="roadmap/"><span class="lab-card__n">01</span><strong>Mapa ścieżki</strong><small>13 etapów, statusy i postęp</small></a>
  <a class="lab-card" href="tasks/01-gentoo-vm/"><span class="lab-card__n">02</span><strong>Etapy</strong><small>Zakres i kryteria każdego zadania</small></a>
  <a class="lab-card" href="verification/"><span class="lab-card__n">03</span><strong>Weryfikacja</strong><small>HOST → VM → RPi5 dla etapów 01–07</small></a>
  <a class="lab-card" href="evidence/"><span class="lab-card__n">04</span><strong>Dowody</strong><small>Logi z VM, RPi5 + TPM i QEMU</small></a>
  <a class="lab-card" href="engineering-notes/"><span class="lab-card__n">05</span><strong>Notatki</strong><small>Decyzje, alternatywy, threat model</small></a>
  <a class="lab-card" href="scripts/"><span class="lab-card__n">06</span><strong>Skrypty</strong><small>Instalatory, profile i skutki uboczne</small></a>
</div>
