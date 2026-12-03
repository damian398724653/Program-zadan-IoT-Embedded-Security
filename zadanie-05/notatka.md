# Notatka · etap 05 · LUKS + TPM sealing

`/data` jest zaszyfrowane LUKS2 (`aes-xts-plain64`, 512 bit). Klucz zapieczętowałem w TPM z polityką PCR 0, 1, 4, 5 i 7, więc TPM oddaje go tylko przy niezmienionych plikach z `/boot`.

## Decyzje

- **Dwa sloty LUKS**: sekret z TPM (automatyczne odblokowanie) i hasło awaryjne. Bez hasła awaria albo wyczyszczenie TPM oznaczałoby utratę danych, dlatego hasło jest obowiązkowe i trzymam je poza urządzeniem.
- **Polityka PCR 0, 1, 4, 5, 7**: płytka, `config.txt`/DT, kernel, `cmdline.txt`, stan secure boot. Gdy któryś z tych plików się zmieni, unseal kończy się `policy check failed`, a partycję otwiera tylko hasło (recovery).
- **Test odmowy na płytce bez ruszania nośnika**: `tpm2_pcrextend` zmienił PCR5, TPM odmówił, a restart przywrócił stan. Prawdziwą zmianę kernela i `cmdline.txt` testowałem na swtpm.

## Aktualizacja i re-sealing

Po aktualizacji kernela albo konfiguracji PCR się zmienią i stara polityka zablokuje klucz. Dlatego `luks-tpm-update` przed restartem:

1. sprawdza, że bieżący stan jest zaufany (unseal `current` działa), inaczej odmawia,
2. liczy przewidywane wartości PCR dla nowych plików z `/boot`,
3. pieczętuje ten sam klucz pod nową politykę jako `next`; `current` zostaje, więc jeśli coś pójdzie źle, stara wersja dalej się odblokuje (`luks-tpm-update rollback` usuwa `next`).

Po restarcie `luks-tpm-unlock` otwiera partycję polityką `next` i sam przenosi ją na `current` (poprzednia zostaje jako `prev`). `update.log` pokazuje, że przewidywane PCR zgadzają się z żywymi (`ZGODNE`), a `update-refused-untrusted.log` odmowę z niezaufanego stanu.

Gdy zmiana `/boot` jest zamierzona, ale nie przeszła przez update (np. ręczna edycja `config.txt`): otwieram partycję hasłem (`luks-tpm-recover`), a potem `luks-tpm-reseal --now` pieczętuje nowy klucz pod bieżące PCR i usuwa stary slot TPM.

## Rozważone alternatywy

- **Klucz w pliku na nośniku**: odrzuciłem, bo kopia karty zawierałaby też klucz.
- **`PolicyAuthorize` (polityka podpisana kluczem)**: wygodniejsza przy aktualizacjach floty, bo nie trzeba przewidywać PCR. Kierunek na później.
- **Extend PCR po odblokowaniu i rootfs tylko do odczytu z dm-verity**: zamknęłyby ograniczenia opisane niżej.

## Mini threat model (3 zdania)

Kradzież karty ani jej kopia na innym urządzeniu nie ujawnią kluczy i konfiguracji z `/data`. Podmiana kernela, `config.txt` albo `cmdline.txt` zmienia PCR i blokuje automatyczne odblokowanie. Polityka nie chroni rootfs, który nie jest szyfrowany ani mierzony, ani przed rootem na działającym systemie, bo po odblokowaniu nie rozszerzam PCR i unseal można powtórzyć.
