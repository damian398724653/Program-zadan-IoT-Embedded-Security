# Weryfikacja 02 · Gentoo na Raspberry Pi 5

!!! success "Wynik: SUCCESS · RPi5 PASS 15 / FAIL 0"
    [Dowody · etap 02](../evidence/stage-02.md)

## Plan testów

Firmware, DT i kernel są specyficzne dla płytki, więc od razu RPi5. QEMU nie jest tu wiarygodny.

| Poziom | Po co | Polecenie |
|---|---|---|
| HOST | zdalny dostęp SSH z PC | `bash verification/stage-02/verify.sh host` |
| VM | pominięte — nie odwzorowuje płytki | — |
| RPi5 | **tu zdajesz** | `sudo bash verification/stage-02/verify.sh rpi5` |

## Kryteria i dowody

| # | Kryterium | Dowody |
|---|---|---|
| C1 | System **bootuje na płytce** | S02-R1 … R4, R16 |
| C2 | **Cross-kompilacja (crossdev lub binhost)** zamiast kompilowania wszystkiego na RPi — umie wyjaśnić dlaczego | S02-R12 … R15, R17 |
| C3 | Dostęp po **SSH, konto nie-root, porządek w systemie** | S02-H5 … H8, S02-R5 … R11 |

??? abstract "Poziom 1 — HOST"
    | ID | Co dowodzi | Jak | Oczekiwany wynik |
    |---|---|---|---|
    | S02-H1, S02-H2 | Instalator karty poprawny | `bash -n`, `shellcheck` | PASS |
    | S02-H3 | Instalator używa binhosta | statycznie: `getbinpkg` | PASS |
    | S02-H4 | Instalator blokuje roota po SSH i tworzy konto nie-root | statycznie | PASS |
    | S02-H5 | **SSH kluczem** z hosta na konto nie-root | `PI_SSH=… verify.sh host` | `uname -a` płytki (aarch64) |
    | S02-H6 | Konto zdalne ≠ root | `ssh … id -u` | ≠ 0 |
    | S02-H7 | Root po SSH **odrzucony** | `ssh root@host` | `Permission denied` |
    | S02-H8 | Hasła po SSH wyłączone | próba logowania hasłem | odmowa nie wymienia `password` (WARN, gdy świadomie włączone) |
    | S02-H9 | Notatka: binhost vs crossdev + threat model | automat | PASS |
    | S02-H10 | Demo | [Notatka → Demo](../engineering-notes/stage-02.md#demo-30-min) | nagranie |

??? abstract "Poziom 2 — RPi5"
    | ID | Co dowodzi | Polecenie | Oczekiwany wynik |
    |---|---|---|---|
    | S02-R1 | To jest RPi 5 | `tr -d '\0' </proc/device-tree/model` | „Raspberry Pi 5 …" |
    | S02-R2 | Userland ARM64 | `uname -m` | `aarch64` |
    | S02-R3 | Gentoo | `/etc/gentoo-release` | istnieje |
    | S02-R4 | Kernel i cmdline | `uname -r; cat /proc/cmdline` | do evidence |
    | S02-R5 | Konto nie-root w `wheel` | `id <user>` | UID ≥ 1000, grupa `wheel` |
    | S02-R6 | Root zablokowany | `passwd -S root` | stan `L` |
    | S02-R7 | sshd działa | `rc-service sshd status` | started |
    | S02-R8 | Polityka sshd | `sshd -T \| grep -iE 'permitrootlogin\|passwordauth\|pubkey'` | `permitrootlogin no` |
    | S02-R9 | Brak padniętych usług | `rc-status --crashed` | pusto |
    | S02-R10 | Czas | `rc-service chronyd status` | started (WARN) |
    | S02-R11 | Zasilanie | `vcgencmd get_throttled`, a bez niego `dmesg` + `hwmon in0_lcrit_alarm` | brak undervoltage (WARN) |
    | S02-R12 | Binhost skonfigurowany | `ls /etc/portage/binrepos.conf/` | plik z binhostem |
    | S02-R13 | `getbinpkg` aktywne | `portageq envvar FEATURES` | zawiera `getbinpkg` |
    | S02-R14 | **Dowód, że nie kompilowano na płytce** | liczba pakietów z `BINPKGMD5` w `/var/db/pkg` | „z binhosta: N z M", N > 0 |
    | S02-R15 | Brak śladów kompilacji | `ls /var/tmp/portage` | puste (WARN) |
    | S02-R16 | Zimny restart | odetnij zasilanie, włącz | SSH z hosta wraca bez interakcji — zapisz log |
    | S02-R17 | Wyjaśnienie „dlaczego" | automat: uzasadnienie binhost w notatce; na demo ustnie | [Notatka → Pytania](../engineering-notes/stage-02.md#pytania-dlaczego-tak) |

    !!! note "Jak zrozumieć S02-R14"
        Portage zapisuje `BINPKGMD5` dla pakietów zainstalowanych z binarki. Stosunek N do M to namacalny dowód „binhost zamiast kompilacji na RPi". Pakiety zbudowane lokalnie (np. własny kernel) tego pliku nie mają — to normalne.

??? abstract "Testy negatywne"
    - Wpisz złe hasło / spróbuj `ssh root@…` — S02-H7/H8 muszą się nie udać.
    - Odłącz Ethernet na 1 min i podłącz — usługi wracają bez interwencji (porządek w systemie).
