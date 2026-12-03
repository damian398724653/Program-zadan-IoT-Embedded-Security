# github-pages/

Wszystko poza folderami zadań. Źródła portalu <https://damian398724653.github.io/Program-zadan-IoT-Embedded-Security/>. Portal buduje się automatycznie po każdym pushu na `main` (workflow `Deploy documentation`).

| Plik / folder | Zawartość |
|---|---|
| `docs/` | strony portalu: etapy, procedury weryfikacji, dowody, notatki, skrypty |
| `hooks/stages.py` | statusy, pasek postępu i tabele dowodów generowane przy buildzie |
| `mkdocs.yml` | konfiguracja MkDocs Material |
| `requirements.txt` | wersje pakietów do builda |
| `verification/` | wspólna biblioteka weryfikacji (`lib.sh`, `lib-tpm.sh`, `run-all.sh`, `status.sh`) oraz skrypty etapów 06–07 |
| `evidence/` | dowody etapów 06–07 (w toku) |
| `implementation/` | kod etapów 06–07 (w toku): OTA i PKI |
| `scripts/` | kontrole repo uruchamiane przez `make` i CI |

Portal nie ma własnych kopii logów ani notatek. Strony wstawiają pliki z folderów `zadanie-NN/` (`dowody/`, `notatka.md`), więc treść na GitHubie i w portalu jest ta sama.

Podgląd lokalny (z katalogu głównego repo):

```bash
python3 -m venv .venv && source .venv/bin/activate
python3 -m pip install -r github-pages/requirements.txt
make serve
```
