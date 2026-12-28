# writes src/clash.h: the pairs of plugins that cannot stay together, from the catalogue of AutoPlugin Rt
import re
A='../AUTOPLUG2/plugins/'; t=open(A+'plugins.lua',encoding='utf-8').read(); g=open(A+'groups.lua',encoding='utf-8').read(); P={}; out=set()
def add(a,b):
    a,b=a.lower(),b.lower()
    if a!=b and re.search(r'\.s[ku]prx$',a) and re.search(r'\.s[ku]prx$',b): out.add((min(a,b),max(a,b)))
for m in re.finditer(r'\{ name = ".*?(?=\n\{ name|\n\n|\Z)',t,re.S):
    e=m[0]; p=re.search(r'\bpath = "([^"]+)"',e)[1]; P[re.search(r'KEY = "(?:INSTALLP_DESC_)?([^"]+)"',e)[1]]=p; p2=(re.search(r'\bpath2 = "([^"]+)"',e) or ['',''])[1]
    for k in('clash','replaces'):
        l=re.search(r'\b%s = \{([^}]*)\}'%k,e)
        for x in re.findall(r'"([^"]+)"',l[1]) if l else []:
            if x.lower()!=p2.lower(): add(p,x)
for grp in re.findall(r'items = \{(.*?)\} \},',g,re.S):
    it=[(P.get(k),(re.search(r'\bx = "(\w)"',r) or [0,0])[1],'alone = true' in r,(re.search(r'\bno = "(\w+)"',r) or [0,0])[1],k) for k,r in re.findall(r'\{ key = "(\w+)"([^}]*)\}',grp)]
    for i,a in enumerate(it):
        for b in it[i+1:]:
            if a[0] and b[0] and ((a[1] and a[1]==b[1]) or a[2] or b[2] or a[3]==b[4] or b[3]==a[4]): add(a[0],b[0])
o='// Written by tools/clash.py\n#pragma once\nstatic const char *const CLASH[][2] = {\n'+''.join('\t{ "%s", "%s" },\n'%x for x in sorted(out))+'};\n'
open('src/clash.h','w').write(o); print(len(out),'pairs')
