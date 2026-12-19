# Setzt die Bilder aus E06_teambildung_hifi.cjs zu Übersichtsbildern zusammen.
#   python3 E06_teambildung_hifi_compose.py <Bildordner> <Zielordner>
import sys,os
from PIL import Image, ImageDraw, ImageFont
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True)
sheets=[('3_hifi_training',[('Dialog: Gleich stark','A1_training_dialog_gleich_390'),('Dialog: Nach Stärke','A2_training_dialog_staerke_390'),('Teams nach Stärke','B_training_teams_staerke_390')]),
 ('4_hifi_spieltag',[('Dialog: Nach Stärke','C1_spieltag_dialog_staerke_390'),('4 Teams nach Stärke','C2_spieltag_teams_staerke_390'),('Sonderfall: ohne Level','D_spieltag_ohne_level_390')]),
 ('5_hifi_360px',[('Training 360px','A2_training_dialog_staerke_360'),('Spieltag 360px','C2_spieltag_teams_staerke_360'),('Sonderfall 360px','D_spieltag_ohne_level_360')])]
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
