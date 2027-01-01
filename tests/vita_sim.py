"""Tiny ONElua stand-in: runs AutoPlugin2's Lua against a fake Vita filesystem."""
import os,re,shutil,zlib,lupa.lua51 as L
from onelua_dialect import convert
class Vita:
    def __init__(s,app,fsroot):
        s.app=app; s.fs=fsroot; s.log=[]; s.msgs=[]; s.http=[]; s.net=True
        s.lua=L.LuaRuntime(unpack_returned_tuples=True,encoding='latin-1')
        s.g=s.lua.globals(); s.setup()
    def path(s,p):
        p=p.replace('\\','/'); m=re.match(r'^([a-z0-9]+):/*(.*)$',p,re.I)
        base=os.path.join(s.fs,m[1].lower()) if m else s.app
        cur=base
        for part in [x for x in (m[2] if m else p).split('/') if x and x!='.']:
            if part=='..': cur=os.path.dirname(cur); continue
            if os.path.isdir(cur):
                hit=next((e for e in os.listdir(cur) if e.lower()==part.lower()),part)
            else: hit=part
            cur=os.path.join(cur,hit)
        return cur
    def write(s,p,t):
        f=s.path(p); os.makedirs(os.path.dirname(f),exist_ok=True); 
        with open(f,'w',encoding='latin-1') as h: h.write(t)
    def read(s,p):
        with open(s.path(p),encoding='latin-1') as h: return h.read()
    def run(s,rel):
        src=convert(open(s.path(rel),encoding='latin-1').read())
        return s.lua.eval('function(c,n) local f,e=loadstring(c,n); if not f then error(e) end return f() end')(src,'@'+rel)
    def setup(s):
        g=s.g; P=s.path
        def exists(p): return bool(p) and os.path.exists(P(p))
        def copy(a,b):
            a=P(a); b=P(b)
            if not os.path.exists(a): s.log.append('COPY-MISSING '+a); return 0
            os.makedirs(b,exist_ok=True)
            (shutil.copytree(a,os.path.join(b,os.path.basename(a.rstrip('/'))),dirs_exist_ok=True) if os.path.isdir(a) else shutil.copy(a,os.path.join(b,os.path.basename(a)))); return 1
        def move(a,b):
            r=copy(a,b); f=P(a)
            if r: shutil.rmtree(f) if os.path.isdir(f) else os.remove(f)
            return r
        def size(p):
            f=P(p)
            return os.path.getsize(f) if os.path.isfile(f) else sum(os.path.getsize(os.path.join(d,x)) for d,_,fs in os.walk(f) for x in fs)
        def ls(p,kind):
            f=P(p); out=[]
            for n in sorted(os.listdir(f)) if os.path.isdir(f) else []:
                isd=os.path.isdir(os.path.join(f,n))
                if kind=='all' or (kind=='dir')==isd: out.append(s.lua.table_from(dict(name=n,path=p.rstrip('/')+'/'+n,ext=n.rsplit('.',1)[-1] if '.' in n else '',directory=isd)))
            return s.lua.table_from(out)
        def rename(p,n): f=P(p); os.rename(f,os.path.join(os.path.dirname(f),n))
        def makezip(z,parts):
            import zipfile
            with zipfile.ZipFile(P(z),'w') as h:
                for q in parts.values():
                    f=P(q); b=os.path.dirname(f)
                    if os.path.isfile(f): h.write(f,os.path.basename(f))
                    for d,_,fs in os.walk(f):
                        for x in fs: h.write(os.path.join(d,x),os.path.relpath(os.path.join(d,x),b))
            return True
        def scan(z):
            import zipfile
            try: return s.lua.table_from([s.lua.table_from(dict(name=n,pos=i,unsafe=0)) for i,n in enumerate(zipfile.ZipFile(P(z)).namelist())])
            except Exception: return None
        def delete(p):
            f=P(p)
            if os.path.isdir(f): shutil.rmtree(f)
            elif os.path.exists(f): os.remove(f)
        def mkdir(p): os.makedirs(P(p),exist_ok=True)
        def extract(a,b):
            import zipfile
            try: zipfile.ZipFile(P(a)).extractall(P(b))
            except Exception as e: s.log.append(f'EXTRACT-FAIL {a} {e}'); return 0
            return 1
        def crc(p):
            f=P(p); return zlib.crc32(open(f,'rb').read()) if os.path.isfile(f) else None
        def iolines(p):
            t=open(P(p),encoding='latin-1',newline='').read(); a=t.split('\n')
            if a and a[-1]=='': a.pop()
            it=iter(a); return lambda *x: next(it,None)
        def openf(p,m='r'):
            f=P(p)
            if 'r' in m and not os.path.isfile(f): return None
            os.makedirs(os.path.dirname(f),exist_ok=True)
            return s.lua.table(raw=1,_p=f,_m=m)
        s.py=dict(size=size,ls=ls,rename=rename,makezip=makezip,scan=scan,exists=exists,copy=copy,move=move,delete=delete,mkdir=mkdir,extract=extract,crc=crc,
          lines=iolines,rd=lambda p: open(P(p),encoding='latin-1',newline='').read() if os.path.isfile(P(p)) else None,
          wr=lambda p,t,m='w': (os.makedirs(os.path.dirname(P(p)),exist_ok=True),open(P(p),'a' if 'a' in m else 'w',encoding='latin-1',newline='').write(t)) and None,
          msg=lambda t,k=0: s.msgs.append(str(t)),isdir=lambda p: os.path.isdir(P(p)),
          get=lambda u,d: s.fetch(u,d), dofile=s.run)
        g['PY']=s.lua.table_from(s.py)
        s.lua.execute(r'''
        files={exists=PY.exists,copy=PY.copy,move=PY.move,delete=PY.delete,mkdir=PY.mkdir,extract=PY.extract,crc32=PY.crc,
          nopath=function(p) return (p:gsub("/+$",""):match("([^/]+)$")) or p end, ext=function(p) return p:match("%.([^%.]+)$") or "" end,
          info=function(p) return {directory=PY.isdir(p)} end, sizeformat=function(n) return n>=1048576 and string.format('%.1f MB',n/1048576) or string.format('%d KB',math.ceil(n/1024)) end,size=PY.size,rename=PY.rename,makezip=PY.makezip,scan=PY.scan,
          listdirs=function(p) return PY.ls(p,'dir') end,listfiles=function(p) return PY.ls(p,'file') end, cdir=function() return "" end}
        io.lines=PY.lines
        io.open=function(p,m) m=m or "r"
          if m:find("r") then local t=PY.rd(p); if not t then return nil end; return {read=function() return t end,close=function() end} end
          local b={}; return {write=function(_,d) b[#b+1]=d return true end,flush=function() return true end,close=function() PY.wr(p,table.concat(b),m); return true end} end
        dofile=PY.dofile
        LANGUAGE=setmetatable({},{__index=function(_,k) return k end})
        MODEL="Vita Fat"; FW="3.65"
        os.message=function(t,k) PY.msg(t,k); return 1 end; os.dialog=function(t) PY.msg(t); return true end
        os.delay=function() end; os.swversion=function() return FW end; os.access=function() return 1 end
        os.language=function() return "ITALIAN" end; os.taicfgreload=function() return 1 end; os.exit=function() error("EXIT",0) end
        hw={model=function() return MODEL end}
        http={download=function(u,d) return PY.get(u,d) and {headers={status_code=200}} or {headers={status_code=404}} end,get=function() return nil end}
        game={exists=function() return false end,install=function() return 1 end,delete=function() end}
        quickmenu_reborn_data_path=quickmenu_reborn_data_path
        ''')
    def fetch(s,u,d):
        s.http.append(u)
        if not s.net: return False
        f=s.path(d); os.makedirs(os.path.dirname(f),exist_ok=True); open(f,'wb').write(b'fake '+u.encode()); return True
