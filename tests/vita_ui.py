"""Screen, buttons, network and the whole-app boot for vita_sim (Pillow only for pictures)."""
import os,re,io,shutil,tempfile,zipfile
from vita_sim import Vita
HERE=os.path.dirname(os.path.abspath(__file__)); SRC=os.path.join(HERE,'..','AUTOPLUG2')
class End(Exception): pass
class App(Vita):
    """The real app started on a fake Vita. keys: list of button names, one per frame ('' = nothing)."""
    def __init__(s,config=None,lang='ITALIAN',model='Vita Fat',fw='3.65',games=(),files=(),draw=False,standard=False):
        app=tempfile.mkdtemp(); s.tmp=[app,tempfile.mkdtemp()]
        shutil.copytree(SRC,app,dirs_exist_ok=True)
        if standard:
            for r in re.findall(r'\["(.+?)"\]',open(app+'/plugins/files.lua').read()): os.remove(app+'/resources/'+r)
        s.app_clean=set(os.listdir(app+'/resources/plugins'))
        super().__init__(app,s.tmp[1]); s.keys=[]; s.shots={}; s.img=None; s.want=None; s.answers={}; s.page=None; s.answer=1; s.first=False
        s.draw=draw; s.boot(config,lang,model,fw,games,files)
    def close(s):
        for t in s.tmp: shutil.rmtree(t,ignore_errors=True)
    # --- network: serves plausible files for any catalogue URL
    def fetch(s,u,d):
        s.http.append(u)
        if not s.net: return False
        f=s.path(d); os.makedirs(os.path.dirname(f),exist_ok=True)
        if s.page: data=s.page
        elif u in s.answers: data=s.answers[u]
        elif u.lower().endswith('.vpk') and '/AUTOPLUG2/' not in u:
            import io,zipfile
            b=io.BytesIO(); z=zipfile.ZipFile(b,'w'); z.writestr('eboot.bin','fake '*400+u); z.close(); data=b.getvalue()
        elif 'raw.githubusercontent.com' in u and '/AUTOPLUG2/' in u:
            # like GitHub: upper and lower case matter
            p=os.path.join(SRC,u.split('/AUTOPLUG2/')[1])
            if not os.path.isfile(p) or os.path.basename(p) not in os.listdir(os.path.dirname(p)): return False
            data=open(p,'rb').read()
        elif u.endswith(('prx',)): data=b'SCE\0'+u.encode()
        elif u.endswith('.png'): data=b'\x89PNG'
        elif u.endswith(('.zip','.vpk')): data=s.archive(u)
        else: return False
        with open(f,'wb') as h: h.write(data)
        return True
    def archive(s,u):
        b=io.BytesIO(); z=zipfile.ZipFile(b,'w'); done=set()
        for r in s.g.plugins.values():
            if r.archive_url==u:
                dirs=list(r.archive_dirs.values()) if r.archive_dirs else ['']
                names=[r[k] for k in ('path','path2','path3','qm','config') if r[k]]+[e.file for e in (r.extra.values() if r.extra else [])]
                for n in names:
                    if n not in done: done.add(n); z.writestr(dirs[-1]+n,b'SCE\0'+n.encode())
        z.writestr('LICENSE','x'); z.close(); return b.getvalue()
    def boot(s,config,lang,model,fw,games,files):
        g=s.g
        if config is not None: s.write('ur0:tai/config.txt',config)
        for f in files:
            if not os.path.exists(s.path(f)): s.write(f,'SCE\0old')
        def nextkey():
            return ""  # outside play() nobody presses anything
        def flip():
            if s.want: s.shots[s.want]=s.img.copy(); s.want=None
        def shot(k): s.want=k
        g['UI']=s.lua.table_from(dict(key=nextkey,flip=flip,text=s.text,rect=s.rect,grad=s.grad,width=s.width,setfont=s.setfont,real=s.path,circ=s.circ,line=s.line,part=s.part,load=s.load,blit=s.blit,answer=lambda: s.answer,shot=shot))
        g['MODEL_'],g['FW_'],g['LANG_']=model,fw,lang
        g['GAMES_']=s.lua.table_from([s.lua.table_from(dict(id=i,title=t)) for i,t in games])
        s.lua.execute(r'''
        MODEL,FW=MODEL_,FW_
        os.language=function() return LANG_ end
        os.message=function(t,k) PY.msg(t,k); return UI.answer() end
        os.dialog=function(t) PY.msg(t); return UI.answer()==1 end
                files.nofile=function(p) return (p:gsub("[^/]*$","")) end; files.list=function(p) return PY.ls(p,'all') end
        files.exists=function(p) return PY.exists(p) end
        local ropen=io.open
        io.open=function(p,m) if (m or "r"):find("r") then local t=PY.rd(p); if not t then return nil end
            local at=0
            return {read=function(_,n) if type(n)=="number" then if at>=#t then return nil end local r=t:sub(at+1,at+n) at=at+n return r end return t:sub(at+1) end,seek=function(_,w,off) off=off or 0 if w=="end" then at=#t+off elseif w=="set" then at=off elseif w=="cur" then at=at+off end return at end,close=function() end} end
          return ropen(p,m) end
        color=setmetatable({new=function(r,g,b,a) return r+g*256+b*65536+(a or 255)*16777216 end,loadpalette=function() end},{})
        debug.setmetatable(0,{__index={a=function(c,a) return c%16777216+math.floor(a)*16777216 end}})
        for k,v in pairs{white={255,255,255},black={0,0,0},yellow={255,255,0},green={0,255,0},red={255,0,0},blue={0,0,255},orange={255,165,0},gray={160,160,160},shine={255,255,255,100}} do color[k]=color.new(unpack(v)) end
        __ALEFT,__ACENTER,__ARIGHT,__SLEFT=0,1,2,3; __DIALOG_MODE_OK_CANCEL=1; __IMG_FILTER_LINEAR=1; __GAME_LIST_APP=1; __FONT_TYPE_PGF,__FONT_TYPE_PVF=1,2
        screen={print=function(x,y,t,sz,c,s,al,w) if type(sz)~="number" then sz=1 end UI.text(x,y,tostring(t),sz,c or color.white,al or 0,w or 0) return x end,
          textwidth=function(t,sz) return UI.width(tostring(t),sz or 1) end,flip=function() UI.flip() end,clear=function() end,buffertoimage=function() end}
        draw={fillrect=function(x,y,w,h,c) UI.rect(x,y,w,h,c,true) end,rect=function(x,y,w,h,c) UI.rect(x,y,w,h,c,false) end,
          gradrect=function(x,y,w,h,a,b,c,d) UI.grad(x,y,w,h,a or 0,b or 0,c or 0,d or 0) end,circle=function(x,y,r,c) UI.circ(x,y,r,c) end,line=function(x,y,a,b,c) UI.line(x,y,a,b,c) end}
        local IM={__index={blit=function(s,x,y,sx,sy,w,h,a) if sy then UI.part(s.p,x,y,sx,sy,w,h,a or 255) else UI.blit(s.p,x,y,-1,s.w,s.h,sx or 255) end end,blitsprite=function(s,x,y,n) UI.blit(s.p,x,y,n,s.w,s.h) end,
          resize=function(s,w,h) s.w,s.h=w,h end,flipv=function() end,setfilter=function() end,center=function() end}}
        image={load=function(p,w,h) if PY.exists(p) then return setmetatable({p=p,w=w,h=h},IM) end end}
        buttons={released={},analogly=0,analogry=0,homepopup=function() end,interval=function() end,assign=function() return 1 end}
        buttons.read=function() local k=UI.key() buttons.held={} if k:sub(-1)=="+" then k=k:sub(1,-2) buttons.held.circle=k=="cancel" end  -- "cancel+": still down
          for _,b in ipairs{"up","down","left","right","l","r","accept","cancel","square","triangle","start","select"} do buttons[b]=(k==b); buttons.released[b]=(k==b) end buttons.cross,buttons.circle=buttons.accept,buttons.cancel buttons.released.cross,buttons.released.circle=buttons.accept,buttons.cancel end
        touch={front={{x=0,y=0}},read=function() local t=TOUCH and table.remove(TOUCH,1) or {} touch.front[1]={x=t[1] or 0,y=t[2] or 0,pressed=t[3]=="down",released=t[3]=="up",held=t[3]=="held"} end}
        osk={init=function() return OSK end}; power={tick=function() end,restart=function() error("RESTART",0) end}
        sound={load=function() end,loop=function() end}; splash={zoom=function() end} math.random=math.random; font={load=function(p) return PY.exists(p) and {p=UI.real(p)} or nil end,setdefault=function(f) UI.setfont(type(f)=="table" and f.p or "") end,type=function() return 2 end}
        channel={new=function(p) return {push=function() end,pop=function() return (p==nil or p=='PLUGINS_PORT') and cont_global or atomic.new(0) end,available=function() return 0 end} end}
        atomic={new=function(v) return {get=function() return v end,set=function(_,n) v=n end,lost=function() end} end}
        thread={new=function() return {} end}; wlan={isconnected=function() return true end}
        INI={} ini={read=function(_,a,b,d) local v=INI[a..'/'..b] if v==nil then return d end return v end,write=function(_,a,b,v) INI[a..'/'..b]=tostring(v) end}
        __GAME_LIST_ALL=0 for _,k in ipairs{"UX02UR0","UX02UMA0","UR02UX0","UR02UMA0","UMA02UX0","UMA02UR0"} do _G["__GAME_MOVE_"..k]=k end
        __GAME_LIST_SYS=9 game.list=function(k) if k==9 then return {{id='NPXS10015',title='Settings'},{id='NPXS10009',title='Music'}} end local t={} for i=1,#GAMES_ do local g=GAMES_[i]; t[i]={id=g.id,title=g.title,path=g.path or "ux0:app/"..g.id,version="01.00",sdk=g.id:sub(1,3)=="PCS" and "865" or "0",type="gd"} end return t end
        game.info=function(p) return nil end game.launch=function(id) LAUNCHED=id end game.details=function(id) return {title=id,version="01.00"} end
        game.delete=function(id) for i=#GAMES_,1,-1 do if GAMES_[i].id==id then PY.delete(GAMES_[i].path or "ux0:app/"..id) table.remove(GAMES_,i) return 1 end end return 0 end
        game.move=function(id,how,size) local to=how:match("2(%w+)$"):lower()..":app/" for i=1,#GAMES_ do local g=GAMES_[i] if g.id==id then PY.mkdir(to) PY.move(g.path or "ux0:app/"..id,to) g.path=to..id return 1 end end return -1 end
        game.exists=function(id) for i=1,#GAMES_ do if GAMES_[i].id==id then return true end end return false end
        INSTALLED={} game.install=function(p) INSTALLED[#INSTALLED+1]=p end
        html={parsefile=function() end}; devices=setmetatable({},{__index=function() return function() end end})
        os.access=function() return 1 end os.titleid=function() return 'RTAP00001' end popup_menu=popup_menu
        os.restart=function() error("RESTART",0) end; os.devinfo=function(p) return PY.exists(p) and {free=FREE or 5000000000,max=9000000000,used=4000000000} or nil end; math.randomseed=function() end
        ''')
        g['CONVERT']=lambda p: __import__('onelua_dialect').convert(open(s.path(p),encoding='latin-1').read())
        s.lua.execute('loadfile=function(p) return loadstring(CONVERT(p),"@"..p) end')
        s.run('git/shared.lua'); s.lua.execute('cont_global=atomic.new(0) __LANG=LANG_ __AUTO=0 __UPDATE=0 _update,_autotai="",""')
        s.lua.execute('back,back2=image.load("imgs/back1.png"),image.load("imgs/back2.png") buttonskey=image.load("imgs/buttons.png",20,20) buttonskey2=image.load("imgs/buttons2.png",20,20) buttonskey3=image.load("imgs/buttons3.png",35,25)')
        for f in ('scripts/language.lua','scripts/commons.lua','scripts/report.lua','scripts/scroll.lua','addons/motion.lua','addons/homefx.lua','scripts/ui.lua','scripts/sfx.lua','scripts/tai.lua'):
            s.run(f)
        s.lua.execute('__PATH_INI="ux0:data/AUTOPLUGRT/config.ini" ui.load() snow=false tai.load()')
        for f in ('scripts/psvita/history.lua','scripts/psvita/menu_psvita.lua','scripts/extras/menu_extras.lua','scripts/psp/psp.lua','scripts/psp/adrenaline.lua','scripts/psp/setup.lua','scripts/settings/menu_settings.lua','scripts/extras/downloads.lua','scripts/extras/jpoverlay.lua','scripts/extras/apps.lua','scripts/extras/installers.lua','scripts/extras/appcard.lua','scripts/update.lua','scripts/extras/appmanager.lua','scripts/extras/uma0.lua','scripts/extras/care.lua','scripts/extras/toolkit.lua','scripts/extras/vpn.lua','scripts/extras/notes.lua','scripts/extras/newsfiles.lua','scripts/extras/catalognews.lua','scripts/extras/newsletter.lua','scripts/extras/lab.lua','scripts/extras/updates.lua','scripts/extras/quick.lua','scripts/extras/finder.lua','scripts/extras/restart.lua','scripts/homes.lua','scripts/feed.lua'): s.run(f)
        s.lua.execute('snow=false img2splashbin=function() end')
    def start(s,keys=()):
        """Runs script.lua itself, like the Vita does; the thread gets a Lua state of its own."""
        s.thread_errors=[]
        def spawn(p):
            t=Vita(s.app,s.fs); t.net=s.net; t.fetch=s.fetch
            t.lua.execute('wlan={isconnected=function() return true end} CONT=0 channel={new=function(p) return {pop=function() return {get=function() return 0 end,set=function(_,n) if p=="PLUGINS_PORT" then CONT=n end end,lost=function() end} end} end}')
            try: t.run(p)
            except Exception as e: s.thread_errors.append(str(e)[:300])
            s.count=t.lua.eval('CONT')
        s.g['SPAWN']=spawn
        # the end of the buttons comes out of the guard of report.lua like closing the app does
        s.lua.execute('xpcall=function(f) f() return true end')
        # the answers of os.message come from the test, whatever window the app puts in its place
        s.lua.execute('do local m,d=os.message,os.dialog if m then os.message,os.dialog=nil,nil setmetatable(os,{__index={message=m,dialog=d},__newindex=function(t,k,v) if k~="message" and k~="dialog" then rawset(t,k,v) end end}) end end')
        if not s.first: s.lua.execute('INI["LOOK/lab"]=INI["LOOK/lab"] or "1" INI["LOOK/first"]="1" for l in io.lines("news/index.txt") do local id,rev=l:match("^([^|]+)|[^|]+|(%d+)") INI["NEWS/"..id]=rev end')
        s.lua.execute('if INI["LOOK/intro"]==nil then INI["LOOK/intro"]="0" end files.read,files.write=nil,nil thread={new=function(p) SPAWN(p) return {geterror=function() end} end} change,ReloadConfig=nil,nil')
        return s.play('dofile("script.lua")',list(keys))
    def play(s,call,keys):
        """Runs a screen with these buttons; '@name' takes a picture of the next frame."""
        s.keys=[]; 
        for k in keys: s.keys.append(k)
        real=s.keys
        def nextkey():
            while s.keys and s.keys[0].startswith('@'): s.want=s.keys.pop(0)[1:]
            if not s.keys: raise End()
            return s.keys.pop(0)
        s.g.UI.key=nextkey
        try: return s.lua.execute(call)
        except End: return 'open'
    # --- drawing
    def font(s,z):
        from PIL import ImageFont
        s.fonts=getattr(s,'fonts',{}); n=max(8,round(17*z)); f=getattr(s,'face','') or '/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf'
        if (f,n) not in s.fonts: s.fonts[f,n]=ImageFont.truetype(f,n)
        return s.fonts[f,n]
    def setfont(s,p): s.face=p if p.lower().endswith('.ttf') else ''
    def txt(s,t):
        try: return t.encode('latin-1').decode('utf-8')
        except UnicodeError: return t
    def width(s,t,z): return s.font(z).getlength(s.txt(t)) if s.draw else len(t)*8*z
    def rgba(s,c): c=int(c); return (c&255,c>>8&255,c>>16&255,c>>24&255)
    def lay(s,box,f):
        from PIL import Image,ImageDraw
        if s.img is None: s.img=Image.new('RGBA',(960,544))
        l=Image.new('RGBA',(960,544)); f(ImageDraw.Draw(l)); s.img.alpha_composite(l)
    def text(s,x,y,t,z,c,al,w):
        if not (s.draw and s.want): return
        t=s.txt(t); f=s.font(z)
        if al!=3 and w:
            while t and f.getlength(t)>w: t=t[:-1]
        tw=f.getlength(t); x-= tw/2 if al==1 else tw if al==2 else 0
        s.lay(0,lambda d:(d.text((x+1,y+1),t,font=f,fill=(0,0,0,180)),d.text((x,y),t,font=f,fill=s.rgba(c))))
    def rect(s,x,y,w,h,c,fill):
        if s.draw and s.want and w>0 and h>0: s.lay(0,lambda d:d.rectangle((x,y,x+w-1,y+h-1),fill=s.rgba(c) if fill else None,outline=None if fill else s.rgba(c)))
    def circ(s,x,y,r,c):
        if s.draw and s.want: s.lay(0,lambda d:d.ellipse((x-r,y-r,x+r,y+r),fill=s.rgba(c)))
    def line(s,x,y,a,b,c):
        if s.draw and s.want: s.lay(0,lambda d:d.line((x,y,a,b),fill=s.rgba(c)))
    def grad(s,x,y,w,h,a,b,c,e):
        if not(s.draw and s.want): return
        p,q=s.rgba(a),s.rgba(c)
        s.lay(0,lambda d:[d.line((x,y+i,x+w,y+i),fill=tuple(int(p[k]+(q[k]-p[k])*i/h) for k in range(4))) for i in range(int(h))])
    def load(s,p): pass
    def pic(s,p):
        from PIL import Image
        s.pics=getattr(s,'pics',{})
        if p not in s.pics: s.pics[p]=Image.open(s.path(p)).convert('RGBA')
        return s.pics[p]
    def part(s,p,x,y,sx,sy,w,h,a):
        assert float(sx)>=0 and float(sy)>=0 and w>0 and h>0,(sx,sy,w,h)
        if not(s.draw and s.want): return
        from PIL import Image
        im=s.pic(p).crop((int(sx),int(sy),int(sx+w),int(sy+h))); im=im.copy()
        if a<255: im.putalpha(im.getchannel('A').point(lambda v:int(v*a/255)))
        if s.img is None: s.img=Image.new('RGBA',(960,544))
        l=Image.new('RGBA',(960,544)); l.paste(im,(int(x),int(y))); s.img.alpha_composite(l)
    def blit(s,p,x,y,n,w,h,a=255):
        if not(s.draw and s.want): return
        from PIL import Image
        im=s.pic(p)
        if n>=0: im=im.crop((n*w,0,n*w+w,h))
        elif w: im=im.resize((int(w),int(h)))
        if a<255: im=im.copy(); im.putalpha(im.getchannel('A').point(lambda v:int(v*a/255)))
        if s.img is None: s.img=Image.new('RGBA',(960,544))
        l=Image.new('RGBA',(960,544)); l.paste(im,(int(x),int(y))); s.img.alpha_composite(l)
