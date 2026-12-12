import json,sys,os
from PIL import Image,ImageDraw,ImageFont
g=sys.argv[1];title=sys.argv[2];O=sys.argv[3]
B=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',28);R=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',22)
NAMES={'tr_rueck':'Training · Rückmeldungen','tr_notiz':'Training · Notiz','tr_ereig':'Training · Ereignisse','md_kader':'Spieltag · Kader','md_sperre':'Spieltag · Kader mit Sperre','md_menu':'Spieltag · Spieler-Menü','md_notiz':'Spieltag · Notiz','sp_ereig':'Spieler · Ereignisse','sp_anw':'Spieler · Anwesenheit','karte':'Spielerkarte','bearb':'Spieler bearbeiten','ereig_dlg':'Ereignis-Dialog','serie':'Training anlegen · Serie','dash':'Übersicht','mehr':'Mehr','dlg_spieler_bearb':'Spieler bearbeiten','spieltag_liste':'Spieltage','training_liste':'Trainings','dashboard':'Übersicht','spielerkarte':'Spielerkarte','training_rueck':'Training · Rückmeldungen','training_anw':'Training · Anwesenheit','training_teams':'Training · Teams','training_ereig':'Training · Ereignisse','spieltag_kader':'Spieltag · Kader','dlg_training_neu':'Training anlegen','dlg_ereignis':'Ereignis-Dialog','spieler_ereig':'Spieler · Ereignisse','mehr_verein':'Mehr · Verein'}
def diffs(a,b):
  A=json.load(open(a));Bj=json.load(open(b));out={}
  for v in A:
    if v not in Bj or len(A[v])!=len(Bj[v]):continue
    rs=[]
    for (k,r,s),(k2,r2,s2) in zip(A[v],Bj[v]):
      if k==k2 and s!=s2 and 'starIcon' not in k:
        x,y=map(int,r2.split('x')[0].split(',')[:2]);w,h=map(int,r2.split(',')[2].split('x'));rs.append((x,y,w,h))
    if rs: out[v]=rs
  return out
panels=[]
for T,lab in [('light','hell'),('dark','dunkel')]:
  D={};D.update({('r',v):x for v,x in diffs(f'snap/rs2_base_{T}.json',f'snap/r_{g}_{T}.json').items()})
  seen=set(n for (_,n) in D)
  D.update({('s',v):x for v,x in diffs(f'snap/s_base_{T}.json',f'snap/s_{g}_{T}.json').items() if v not in seen and v not in('spieler_anw',)})
  used=set();cnt=0
  for (src,v),rs in list(D.items()):
    sig=tuple(sorted(set((r[2],r[3]) for r in rs)))
    if sig in used or cnt>=3: continue
    used.add(sig);cnt+=1
    x0=max(0,min(r[0] for r in rs)-12);y0=max(0,min(r[1] for r in rs)-12);x1=min(360,max(r[0]+r[2] for r in rs)+12);y1=max(r[1]+r[3] for r in rs)+12
    if y1-y0>520:y1=y0+520
    x0,x1=0,360
    a=Image.open(f'rs2/base_{T}_{v}.png').convert('RGB');b=Image.open(f'rs2/{g}_{T}_{v}.png').convert('RGB')
    box=(x0*2,y0*2,x1*2,min(y1*2,a.height,b.height))
    panels.append((f'{NAMES.get(v,v)} · {lab}',a.crop(box),b.crop(box),T))
if not panels: print(g,'keine sichtbare Änderung');sys.exit()
cw=max(p[1].width for p in panels);W=40+2*(cw+30)+10;H=100+sum(p[1].height+110 for p in panels)
c=Image.new('RGB',(W,H),(245,247,251));d=ImageDraw.Draw(c);d.text((40,30),title,fill=(23,32,51),font=B);y=90
for t,a,b,T in panels:
  d.text((40,y),t,fill=(23,32,51),font=R);d.text((40,y+34),'Heute',fill=(102,112,133),font=R);d.text((40+cw+30,y+34),'Vorschlag',fill=(102,112,133),font=R)
  c.paste(a,(40,y+70));c.paste(b,(40+cw+30,y+70));y+=a.height+110
c=c.crop((0,0,W,y));c=c.resize((c.width*3//4,c.height*3//4),Image.LANCZOS);c.save(O,optimize=True);print(g,len(panels),c.size)
