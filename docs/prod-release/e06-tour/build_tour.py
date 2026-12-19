#!/usr/bin/env python3
"""Baut die Tour-Seite neu/teambildung.html (E06, Hinweis E-34): nur Bilder in einem Slider.
Alle Erklärungen stehen im Bild (Hervorhebung + Sprechblase). Bilder und Texte erzeugt coach.cjs aus steps.json.
Der Text jedes Schritts steht zusätzlich als Bildbeschreibung (alt) für Screenreader.
Aufruf aus dem Repo-Ordner: node docs/prod-release/e06-tour/coach.cjs && python3 docs/prod-release/e06-tour/build_tour.py
Die Seite lädt nichts von fremden Servern. Farben, Größen und Abstände kommen aus den Tokens
(docs/design-system/tokens/tokens.css), Dark-Regeln nur über html[data-theme="dark"]."""
import html, json, pathlib
HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
STEPS = json.loads((HERE / 'steps.json').read_text(encoding='utf-8'))
TEMPLATE = (HERE / 'tour_template.html').read_text(encoding='utf-8')
e = html.escape
n = len(STEPS)

def alt(i, s):
    t = f'Schritt {i+1} von {n}: {s["title"]}. ' + s.get('text', '')
    for _, a, b in s.get('list', []):
        t += f' {a}: {b}'
    return e(t.strip(), quote=True)

def img(i, s, theme):
    lazy = '' if i == 0 else ' loading="lazy"'
    cls = 'l' if theme == 'light' else 'd'
    return f'<img class="{cls}" src="teambildung/{i+1}_{theme}.webp" width="702" height="1368" alt="{alt(i, s)}"{lazy}>'

slides = ''.join(f'<li class="slide" aria-roledescription="Folie" aria-label="Schritt {i+1} von {n}">{img(i,s,"light")}{img(i,s,"dark")}</li>' for i, s in enumerate(STEPS))
dots = ''.join(f'<button type="button" class="dot" aria-label="Schritt {i+1}"></button>' for i in range(n))
out = TEMPLATE.replace('{{SLIDES}}', slides).replace('{{DOTS}}', dots).replace('{{N}}', str(n))
(ROOT / 'neu' / 'teambildung.html').write_text(out, encoding='utf-8')
print('neu/teambildung.html', len(out), 'Bytes')
