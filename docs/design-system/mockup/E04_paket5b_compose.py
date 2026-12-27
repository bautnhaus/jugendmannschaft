# Setzt die Bilder aus E04_paket5b_mockup.cjs zu Vergleichsbildern zusammen.
#   python3 E04_paket5b_compose.py <Bildordner> <Zielordner>
import sys,os
from PIL import Image, ImageDraw, ImageFont
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True)
sheets=[('1_vereinsbereich',[('Vorher (heute)','1_vorher'),('Nachher: Frühjahr','1_fruehjahr'),('Nachher: ab 01.07.','1_faellig')]),
 ('2_planen',[('Leer','2_leer'),('Spieler auswählen','2_auswahl'),('Neue Mannschaft','2_ziel'),('Übersicht','2_uebersicht')]),
 ('3_aendern',[('Wechsel ändern','2_aendern'),('Nicht möglich','2_nicht_moeglich'),('Klären','2_klaeren')]),
 ('4_ausfuehren',[('Ab 01.07.','2_bereit'),('Vorschau','2_vorschau'),('Bestätigt','2_bestaetigt'),('Ergebnis','2_ergebnis')]),
 ('5_mannschaft',[('Vorher (heute)','3_vorher'),('Nachher: zugeklappt','3_zu'),('Nachher: offen','3_offen')]),
 ('6_weitere',[('Abschluss: vorher','2_abschluss_vorher'),('Abschluss: nachher','2_abschluss_nachher'),('Deaktivieren','2_stilllegen'),('Geändert','2_geaendert')])]
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',32)
for theme in ['light','dark']:
  bg=(245,247,251) if theme=='light' else (11,18,32); fg=(23,32,51) if theme=='light' else (241,245,249)
  for name,items in sheets:
    ims=[(l,Image.open(f'{src}/{f}_{theme}.png').convert('RGB')) for l,f in items]
    W=sum(i.width for _,i in ims)+40*(len(ims)+1);H=max(i.height for _,i in ims)+120
    c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);x=40
    for l,i in ims: d.text((x,30),l,fill=fg,font=font);c.paste(i,(x,90));x+=i.width+40
    c=c.resize((W*3//5,H*3//5),Image.LANCZOS).quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    c.save(f'{dst}/E04_P5b_{name}_{"hell" if theme=="light" else "dunkel"}.png',optimize=True)
