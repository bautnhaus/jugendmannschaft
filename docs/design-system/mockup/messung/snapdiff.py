import json,sys
a=json.load(open(sys.argv[1]));b=json.load(open(sys.argv[2]))
P='color backgroundColor backgroundImage borderTopColor borderRightColor borderBottomColor borderLeftColor borderTopWidth borderLeftWidth borderRadius fontSize fontWeight lineHeight paddingTop paddingRight paddingBottom paddingLeft marginTop marginBottom display opacity boxShadow outlineColor gap textDecorationLine fontVariationSettings visibility letterSpacing textTransform justifyContent alignItems fill stroke'.split()
tot=0;lim=int(sys.argv[3]) if len(sys.argv)>3 else 12
for v in a:
  x=a[v];y=b.get(v,[])
  if len(x)!=len(y): print(v,'ANZAHL',len(x),len(y));tot+=1;continue
  d=[]
  if any(p[0]!=q[0] for p,q in zip(x,y)):
    xs=sorted((k,s_) for k,r,s_ in x);ys=sorted((k,s_) for k,r,s_ in y)
    if xs==ys: continue
    x=[(k,'',s_) for k,s_ in xs];y=[(k,'',s_) for k,s_ in ys]
  for (k1,r1,s1),(k2,r2,s2) in zip(x,y):
    if k1!=k2: d.append(('KEY',k1,k2));continue
    if r1!=r2: d.append((k1,'rect',r1,r2))
    if s1!=s2:
      u=s1.split('|');w=s2.split('|')
      d.append((k1,{P[i]:(u[i],w[i]) for i in range(len(P)) if u[i]!=w[i]}))
  if d:
    tot+=len(d);print(v,len(d))
    for z in d[:lim]: print('   ',str(z)[:300])
print('TOTAL',tot)
