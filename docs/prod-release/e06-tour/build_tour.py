#!/usr/bin/env python3
"""Baut die Tour-Seite neu/teambildung.html (E06, Hinweis E-34).
Bilder: neu/teambildung/<schritt>_<light|dark>.webp, erzeugt mit shots.cjs (erfundene Testspieler).
Aufruf aus dem Repo-Ordner: python3 docs/prod-release/e06-tour/build_tour.py
Die Seite lädt nichts von fremden Servern. Farben, Größen und Abstände kommen aus den Tokens
(docs/design-system/tokens/tokens.css), Dark-Regeln nur über html[data-theme="dark"]."""
import html, pathlib
ROOT = pathlib.Path(__file__).resolve().parents[3]
STEPS = [
 ('1_teams_bilden', 'Teams bilden', 'Öffne ein Training und wechsle zu „Teams“. Tippe auf „Teams bilden“ – oder auf „Teams neu bilden“, wenn es schon Teams gibt.'),
 ('2_dialog_gleich', 'Einteilung wählen', 'Neu im Dialog „Wie viele Teams?“ ist das Feld „Einteilung“. „Gleich stark“ ist immer vorausgewählt. Das ist die Einteilung wie bisher.'),
 ('3_dialog_staerke', '„Nach Stärke“ antippen', 'Tippe auf „Nach Stärke“ und danach auf die Teamzahl. Erst der Tipp auf die Teamzahl bildet die Teams.'),
 ('4_hinweis', 'Team 1 ist am stärksten', 'Die Teams sind abgestuft: Team 1 am stärksten, dann absteigend. Der Hinweis bleibt stehen, auch nach dem Schließen der App und für alle Trainer Deiner Mannschaft.'),
 ('5_verschieben', 'Du entscheidest', 'Die App macht einen Vorschlag. Verschiebe Spieler wie gewohnt über das Auswahlfeld. Danach ordnet die App nichts neu, und der Hinweis bleibt.'),
 ('6_spieltag', 'Am Spieltag genauso', 'Unter Spieltag → Teams funktioniert es gleich. Praktisch zum Beispiel für ein Turnier mit Teams in unterschiedlich starken Gruppen.'),
]
FACTS = [
 ('So wird die Stärke berechnet', 'Wie bisher aus dem Level im Spielerprofil (zählt am meisten) und der Trainingsbeteiligung. Bei gleichem Level kommt ins stärkere Team, wer öfter im Training war.'),
 ('Sterne aus Ereignissen zählen nicht', 'Positive Sterne aus Trainingsereignissen ändern die Einteilung nicht.'),
 ('Gleich große Teams', 'Die Teams sind gleich groß wie bisher und heißen weiter „Team 1“, „Team 2“ usw.'),
 ('Torwart wie bisher', 'Torwarte werden nicht gesondert verteilt. Wähle den Torwart wie gewohnt je Team.'),
 ('Beim nächsten Mal wieder „Gleich stark“', 'Bei „Teams neu bilden“ ist immer „Gleich stark“ vorausgewählt. Bei nur einem Team gibt es keinen Hinweis.'),
 ('Backup', 'Die Einteilungsart ist noch nicht im Backup. Nach einer Wiederherstellung sind die Teams da, nur der Hinweis „Nach Stärke eingeteilt“ fehlt.'),
]
e = html.escape
n = len(STEPS)
slides = ''.join(f'''<li class="slide" id="schritt-{i+1}" aria-label="Schritt {i+1} von {n}">
<figure class="phone"><img class="l" alt="{e(t)}" width="390" height="760" src="teambildung/{k}_light.webp"{'' if i==0 else ' loading="lazy"'}><img class="d" alt="{e(t)}" width="390" height="760" src="teambildung/{k}_dark.webp" loading="lazy"></figure>
<div class="txt"><p class="num">Schritt {i+1} von {n}</p><h2>{e(t)}</h2><p>{e(d)}</p></div></li>''' for i, (k, t, d) in enumerate(STEPS))
dots = ''.join(f'<button type="button" class="dot" aria-label="Schritt {i+1}"></button>' for i in range(n))
facts = ''.join(f'<div><b>{e(t)}</b><p>{e(d)}</p></div>' for t, d in FACTS)
page = f'''<!DOCTYPE html>
<html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Neu in KADAssist: Teams nach Stärke</title>
<link rel="stylesheet" href="../docs/design-system/tokens/tokens.css">
<script>/* Theme wie in der App (gleicher Schlüssel, E-01): „System“ wird in light/dark aufgelöst und folgt dem Gerät. */
(function(){{const mq=matchMedia('(prefers-color-scheme: dark)');let v='system';try{{v=localStorage.getItem('kaderkompass-theme-preference')||'system';}}catch(_){{}}
const set=()=>{{const r=v==='light'||v==='dark'?v:(mq.matches?'dark':'light');document.documentElement.setAttribute('data-theme',r);document.documentElement.style.colorScheme=r;}};set();mq.addEventListener('change',set);}})();</script>
<style>
/* Nur Tokens aus docs/design-system/tokens/tokens.css. Feste Werte nur für Schatten und den Handy-Rahmen (Bild). */
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--text);font-family:var(--font-sans);font-size:var(--fs-body);line-height:var(--lh-body);overflow-x:clip}}
.band{{padding:var(--space-6) var(--space-6)}}
.top{{background:var(--header-bg);color:var(--header-fg);padding-bottom:calc(var(--space-6) * 6)}}
.top p.k{{margin:0 0 var(--space-3);font-weight:var(--fw-semibold)}}
h1{{margin:0;font-size:var(--fs-display);line-height:var(--lh-title);font-weight:var(--fw-bold);max-width:36rem}}
.top p.lead{{margin:var(--space-3) 0 0;max-width:38rem}}
.tour{{max-width:1040px;margin:calc(var(--space-6) * -5) auto 0;padding:0 var(--space-5)}}
.track{{list-style:none;margin:0;padding:0;display:flex;overflow-x:auto;scroll-snap-type:x mandatory;scrollbar-width:none;border-radius:var(--radius-sheet);background:var(--card);border:1px solid var(--line);box-shadow:0 12px 32px rgb(15 23 42/.16)}}
.track::-webkit-scrollbar{{display:none}}
.slide{{flex:0 0 100%;scroll-snap-align:start;display:grid;grid-template-columns:minmax(0,300px) minmax(0,1fr);gap:calc(var(--space-6) * 2);align-items:center;padding:calc(var(--space-6) * 1.5)}}
.phone{{margin:0;border:8px solid var(--header-bg);border-radius:32px;overflow:hidden;background:var(--header-bg);aspect-ratio:390/760;box-shadow:0 8px 24px rgb(15 23 42/.22)}}
.phone img{{display:block;width:100%;height:100%;object-fit:cover}}
img.d{{display:none}}
html[data-theme="dark"] img.l{{display:none}}
html[data-theme="dark"] img.d{{display:block}}
html[data-theme="dark"] .phone{{border-color:var(--line-strong)}}
.num{{margin:0;color:var(--accent);font-size:var(--fs-body-s);font-weight:var(--fw-semibold)}}
.txt h2{{margin:var(--space-2) 0 var(--space-3);font-size:var(--fs-title-l);font-weight:var(--fw-bold);line-height:var(--lh-title)}}
.txt p{{max-width:30rem}}
.nav{{display:flex;align-items:center;justify-content:space-between;gap:var(--space-3);margin:var(--space-6) 0 0}}
button.go,a.go{{display:inline-flex;align-items:center;justify-content:center;min-height:var(--size-lg);padding:0 var(--space-6);border-radius:var(--radius-control);border:1px solid var(--line-strong);background:var(--card);color:var(--text);font-family:inherit;font-size:var(--fs-body);font-weight:var(--fw-semibold);cursor:pointer;text-decoration:none}}
.go.next,.go.app{{background:var(--accent-fill);border-color:var(--accent-fill);color:var(--on-accent)}}
button:disabled{{opacity:.5;cursor:default}}
.dots{{display:flex;gap:2px;flex-wrap:nowrap;justify-content:center}}
.dot{{width:20px;height:var(--size-lg);border:0;background:none;cursor:pointer;position:relative}}
.dot::after{{content:"";position:absolute;inset:19px 3px;border-radius:var(--radius-pill);background:var(--line-strong)}}
.dot[aria-current=true]::after{{background:var(--accent-fill)}}
:is(button,a):focus-visible{{outline:3px solid var(--accent);outline-offset:2px}}
.facts{{max-width:1040px;margin:0 auto}}
.facts h2{{font-size:var(--fs-title-l);font-weight:var(--fw-bold);margin:var(--space-6) 0 var(--space-5)}}
.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,260px),1fr));gap:var(--space-5)}}
.grid div{{background:var(--card);border:1px solid var(--line);border-radius:var(--radius-card);padding:var(--space-5)}}
.grid b{{display:block;margin-bottom:var(--space-1);font-size:var(--fs-title-s);font-weight:var(--fw-semibold)}}
.grid p{{margin:0;color:var(--muted);font-size:var(--fs-body-s)}}
.small{{margin:var(--space-6) 0 0;color:var(--muted);font-size:var(--fs-caption)}}
.back{{margin:var(--space-6) 0 0}}
@media(max-width:640px){{.slide{{grid-template-columns:minmax(0,1fr);justify-items:center;gap:var(--space-6);padding:var(--space-6)}}.phone{{width:min(78vw,300px)}}.txt{{width:100%}}}}
</style></head><body>
<header class="band top"><p class="k">Neu in KADAssist</p><h1>Teams gleich stark oder nach Stärke</h1>
<p class="lead">Beim Bilden der Teams wählst Du jetzt, wie eingeteilt wird – im Training und am Spieltag. Die Tour zeigt Dir in {n} Schritten, wie es geht.</p></header>
<main>
<section class="tour" aria-label="Tour in {n} Schritten">
<ol class="track" id="track">{slides}</ol>
<div class="nav"><button type="button" class="go" id="prev">Zurück</button><div class="dots">{dots}</div><button type="button" class="go next" id="next">Weiter</button></div>
</section>
<section class="band facts" aria-labelledby="gut"><h2 id="gut">Gut zu wissen</h2><div class="grid">{facts}</div>
<p class="small">Die Bilder zeigen die App mit erfundenen Testspielern.</p>
<p class="back"><a class="go app" id="toApp" href="../">Zurück zur App</a></p></section>
</main>
<script>
{{
const track=document.getElementById('track'),slides=[...track.children],dots=[...document.querySelectorAll('.dot')],prev=document.getElementById('prev'),next=document.getElementById('next');
let cur=0;
const show=i=>{{i=Math.max(0,Math.min(slides.length-1,i));track.scrollTo({{left:slides[i].offsetLeft,behavior:matchMedia('(prefers-reduced-motion: reduce)').matches?'auto':'smooth'}});}};
const mark=i=>{{cur=i;dots.forEach((d,k)=>d.setAttribute('aria-current',String(k===i)));prev.disabled=i===0;next.textContent=i===slides.length-1?'Von vorn':'Weiter';}};
const io=new IntersectionObserver(es=>es.forEach(x=>{{if(x.isIntersecting&&x.intersectionRatio>.6)mark(slides.indexOf(x.target));}}),{{root:track,threshold:[.6]}});
slides.forEach(s=>io.observe(s));
prev.addEventListener('click',()=>show(cur-1));
next.addEventListener('click',()=>show(cur===slides.length-1?0:cur+1));
dots.forEach((d,k)=>d.addEventListener('click',()=>show(k)));
addEventListener('keydown',x=>{{if(x.key==='ArrowRight')show(cur+1);if(x.key==='ArrowLeft')show(cur-1);}});
/* Von der App in einem neuen Fenster geöffnet: Fenster schließen. Sonst zur App wechseln. */
document.getElementById('toApp').addEventListener('click',x=>{{x.preventDefault();window.close();setTimeout(()=>{{location.href='../';}},300);}});
mark(0);
}}
</script></body></html>
'''
(ROOT / 'neu' / 'teambildung.html').write_text(page, encoding='utf-8')
print('neu/teambildung.html', len(page), 'Bytes')
