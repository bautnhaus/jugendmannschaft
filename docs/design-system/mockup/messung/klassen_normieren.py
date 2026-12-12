import json,sys,re
X=['formField','formSection','formBlock','formLead','formLeadBelow','isSpaced','isBlock','adminAction','adminListAction','formRowAction','adminTeamRow','adminTeamRowOpen','adminTeamRowEdit','memberCardHead','memberCardText','isEven','clubPlayerGroup','clubPlayerRow','md','isBelowHeader']
d=json.load(open(sys.argv[1]))
def n(k):
    for c in X: k=re.sub(r'\.'+c+r'(?=[.\s«])','',k)
    k=re.sub(r'^(\w+) «',r'\1. «',k)
    return k
for v in d: d[v]=[[n(e[0])]+list(e[1:]) for e in d[v]]
json.dump(d,open(sys.argv[2],'w'))
