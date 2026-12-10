from PIL import Image, ImageDraw, ImageFont
import os
V='vorher';N='nachher';O='vergleich';os.makedirs(O,exist_ok=True)
pairs=[('01_uebersicht','r1_uebersicht','n1_uebersicht'),('02_bereich','r2_bereich','n2_bereich'),('03_bestaetigen','r3_bestaetigen','n3_bestaetigen_aus'),('04_bestaetigen_angehakt','r4_bestaetigen_an','n3_bestaetigen_an'),('05_ergebnis','r5_ergebnis','n5_ergebnis'),('06_konflikt','r6_konflikt','n6_konflikt'),('07_abbruch','r7_abbruch','n7_abbruch'),('08_backup_erstellen','b1_backup_erstellen','n8_backup_erstellen'),('09_backup_pruefen','b2_backup_pruefen','n9_backup_pruefen'),('10_bausteine',None,'k1_bausteine')]
try: font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',36)
except: font=ImageFont.load_default()
for theme in ['light','dark']:
  bg=(245,247,251) if theme=='light' else (11,18,32); fg=(23,32,51) if theme=='light' else (241,245,249)
  for name,v,n in pairs:
    ims=[(lbl,Image.open(f'{d}/{f}_{theme}_full.png').convert('RGB')) for lbl,d,f in [('Vorher (heute)',V,v),('Nachher (Vorschlag)',N,n)] if f]
    W=sum(i.width for _,i in ims)+40*(len(ims)+1); H=max(i.height for _,i in ims)+120
    c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);x=40
    for lbl,i in ims:
      d.text((x,30),lbl,fill=fg,font=font);c.paste(i,(x,90));x+=i.width+40
    c=c.resize((W*3//4,H*3//4),Image.LANCZOS).quantize(colors=200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    c.save(f'{O}/E-12-25_{name}_{"hell" if theme=="light" else "dunkel"}.png',optimize=True)
