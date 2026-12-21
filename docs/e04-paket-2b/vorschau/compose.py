# E04 Paket 2b · setzt die Bilder aus E04_2b_mockup.cjs zu Vergleichsbildern zusammen (390px, links heute, rechts Vorschlag).
import sys,os
from PIL import Image, ImageDraw, ImageFont
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True)
groups={'1_Training_anlegen':[('Heute','A0_vorher'),('Neu: Saison sichtbar','A1_nachher'),('Neu: keine Saison','B1_keine_saison')],
 '2_Serie_anlegen':[('Heute','C0_vorher'),('Neu: Teil außerhalb der Saison','C1_nachher')],
 '3_Training_bearbeiten':[('Heute','D0_vorher'),('Neu: andere Saison','D1_nachher')],
 '4_Mannschaft_anlegen':[('Heute','E0_vorher'),('Neu: laufende Saison','E1_nachher'),('Neu: keine laufende','E2_keine')]}
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',30)
for g,items in groups.items():
 for theme in ['light','dark']:
  bg=(245,247,251) if theme=='light' else (11,18,32); fg=(23,32,51) if theme=='light' else (241,245,249)
  ims=[(l,Image.open(f'{src}/{f}_390_{theme}.png').convert('RGB')) for l,f in items]
  W=sum(i.width for _,i in ims)+40*(len(ims)+1);H=max(i.height for _,i in ims)+120
  c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);x=40
  for l,i in ims: d.text((x,30),l,fill=fg,font=font);c.paste(i,(x,90));x+=i.width+40
  c=c.resize((W*3//5,H*3//5),Image.LANCZOS).quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
  c.save(f'{dst}/E04_2b_{g}_{"hell" if theme=="light" else "dunkel"}.png',optimize=True)
