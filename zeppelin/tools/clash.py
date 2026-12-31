# writes src/clash.h: the pairs of plugins that cannot stay together and the order they want, from the catalogue of AutoPlugin Rt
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
# conflicts.lua: { a, { b, ... }, why, where, sure }. Apps are not plugins, so they are left to AutoPlugin
maybe=set()
for a,b,rest in re.findall(r'^\{ "([^"]+)", \{([^}]*)\}, (.*)\},?$',open(A+'conflicts.lua',encoding='utf-8').read(),re.M):
    sure=re.search(r'", true',rest)
    for x in re.findall(r'"([^"]+)"',b):
        k=(min(a.lower(),x.lower()),max(a.lower(),x.lower()))
        if not a.startswith('app:') and k not in out: (out if sure else maybe).add(k)
maybe-=out
# order.lua: a "first" or a "last" of a section, or a above b; m the one that moves
O=[]
for e in re.findall(r'^\t\{ (section.*) \},$',open(A+'order.lua',encoding='utf-8').read(),re.M):
    s=re.search(r'section = "(\w+)"',e)[1]; f=re.search(r'\b(first|last) = "([^"]+)"',e)
    un=(re.findall(r'"([^"]+)"',(re.search(r'unless = \{([^}]*)\}',e) or [0,''])[1])+['',''])[:2]
    if f: O.append((f[1][0],s,f[2],un[0],un[1]))
    else:
        for b in re.findall(r'"([^"]+)"',re.search(r'\bb = \{([^}]*)\}',e)[1]): O.append(('B' if 'move = "b"' in e else 'a',s,re.search(r'\ba = "([^"]+)"',e)[1],b,''))
o='// Written by tools/clash.py\n#pragma once\n#ifdef ZEP_CLASH\nstatic const struct { const char *a, *b; int sure; } CLASH[] = {\n'
o+=''.join('\t{ "%s", "%s", %d },\n'%(*x,x in out) for x in sorted(out|maybe))+'};\n#endif\n'
o+='#ifdef ZEP_ORDER\n// how: f first, l last (unless b or c are there too), a: a above b and a moves, B: b moves\nstatic const struct { char how; const char *section, *a, *b, *c; } ORDER[] = {\n'
o+=''.join("\t{ '%s', \"%s\", \"%s\", \"%s\", \"%s\" },\n"%x for x in O)+'};\n#endif\n'
open('src/clash.h','w').write(o); print(len(out),'pairs',len(maybe),'possible',len(O),'rules')
