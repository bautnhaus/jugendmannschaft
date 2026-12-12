import sys
src=sys.argv[2] if len(sys.argv)>2 else 'index.html'
s=open(src).read()
def R(a,b):
    global s
    assert s.count(a)==1,a;s=s.replace(a,b)
# Kopfbereich bleibt stehen: "clip" schneidet seitlich ab wie "hidden", macht html/body aber nicht
# zum Scroll-Container. "hidden" davor bleibt als Rückfall für Browser ohne "clip" (Safari < 16).
R("html{width:100%;max-width:100%;overflow-x:hidden;-webkit-text-size-adjust:100%}","html{width:100%;max-width:100%;overflow-x:hidden;overflow-x:clip;-webkit-text-size-adjust:100%}")
R("body{width:100%;max-width:100%;overflow-x:hidden}","body{width:100%;max-width:100%;overflow-x:hidden;overflow-x:clip}")
open(sys.argv[1],'w').write(s)
