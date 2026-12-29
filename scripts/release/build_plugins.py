#!/usr/bin/env python3
"""One zip and one page of notes for each plugin made for this app: python3 build_plugins.py OUT

Reads version, files and sections from plugins.lua, so a release never says something else than the app.
A new plugin of ours goes in PLUGINS. Prints, for GitHub Actions, the list of releases."""
import json,re,sys,zipfile,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]; APP=ROOT/'AUTOPLUG2'
PLUGINS={
    'taizeppelin':dict(name='Tai Zeppelin',guide='taizeppelin.md',readme='zeppelin/README.md',licence='zeppelin/LICENSE',tried='Made and tested on a PS Vita 1000 (OLED), firmware 3.65 Ensō. **Still in development: what is new in 2.0 and 2.0.1 has yet to be tried on the console.**'),
    'rtlivearea':dict(name='RtLiveArea',guide='rtlivearea.md',readme='rtlivearea/README.md',licence='rtlivearea/LICENSE',tried='Made and tested on a PS Vita 1000 (OLED), firmware 3.65 Ensō. **2.2.1 is a beta, still in development: what is new has only passed the tests on a PC and on an emulated ARM CPU.**'),
    'settingsdeploy':dict(name='SettingsDeploy',guide='settingsdeploy.md',readme='settingsdeploy/README.md',licence='settingsdeploy/LICENSE',tried='Made and tested on a PS Vita 1000 (OLED), firmware 3.65 Ensō. **Still in development: what is new in 1.1 has yet to be tried on the console.**'),
    'rtexplorer':dict(name='Esplora Risorse',guide='rtexplorer.md',readme='explorer/README.md',licence='explorer/LICENSE',tried='**1.1 is a beta that has not been tried on a console yet**: it has only passed tests on a PC and on an emulated ARM CPU.'),
}
def record(key):
    for r in re.split(r'\n(?=\{ name = )',(APP/'plugins/plugins.lua').read_text(encoding='utf-8')):
        if re.search(r'path = "%s\.s[ku]prx"'%key,r): return r
    raise SystemExit('not in plugins.lua: '+key)
def one(r,k): m=re.search(r'\b%s = "([^"]*)"'%k,r); return m[1] if m else None
def build(key,out):
    p,r=PLUGINS[key],record(key); file=one(r,'path'); ver=re.search(r'\d+(\.\d+)+',one(r,'v'))[0]
    m=re.search(r'\bsections = \{([^}]*)\}',r); sections=[one(r,'section')]+(re.findall(r'"([^"]+)"',m[1]) if m else [])
    lines='\n'.join('*%s\nur0:tai/%s'%(s,file) for s in sections); data=(APP/'resources/plugins'/file).read_bytes()
    first='\n`taizeppelin.skprx` goes on the first line under `*KERNEL`.\n' if 'top = true' in r else ''
    extra=re.findall(r'\{file="([^"]+)", to="([^"]+)"',(re.search(r'extra = \{(.*?)\}\}',r) or ['',''])[1]+'}')
    more=''.join(f'\nCopy `{a}` to `{b}`.\n' for a,b in extra)
    howto=f'''Copy `{file}` to `ur0:tai/`, add these lines to `ur0:tai/config.txt` and restart. Keep a copy of `config.txt` on a PC first.
{more}{first}
```
{lines}
```

If the Vita does not start, turn it on holding **L**: plugins are skipped.
'''
    base=f'{key}-v{ver}'; z=out/f'{base}.zip'
    with zipfile.ZipFile(z,'w',zipfile.ZIP_DEFLATED) as f:
        def put(n,b): i=zipfile.ZipInfo(f'{base}/{n}',(2026,1,1,0,0,0)); i.compress_type=zipfile.ZIP_DEFLATED; f.writestr(i,b)
        put(file,data); [put(a,(APP/'resources/plugins'/a).read_bytes()) for a,_ in extra]; put('INSTALL.md',f'# {p["name"]} {ver}\n\n{howto}'); put('LICENSE.txt',(ROOT/p['licence']).read_bytes())
        for g in sorted((APP/'guides').glob('*/'+p['guide'])): put(f'guides/{g.parent.name}.md',g.read_bytes())
    guide=(APP/'guides/ENGLISH_US'/p['guide']).read_text(encoding='utf-8'); guide=re.sub(r'^#[^\n]*\n+','',guide)
    italian=re.sub(r'^#[^\n]*\n+','',(APP/'guides/ITALIAN'/p['guide']).read_text(encoding='utf-8'))
    url='https://github.com/SilverCrow2323/AutoPlugin-Rt3'; shot=(re.findall(r'shots = \{"([^"]+)"',r) or [None])[0]
    raw='https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/docs/logo'; logo={'taizeppelin':'tai-zeppelin'}.get(key,key); label=key.replace('tai','')
    (out/f'{base}.md').write_text(f'''<p align="center"><img src="{raw}/{logo}.png" alt="{p["name"]}" width="560"></p>

A plugin made within AutoPlugin Rt:3. {p['tried']}

'''+(f'![{p["name"]}](https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/screenshots/{shot})\n\n' if shot else '')+f'''## Install

With [AutoPlugin Rt:3]({url}/releases/latest): *Vita plugins*, find it, press Square. By hand:

{howto}
{guide}
<details><summary>Guida in italiano</summary>

{italian}
</details>

The zip has the guide in eleven languages. [How it works]({url}/blob/master/{p['readme']})

SHA-256 of `{file}`: `{hashlib.sha256(data).hexdigest()}`

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="{raw}/spdw-factory-{label}-dark.png"><img src="{raw}/spdw-factory-{label}-light.png" alt="SPDW Factory" width="200"></picture></p>
''',encoding='utf-8')
    return dict(tag=base,name=f'{p["name"]} {ver}',zip=z.name,notes=f'{base}.md',beta='beta' in one(r,'v'))
if __name__=='__main__':
    out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
    print(json.dumps([build(k,out) for k in PLUGINS]))
