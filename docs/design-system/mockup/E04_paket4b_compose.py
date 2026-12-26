# Setzt die Bilder aus E04_paket4b_mockup.cjs zu Vergleichsbildern zusammen.
#   python3 E04_paket4b_compose.py <Bildordner> <Zielordner>
import sys,os
from PIL import Image, ImageDraw, ImageFont
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True)
sheets=[('1_vereinsbereich',[('Vorher (heute)','1_vorher'),('Nachher: beendet','1_beendet'),('Ohne Folgesaison','1_ohne_folge'),('Abgeschlossen','1_abgeschlossen')]),
 ('2_abschluss',[('Vorschau','2_vorschau'),('Bestätigt','2_bestaetigt'),('Ergebnis','2_ergebnis')]),
 ('3_weitere',[('Saison bearbeiten','2_bearbeiten'),('Geändert seit Vorschau','2_geaendert'),('Abgeschlossene Saison','2_abgeschlossen')])]
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',32)
for theme in ['light','dark']:
  bg=(245,247,251) if theme=='light' else (11,18,32); fg=(23,32,51) if theme=='light' else (241,245,249)
  for name,items in sheets:
    ims=[(l,Image.open(f'{src}/{f}_{theme}.png').convert('RGB')) for l,f in items]
    W=sum(i.width for _,i in ims)+40*(len(ims)+1);H=max(i.height for _,i in ims)+120
    c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);x=40
    for l,i in ims: d.text((x,30),l,fill=fg,font=font);c.paste(i,(x,90));x+=i.width+40
    c=c.resize((W*3//5,H*3//5),Image.LANCZOS).quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    c.save(f'{dst}/E04_P4b_{name}_{"hell" if theme=="light" else "dunkel"}.png',optimize=True)
