# Setzt die Bilder aus E24_paket3_mockup.cjs zu Vergleichsbildern zusammen.
#   python3 E24_paket3_compose.py <Bildordner> <Zielordner>
import sys,os
from PIL import Image, ImageDraw, ImageFont
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True)
sheets=[('1_vereinsverwaltung',[('Vorher (heute)','1_verein_vorher'),('Nachher (Vorschlag)','1_verein_nachher')]),
 ('2_ablauf_auswahl',[('Schritt 1: Spieler','2_schritt1'),('Schritt 2: Mannschaft','2_schritt2')]),
 ('3_ablauf_vorschau',[('Schritt 3: Vorschau','2_schritt3'),('Nicht möglich','2_abgelehnt'),('Ergebnis','2_ergebnis')]),
 ('4_bisherige_mannschaft',[('Inaktive Spieler vorher','3_inaktiv_vorher'),('Inaktive Spieler nachher','3_inaktiv_nachher'),('Spielerkarte vorher','4_karte_a_vorher'),('Spielerkarte nachher','4_karte_a_nachher')]),
 ('5_neue_mannschaft',[('Spielerkarte vorher','5_karte_b_vorher'),('Spielerkarte nachher','5_karte_b_nachher')])]
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',32)
for theme in ['light','dark']:
  bg=(245,247,251) if theme=='light' else (11,18,32); fg=(23,32,51) if theme=='light' else (241,245,249)
  for name,items in sheets:
    ims=[(l,Image.open(f'{src}/{f}_{theme}.png').convert('RGB')) for l,f in items]
    W=sum(i.width for _,i in ims)+40*(len(ims)+1);H=max(i.height for _,i in ims)+120
    c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);x=40
    for l,i in ims: d.text((x,30),l,fill=fg,font=font);c.paste(i,(x,90));x+=i.width+40
    c=c.resize((W*3//5,H*3//5),Image.LANCZOS).quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    c.save(f'{dst}/E24_P3_{name}_{"hell" if theme=="light" else "dunkel"}.png',optimize=True)
