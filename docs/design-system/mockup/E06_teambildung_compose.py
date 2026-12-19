# Setzt die Bilder aus E06_teambildung_mockup.cjs zu Vergleichsbildern zusammen.
#   python3 E06_teambildung_compose.py <Bildordner> <Zielordner>
import sys,os
from PIL import Image, ImageDraw, ImageFont
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True)
sheets=[('1_dialog',[('Vorher (heute)','1_dialog_vorher'),('Nachher: Gleich stark','1_dialog_nachher_gleich'),('Nachher: Nach Stärke','1_dialog_nachher_staerke')]),
 ('2_teams',[('Vorher (heute, gleich stark)','2_teams_vorher'),('Nachher: Nach Stärke','2_teams_nachher_staerke'),('Sonderfall: ohne Level','3_teams_ohne_level')])]
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',32)
for theme in ['light','dark']:
  bg=(245,247,251) if theme=='light' else (11,18,32); fg=(23,32,51) if theme=='light' else (241,245,249)
  for name,items in sheets:
    ims=[(l,Image.open(f'{src}/{f}_{theme}.png').convert('RGB')) for l,f in items]
    W=sum(i.width for _,i in ims)+40*(len(ims)+1);H=max(i.height for _,i in ims)+120
    c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);x=40
    for l,i in ims: d.text((x,30),l,fill=fg,font=font);c.paste(i,(x,90));x+=i.width+40
    c=c.resize((W*3//5,H*3//5),Image.LANCZOS).quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    c.save(f'{dst}/E06_Teambildung_{name}_{"hell" if theme=="light" else "dunkel"}.png',optimize=True)
