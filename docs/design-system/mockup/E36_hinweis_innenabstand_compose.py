# Setzt die Bilder aus E36_hinweis_innenabstand_mockup.cjs zu Vergleichsbildern zusammen (360px).
#   python3 E36_hinweis_innenabstand_compose.py <Bildordner> <Zielordner>
import sys,os
from PIL import Image, ImageDraw, ImageFont
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True)
scenes=[('Startseite','a_startseite'),('Teams bilden','b_teams_bilden'),('Wiederherstellen','c_wiederherstellen')]
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',30)
for theme in ['light','dark']:
  bg=(245,247,251) if theme=='light' else (11,18,32); fg=(23,32,51) if theme=='light' else (241,245,249)
  t='hell' if theme=='light' else 'dunkel'
  # 1 · ganze Ansichten
  ims=[(f'{n} – {w}',Image.open(f'{src}/{k}_{v}_360_{theme}.png').convert('RGB')) for n,k in scenes for w,v in [('vorher','vorher'),('nachher','nachher')]]
  W=sum(i.width for _,i in ims)+40*(len(ims)+1);H=max(i.height for _,i in ims)+120
  c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);x=40
  for l,i in ims: d.text((x,30),l,fill=fg,font=font);c.paste(i,(x,90));x+=i.width+40
  c=c.resize((W*3//5,H*3//5),Image.LANCZOS).quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
  c.save(f'{dst}/E36_Hinweis_Innenabstand_{t}.png',optimize=True)
  # 2 · Ausschnitte: je Zeile vorher | nachher
  rows=[(n,Image.open(f'{src}/{k}_detail_vorher_360_{theme}.png').convert('RGB'),Image.open(f'{src}/{k}_detail_nachher_360_{theme}.png').convert('RGB')) for n,k in scenes]
  W=max(a.width+b.width for _,a,b in rows)+120;H=sum(max(a.height,b.height)+70 for _,a,b in rows)+90
  c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);d.text((40,30),'Vorher (10/12)',fill=fg,font=font);d.text((80+rows[0][1].width,30),'Nachher (12 ringsum)',fill=fg,font=font);y=90
  for n,a,b in rows:
    d.text((40,y),n,fill=fg,font=font);y+=40;c.paste(a,(40,y));c.paste(b,(80+a.width,y));y+=max(a.height,b.height)+30
  c.quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).save(f'{dst}/E36_Hinweis_Innenabstand_Ausschnitt_{t}.png',optimize=True)
