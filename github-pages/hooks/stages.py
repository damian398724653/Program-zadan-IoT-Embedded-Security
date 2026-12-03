"""Status etapów -> plakietki, tabele i pasek postępu (jedno źródło prawdy: front matter w github-pages/docs/tasks/*.md).

state: success | in-progress | not-started
Postęp % = (SUCCESS + 0.5 * IN PROGRESS) / liczba etapów.
"""
import glob
import os
import re

import yaml

LABEL = {"success": "SUCCESS", "in-progress": "IN PROGRESS", "not-started": "NOT STARTED"}
GROUP_ORDER = ["Fundament", "Rdzeń", "Produkcja", "Sprzęt przemysłowy"]
_stages = {}


def _load(docs_dir):
    _stages.clear()
    for f in sorted(glob.glob(os.path.join(docs_dir, "tasks", "*.md"))):
        txt = open(f, encoding="utf-8").read()
        m = re.match(r"---\n(.*?)\n---\n(.*)", txt, re.S)
        if not m:
            continue
        meta = yaml.safe_load(m.group(1))
        title = re.search(r"^# (?:\d+ · )?(.+)$", m.group(2), re.M).group(1)
        n = int(meta["stage"])
        if meta["state"] not in LABEL:
            raise ValueError(f"{f}: nieznany status {meta['state']!r} (dozwolone: {', '.join(LABEL)})")
        _stages[n] = dict(meta, title=title, file=os.path.basename(f))


def on_pre_build(config):
    _load(config["docs_dir"])


def badge(status):
    return f'<span class="lab-badge lab-badge--{status}">{LABEL[status]}</span>'


def stats():
    c = {k: sum(1 for s in _stages.values() if s["state"] == k) for k in LABEL}
    total = len(_stages)
    pct = round(100 * (c["success"] + 0.5 * c["in-progress"]) / total) if total else 0
    return c, total, pct


def progress_html():
    c, total, pct = stats()
    w = lambda k: 100 * c[k] / total
    return (
        '<div class="lab-progress">'
        f'<div class="lab-progress__head"><strong data-count="{pct}">{pct}%</strong><span>ukończenia programu</span></div>'
        '<div class="lab-progress__bar" role="progressbar" '
        f'aria-valuenow="{pct}" aria-valuemin="0" aria-valuemax="100">'
        f'<i class="s" style="width:{w("success"):.2f}%"></i>'
        f'<i class="p" style="width:{w("in-progress"):.2f}%"></i></div>'
        '<div class="lab-progress__legend">'
        f'<span class="lab-badge lab-badge--success">SUCCESS {c["success"]}</span>'
        f'<span class="lab-badge lab-badge--in-progress">IN PROGRESS {c["in-progress"]}</span>'
        f'<span class="lab-badge lab-badge--not-started">NOT STARTED {c["not-started"]}</span>'
        f'<small>{total} etapów · IN PROGRESS liczy się jako 50%</small></div></div>'
    )


def summary_html():
    c, total, pct = stats()
    return (f'<p class="lab-summary"><strong>{pct}%</strong> programu · '
            f'<span class="lab-badge lab-badge--success">SUCCESS {c["success"]}</span> '
            f'<span class="lab-badge lab-badge--in-progress">IN PROGRESS {c["in-progress"]}</span> '
            f'<span class="lab-badge lab-badge--not-started">NOT STARTED {c["not-started"]}</span> '
            f'· <a href="../">Dashboard</a></p>')


def roadmap_html():
    out = []
    for g in GROUP_ORDER:
        rows = [(n, s) for n, s in sorted(_stages.items()) if s["group"] == g]
        if not rows:
            continue
        nums = f"{rows[0][0]:02d}–{rows[-1][0]:02d}" if len(rows) > 1 else f"{rows[0][0]:02d}"
        out.append(f"### {g} · {nums}\n\n| Etap | Zakres | Status |\n|---:|---|---|")
        for n, s in rows:
            out.append(f"| {n:02d} | [{s['title']}](../tasks/{s['file']}) | {badge(s['state'])} |")
        out.append("")
    return "\n".join(out)


# Opisy plików dowodowych (dopasowanie po wzorcu nazwy).
EVIDENCE_DESC = [
    (r"^verify-host-", "Przebieg weryfikacji · poziom HOST (symulacja: swtpm / SoftHSM)"),
    (r"^verify-vm-", "Przebieg weryfikacji · poziom VM"),
    (r"^verify-rpi5-", "Przebieg weryfikacji · poziom RPi5"),
    (r"^CRITERIA-", "Mapowanie: kryteria programu → kontrole → pliki"),
    (r"^snapshot-", "Snapshot stanu systemu (uname, profil, USE, montowania)"),
    (r"^pcr-snapshots", "PCR 0–7 z kolejnych startów po odcięciu zasilania (powtarzalność)"),
    (r"^pkcs11-tpm", "Klucz w TPM + podpis przez PKCS#11 + weryfikacja OpenSSL"),
    (r"^pkcs11-optee", "OP-TEE: sterownik, Trusted Applications, token PKCS#11 TA"),
    (r"^xtest", "OP-TEE xtest (regression + pkcs11)"),
    (r"^positive", "Pozytyw: auto-unlock LUKS przy nienaruszonym łańcuchu"),
    (r"^negative", "Negatyw: odmowa unseal po zmianie pomiaru"),
    (r"^recovery", "Recovery: odblokowanie passphrase"),
    (r"^update-refused", "Negatyw: odmowa aktualizacji z niezaufanego stanu"),
    (r"^update", "Aktualizacja z re-sealingiem (polityka next)"),
    (r"^da-lockout", "Licznik dictionary-attack TPM po testach negatywnych"),
    (r"^model-bootlogic", "Model logiki A/B + bootcount + rollback (symulacja)"),
    (r"^test-signing", "Podpis CMS sw-description: poprawny / zmieniony / obcy / brak"),
    (r"^local-test", "PKI end-to-end: CA, mTLS REST/MQTT, rotacja, rewokacja"),
    (r"^restart-ssh", "Twardy restart: nowy boot_id, SSH działa bez interakcji"),
    (r"^zasilanie", "Zasilanie: brak undervoltage (dmesg, hwmon)"),
    (r"^dlaczego-binhost", "Uzasadnienie binhosta (własne słowa)"),
    (r"^functional-proof", "Dowody funkcjonalne: USB, GPIO, I2C, SPI, audio, HDMI"),
    (r"^wifi-scan", "Skan WiFi: sieci 2.4 GHz i 5 GHz"),
    (r"^toggle-", "Wyłączenie i włączenie peryferium przez DT (log, config, diff DT)"),
]
IMG_EXT = (".png", ".jpg", ".jpeg", ".webp", ".gif", ".svg")


