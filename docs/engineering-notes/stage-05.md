# Engineering Note 05 — LUKS: polityka PCR, sealing i recovery

- **Powiązany etap:** LUKS + TPM sealing
- **Data:** 2026-11-26

## Kontekst i cel

Szyfrowanie partycji danych (dm-crypt/LUKS) z kluczem zapieczętowanym w TPM pod polityką PCR i odzyskiwaniem passphrase.

## Decyzje projektowe

- Klucz LUKS zapieczętowany w TPM; odblokowanie tylko przy zgodnych PCR, w przeciwnym razie odmowa i ręczny passphrase odzyskiwania.
- Wybór PCR ma kompromis: im więcej PCR, tym ściślejsza ochrona, ale częstszy re-sealing po aktualizacji. Slot A/B i cmdline (etap 06) wpływają na pomiary.
- Procedura aktualizacji: po wdrożeniu nowego obrazu re-sealing pod nowe wartości PCR, najlepiej z poziomu zweryfikowanego systemu.

## Rozważone alternatywy

Sealing do PCR 7 (Secure Boot) — nie dotyczy RPi bez UEFI Secure Boot. Klucz w pliku na dysku — odrzucone (brak związku ze stanem rozruchu). Polityki PCR z podpisem autoryzującym (`PolicyAuthorize`) zamiast stałych wartości PCR — kandydat dla łatwiejszych aktualizacji.

## Mini threat model — 3 zdania

1. **Zasoby i wpływ:** Dane na partycji danych (klucze, certyfikaty, konfiguracja) są wartościowe, a ich ujawnienie przy kradzieży karty lub urządzenia jest poważne.
2. **Aktor zagrożenia i ścieżka ataku:** Atakujący z fizycznym dostępem kopiuje nośnik albo modyfikuje rozruch (np. cmdline), aby odblokować wolumen w kontrolowanym środowisku.
3. **Zabezpieczenia i ryzyko resztkowe:** Zapieczętowanie klucza pod polityką PCR blokuje odblokowanie po zmianie rozruchu, a passphrase odzyskiwania pozostaje ryzykiem resztkowym, jeśli jest słabe lub źle przechowywane.

## Weryfikacja i dowody

Wszystkie kryteria mają dowody: [Dowody · etap 05](../evidence/stage-05.md).

- RPi5 + TPM: LUKS2, polityka `sha256:0,1,4,5,7`, `UNLOCKED(current)` bez hasła. Bezpieczny negatyw (`tpm2_pcrextend` PCR5) daje `LOCKED`. Działają recovery passphrase i re-sealing (`next`, PCR `ZGODNE`), a z niezaufanego stanu aktualizacja jest odrzucana. Licznik DA = 0.
- HOST (swtpm): 16 scenariuszy PASS, w tym zmiana kernela, `cmdline.txt` i `config.txt` oraz pełny update z nowym kernelem i rollbackiem.
- Pierwotny błąd (brak odmowy) wynikał z braku pomiaru rozruchu na RPi5 i został usunięty przez `measured-boot.service`.

## Demo (30 min)

1. RPi5: `lab-verify 5`, stan LUKS2 i polityka PCR (4 min).
2. Pozytyw: restart → `UNLOCKED` bez hasła (3 min).
3. Negatyw: `tpm2_pcrextend` PCR5 → `LOCKED` → recovery passphrase (6 min).
4. Update: `luks-tpm-update prepare` → `status` = `ZGODNE` (4 min).
5. HOST (swtpm): zmiana kernela i `cmdline.txt`, re-seal (`verify.sh host`) (5 min).
6. Pytania (8 min).

## Pytania „dlaczego tak"

**1. Dlaczego pieczętujesz PCR 0,1,4,5,7 — co by dały sam PCR 7 i wszystkie 0–7?**

PCR 0/1 obejmują firmware i jego konfigurację, 4 bootloader/kernel, 5 jego konfigurację (cmdline), 7 stan Secure Boot. Sam PCR 7 nie wykryłby podmiany kernela ani zmiany cmdline, a wszystkie 0–7 powodowałyby fałszywe blokady przy nieistotnych zmianach (np. PCR 2/3/6, które na tej platformie nie niosą stabilnej informacji). Zestaw 0,1,4,5,7 to kompromis między wykrywalnością a odpornością na szum.

**2. Co dzieje się z danymi, gdy TPM jest wyczyszczony lub płytka uszkodzona?**

Klucz zapieczętowany w TPM przestaje być dostępny, więc dane da się odzyskać wyłącznie przez drugi slot LUKS z passphrase. Dlatego passphrase recovery jest obowiązkowe i musi być przechowywane poza urządzeniem (np. w sejfie/menedżerze haseł), a jego użycie testujemy w scenariuszu negatywnym.

**3. Dlaczego re-sealing robisz przed restartem i jak to rozwiązuje aktualizację kernela?**

Po aktualizacji PCR przyjmą nowe wartości, więc stara polityka odmówiłaby odblokowania. `prepare` przewiduje nowe wartości PCR dla kolejnego rozruchu i pieczętuje klucz pod nie (slot `next`), więc po restarcie system odblokowuje się sam; przy rollbacku zostaje stary slot. Bez tego każda aktualizacja kończyłaby się ręcznym recovery.

**4. Co zrobi atakujący z rootem przy pomiarze w userspace?**

Może odtworzyć zaufane wartości PCR (rozszerzyć je znanymi skrótami) i wymusić odblokowanie, bo TPM sprawdza tylko aktualny stan PCR, a nie pochodzenie pomiarów. Na platformie z mierzącym firmware pomiary powstają przed startem OS i root ich nie podrobi, więc polityka ma realną moc ochronną.

## Wnioski i dalsze działania

- Hipoteza potwierdzona: firmware RPi5 nie mierzy rozruchu (baseline PCR = 0). Pomiar przeniesiono do `measured-boot.service`, a sealing oparto na PCR 0,1,4,5,7. Test odmowy przechodzi.
- Re-sealing jest częścią procedury aktualizacji: `luks-tpm-update prepare` → restart → odblokowanie przez `next`. Stara polityka zostaje na rollback.
- Ryzyko resztkowe: pomiar w userspace (S05-H16). Kandydatem na przyszłość jest `PolicyAuthorize` (podpisane polityki) zamiast stałych wartości PCR, co uprości aktualizacje we flocie.

## Źródła

cryptsetup/LUKS2, systemd-cryptenroll, tpm2-tools (tpm2_policypcr, tpm2_create), TCG PC Client PCR usage.
