#!/usr/bin/env python3
"""Baut die beiden Tour-Seiten zu E04 Paket 5 (Hinweis E-34): neu/saisonplanung.html (Vereinsadmins) und
neu/geplante-wechsel.html (Trainer und Mannschaftsadmins). Vorlage und Bedienung wie Teambildung (../e06-tour/tour_template.html).
Aufruf aus dem Repo-Ordner: node docs/prod-release/e04-p5-tour/coach.cjs && python3 docs/prod-release/e04-p5-tour/build_tour.py"""
import html, json, pathlib
HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
TEMPLATE = (HERE.parent / 'e06-tour' / 'tour_template.html').read_text(encoding='utf-8')
for name, tour in json.loads((HERE / 'steps.json').read_text(encoding='utf-8')).items():
    steps, n = tour['steps'], len(tour['steps'])
    def alt(i, s):
        return html.escape(f'Schritt {i+1} von {n}: {s["title"]}. ' .strip() + ' ' + (s.get('text', '') + ''.join(f' {a}: {b}' for _, a, b in s.get('list', []))).strip(), quote=True)
    def img(i, s, theme):
        return (f'<img class="{"l" if theme == "light" else "d"}" src="{name}/{i+1}_{theme}.webp" width="702" height="1368" '
                f'alt="{alt(i, s)}"{"" if i == 0 else " loading=" + chr(34) + "lazy" + chr(34)}>')
    slides = ''.join(f'<li class="slide" aria-roledescription="Folie" aria-label="Schritt {i+1} von {n}">{img(i, s, "light")}{img(i, s, "dark")}</li>' for i, s in enumerate(steps))
    dots = ''.join(f'<button type="button" class="dot" aria-label="Schritt {i+1}"></button>' for i in range(n))
    out = TEMPLATE
    for old, new in (('Neu in KADAssist: Teams nach Stärke', 'Neu in KADAssist: ' + tour['page'].removeprefix('Neu: ')), ('Neu: Teams nach Stärke', tour['page'])):
        assert old in out, old
        out = out.replace(old, html.escape(new))
    out = out.replace('{{SLIDES}}', slides).replace('{{DOTS}}', dots).replace('{{N}}', str(n))
    (ROOT / 'neu' / f'{name}.html').write_text(out, encoding='utf-8')
    print(f'neu/{name}.html', len(out), 'Zeichen')