def _describe(name):
    for pat, desc in EVIDENCE_DESC:
        if re.search(pat, name):
            return desc
    return ""


def _readme_criteria(ev_dir):
    """Z dowody/README.md: linia 'Kryteria: ...' i mapa plik -> (kryteria, opis)."""
    path = os.path.join(ev_dir, "README.md")
    if not os.path.exists(path):
        return "", {}
    legend, rows = "", {}
    for line in open(path, encoding="utf-8"):
        if line.startswith("Kryteria:"):
            legend = line.strip()
        cells = [c.strip() for c in line.strip().strip("|").split("|")] if line.startswith("| `") else []
        if len(cells) == 3:
            for name in re.findall(r"`([^`]+)`", cells[0]):
                rows[name.rstrip("/")] = (cells[1], cells[2])
    return legend, rows


def evidence_md(n, state, config):
    nn = f"{n:02d}"
    # mkdocs.yml leży w github-pages/, foldery zadań w katalogu głównym repo
    root = os.path.dirname(os.path.dirname(os.path.abspath(config.config_file_path)))
    blob = config["repo_url"].rstrip("/") + "/blob/main/"
    tree = blob.replace("/blob/", "/tree/")
    # etapy 01-05: zadanie-NN/dowody; etapy jeszcze nieprzeniesione: github-pages/evidence/stage-NN
    task = os.path.isdir(os.path.join(root, f"zadanie-{nn}"))
    ev_rel = f"zadanie-{nn}/dowody" if task else f"github-pages/evidence/stage-{nn}"
    ev_dir = os.path.join(root, *ev_rel.split("/"))
    files = sorted(f for f in os.listdir(ev_dir) if f != "README.md" and not f.startswith(".")) \
        if os.path.isdir(ev_dir) else []
    shots_dir = os.path.join(config["docs_dir"], "evidence", f"stage-{nn}")
    shots = sorted(f for f in os.listdir(shots_dir) if f.lower().endswith(IMG_EXT)) \
        if os.path.isdir(shots_dir) else []
    page = os.path.exists(os.path.join(config["docs_dir"], "evidence", f"stage-{nn}.md"))

    out = ["## Dowody", ""]
    if files:
        if page:
            link = f" · folder w repo: [`zadanie-{nn}/`]({tree}zadanie-{nn}/)" if task else ""
            out += [f"Logi: **[Dowody · etap {nn}](../evidence/stage-{nn}.md)**{link}.", ""]
        legend, crit = _readme_criteria(ev_dir)
        if legend:
            out += [legend.replace("](../notatka.md)", f"]({blob}zadanie-{nn}/notatka.md)"), ""]
            out += ["| Plik | Kryt. | Co dowodzi |", "|---|---|---|"]
        else:
            out += ["| Plik | Co dowodzi |", "|---|---|"]
        for f in files:
            link = f"[`{f}`]({tree if os.path.isdir(os.path.join(ev_dir, f)) else blob}{ev_rel}/{f})"
            if legend:
                c, d = crit.get(f, ("", _describe(f)))
                out.append(f"| {link} | {c} | {d} |")
            else:
                out.append(f"| {link} | {_describe(f)} |")
        out.append("")
    else:
        out += [f"Brak zapisanych dowodów (`{ev_rel}/`).", ""]
    if shots:
        out += [f"![{f}](../evidence/stage-{nn}/{f})" + "{ loading=lazy }" for f in shots] + [""]
    return "\n".join(out)


def on_page_markdown(markdown, page, config, files):
    src = page.file.src_path.replace("\\", "/")
    if src.startswith("tasks/") and "stage" in page.meta:
        m = page.meta
        kicker = (f'<div class="lab-kicker">STAGE {int(m["stage"]):02d} // {m["level"]} // '
                  f'{badge(m["state"])}</div>')
        markdown = markdown.replace("<!-- stage-kicker -->", kicker)
        markdown = markdown.replace("<!-- stage-evidence -->", evidence_md(int(m["stage"]), m["state"], config))
    markdown = markdown.replace("<!-- stages:progress -->", progress_html())
    markdown = markdown.replace("<!-- stages:summary -->", summary_html())
    markdown = markdown.replace("<!-- stages:roadmap -->", roadmap_html())
    return markdown
