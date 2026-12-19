# Setzt die Bilder aus E35_neuigkeit_hervorheben_mockup.cjs zu Vergleichsbildern zusammen (360px).
#   python3 E35_neuigkeit_hervorheben_compose.py <Bildordner> <Zielordner>
import sys,os
from PIL import Image, ImageDraw, ImageFont
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True)
items=[('Vorher (heute)','0_vorher'),('1+2: Haupt-Knopf + „Neu“','v12'),('1+2+4: + Symbol im Kreis','v124'),('5: dunkle Fläche','v5')]
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',30)
for theme in ['light','dark']:
  bg=(245,247,251) if theme=='light' else (11,18,32); fg=(23,32,51) if theme=='light' else (241,245,249)
  ims=[(l,Image.open(f'{src}/{f}_360_{theme}.png').convert('RGB')) for l,f in items]
  W=sum(i.width for _,i in ims)+40*(len(ims)+1);H=max(i.height for _,i in ims)+120
  c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);x=40
  for l,i in ims: d.text((x,30),l,fill=fg,font=font);c.paste(i,(x,90));x+=i.width+40
  c=c.resize((W*3//5,H*3//5),Image.LANCZOS).quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
  c.save(f'{dst}/E35_Neuigkeit_hervorheben_{"hell" if theme=="light" else "dunkel"}.png',optimize=True)
