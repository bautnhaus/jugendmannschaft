# Auswahlfeld Zusage/Absage/Offen (und Team-Wechsel): Zeilenhöhe 1 -> --lh-ui (1.2),
# damit Safari die Unterlänge („g“) nicht abschneidet. Schriftgröße bleibt 16 px (sonst zoomt iOS beim Antippen).
import sys
p=sys.argv[1] if len(sys.argv)>1 else 'index.html'
s=open(p).read()
old='font-size:var(--field-fs);font-weight:var(--fw-regular);line-height:1;outline:0;-webkit-appearance:none'
assert s.count(old)==1
s=s.replace(old,'font-size:var(--field-fs);font-weight:var(--fw-regular);line-height:var(--lh-ui);outline:0;-webkit-appearance:none')
open(p,'w').write(s)
