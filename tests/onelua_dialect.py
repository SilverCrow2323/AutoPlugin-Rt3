"""ONElua dialect -> plain Lua 5.1 (the version inside ONElua), for running the app on a PC."""
import re
def split_code(src):
    # yields (is_code, text): strings/comments are left untouched
    out=[];i=0;n=len(src);buf=''
    while i<n:
        c=src[i]
        m=re.match(r'--\[(=*)\[',src[i:])
        if m:
            e=src.find(']'+m[1]+']',i); e=n if e<0 else e+2+len(m[1])
            out.append((1,buf));buf='';out.append((0,'\n'*src[i:e].count('\n')));i=e;continue
        if src.startswith('--',i):
            e=src.find('\n',i); e=n if e<0 else e
            out.append((1,buf));buf='';i=e;continue
        m=re.match(r'\[(=*)\[',src[i:])
        if m:
            e=src.find(']'+m[1]+']',i)+2+len(m[1]); out.append((1,buf));buf='';out.append((0,src[i:e]));i=e;continue
        if c in '"\'':
            j=i+1
            while src[j]!=c:
                j+=2 if src[j]=='\\' else 1
            out.append((1,buf));buf='';out.append((0,src[i:j+1]));i=j+1;continue
        buf+=c;i+=1
    out.append((1,buf)); return out
def convert(src):
    parts=split_code(src.lstrip('\ufeff'))
    toks=[];hold=[]
    s=''
    for code,t in parts:
        if code: s+=t.replace('!=','~=')
        else: hold.append(t); s+='\x01%d\x02'%(len(hold)-1)
    # compound assignment, up to end of simple expression
    def comp(m): return f'{m[1]} = {m[1]} {m[2]} ({m[3].strip()})'
    s=re.sub(r'([A-Za-z_][\w\.]*(?:(?:\[[^\]\n]*\])(?:\.\w+)*)*)\s*([+\-*/])=\s*((?:(?!\s*(?:;|--|\n|\belseif\b|\belse\b|\bend\b|\breturn\b)|\s+[A-Za-z_][\w\.]*\s*(?:,\s*[A-Za-z_]\w*\s*)*(?:=|[+\-]=)(?!=)).)+)',comp,s)
    if re.search(r'\bcontinue\b',s): s=re.sub(r'\bcontinue\b','goto __continue',s); s=label_continue(s)
    # ONElua adds the C bitwise operators; the app only uses these forms
    s=re.sub(r'\((\w+) << (0x\w+)\) \| \((\w+) << (0x\w+)\)',r'(\1 * 2^\2) + (\3 * 2^\4)',s)
    s=re.sub(r'\((\w+) >> (0x\w+)\) & 0xFF',r'math.floor(\1 / 2^\2) % 256',s)
    return re.sub('\x01(\\d+)\x02',lambda m:hold[int(m[1])],s)
def label_continue(s):
    # put ::__continue:: right before the 'end' closing each loop that uses it
    tok=[(m.group(),m.start(),m.end()) for m in re.finditer(r'goto __continue|\b(?:function|if|for|while|do|repeat|until|end)\b',s)]
    st=[];ins=[];pend=None
    for t,a,b in tok:
        if t in('for','while'): st.append([t,False]);pend=True
        elif t=='do':
            if pend: pend=False
            else: st.append([t,False])
        elif t in('function','if','repeat'): st.append([t,False])
        elif t=='goto __continue':
            for x in reversed(st):
                if x[0] in('for','while'): x[1]=True;break
        elif t in('end','until'):
            x=st.pop()
            if x[1]: ins.append(a)
    for a in reversed(ins): s=s[:a]+' ::__continue:: '+s[a:]
    return s
