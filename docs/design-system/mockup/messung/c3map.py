import json,re,collections,math
A=json.load(open('c3_all.json'));TM=json.load(open('tokmap.json'))
def n(h):
  h=h.lower();return '#'+''.join(c*2 for c in h[1:]) if len(h) in(4,5) else h
def lab(h):
  h=n(h)[:7];r,g,b=[int(h[i:i+2],16)/255 for i in (1,3,5)]
  f=lambda c:((c+0.055)/1.055)**2.4 if c>0.04045 else c/12.92
  r,g,b=f(r),f(g),f(b);X=(r*.4124+g*.3576+b*.1805)/.95047;Y=r*.2126+g*.7152+b*.0722;Z=(r*.0193+g*.1192+b*.9505)/1.08883
  t=lambda v:v**(1/3) if v>0.008856 else 7.787*v+16/116
  return (116*t(Y)-16,500*(t(X)-t(Y)),200*(t(Y)-t(Z)))
def dE(a,b):return math.dist(lab(a),lab(b))
CAT={'bg':['--bg','--card','--surface-2','--surface-3','--tone-info-bg','--tone-success-bg','--tone-warning-bg','--tone-danger-bg','--tone-neutral-bg','--accent-fill','--danger-fill','--header-bg'],
 'fg':['--text','--text-soft','--muted','--chev','--accent','--accent-fill','--no','--yes','--tone-info-fg','--tone-success-fg','--tone-warning-fg','--tone-danger-fg','--tone-neutral-fg','--on-accent'],
 'bd':['--line','--line-strong','--tone-info-border','--tone-success-border','--tone-warning-border','--tone-danger-border','--accent-fill','--accent','--no','--yes']}
cat=lambda p:'bg' if re.match(r'background',p) else 'bd' if re.match(r'(border|outline|box-shadow)',p) else 'fg'
res=[]
for x in A:
  if x.get('sel','').startswith('@'):continue
  k='tot' if x['dead'] else None
  v=x['val']
  if not k and re.search(r'var\(--[\w-]+,\s*#',v): k='ersatzwert'
  elif not k and (x['custom'] and 'tile' in x['prop'] or 'playerCardTile' in x['sel'] or 'playerCardDonut' in x['sel']): k='kachel-ausnahme'
  elif not k and any(c in x['sel'] for c in ['CardMark','EventMark','StatMark','.yellow','.red','red_card','yellow_card','Gelb']): k='karten-ausnahme'
  elif not k and any(len(n(h))==9 for h in x['hex']): k='schatten/abdunklung'
  elif not k and x['custom']: k='custom'
  if k: res.append({**x,'k':k});continue
  th='dark' if x['th']=='dark' else 'light'
  best=[]
  for h in x['hex']:
    c=[(dE(h,TM[t][1 if th=='dark' else 0]),t) for t in CAT[cat(x['prop'])] if t in TM and TM[t][1 if th=='dark' else 0] and TM[t][1 if th=='dark' else 0].startswith('#')]
    c.sort();best.append((h,c[0][1],round(c[0][0],1)))
  res.append({**x,'k':'zuordnen','best':best})
json.dump(res,open('c3_map.json','w'))
C=collections.Counter(r['k'] for r in res);print(C)
z=[r for r in res if r['k']=='zuordnen']
print('Abstand <3 (kaum sichtbar):',sum(1 for r in z if max(b[2] for b in r['best'])<3),' 3-8:',sum(1 for r in z if 3<=max(b[2] for b in r['best'])<8),' >=8:',sum(1 for r in z if max(b[2] for b in r['best'])>=8))
