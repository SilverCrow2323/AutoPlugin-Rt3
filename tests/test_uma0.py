"""UMA0! Toolset: its pages in Lua with the real engine, built for the PC, on a made-up uma0."""
import os, re, shutil, struct, subprocess, sys, tempfile, unittest, zlib
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, ROOT + '/tests')
from vita_ui import App
U = ROOT + '/umao/'; BIN = os.path.join(tempfile.gettempdir(), 'umao-engine-host')
def setUpModule():
    # the host's own file has the C library of the PC; the engine has its small one. What newer compilers refuse is refused here too
    strict = ['-Werror=incompatible-pointer-types', '-Werror=implicit-function-declaration', '-Werror=int-conversion', '-Werror=implicit-int']; base = ['gcc', '-std=gnu11', '-O1', '-g', '-w', '-fsanitize=address,undefined', '-I' + U + 'src', '-I' + U + 'engine'] + strict
    subprocess.run(base + ['-DTEST', '-c', '-o', BIN + '.o', U + 'host/plat_host.c'], check=True)
    subprocess.run(base + ['-include', U + 'engine/shim.h', '-o', BIN] + [U + 'engine/' + f for f in ('engine.c', 'shim.c', 'host.c')] + [U + 'src/' + f for f in ('core.c', 'bubble.c', 'setup.c', 'img.c')] + [BIN + '.o', '-lm'], check=True)
KERNEL = '*KERNEL\nur0:tai/storagemgr.skprx\n*main\nur0:tai/henkaku.suprx\n'
class Toolset(unittest.TestCase):
    def app(s, config=KERNEL, draw=False, lang='ITALIAN', env={}, games=(), uma=True, adrenaline=True, gcd='GCD=ux0\nMCD=uma0\n'):
        v = App(config=config, lang=lang, draw=draw, files=['ur0:tai/storagemgr.skprx', 'ur0:tai/henkaku.suprx'], games=games); s.addCleanup(v.close); v.procs = []
        if uma:
            t = tempfile.mkdtemp(); s.addCleanup(shutil.rmtree, t, True); subprocess.run([sys.executable, U + 'tools/fake.py', t, ROOT + '/AUTOPLUG2/resources/plugins/umabridge.skprx'], check=True, stdout=subprocess.DEVNULL); shutil.copytree(t, v.fs, dirs_exist_ok=True)
        v.write('ur0:tai/config.txt', config); v.lua.execute('tai.load() CONFIG_START=table.concat(tai.raw,"\\n")'); v.exists = lambda p: os.path.exists(v.path(p))
        if gcd: v.write('ur0:tai/storage_config.txt', gcd)
        if adrenaline and uma: assert os.path.isdir(v.fs + '/ux0/app/RETROLNCR') or os.path.isdir(v.fs + '/ux0/app/ADRLANCHR')
        def load(p):
            s.assertTrue(p.endswith('resources/umao.suprx')); e = subprocess.Popen([BIN], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=open(v.fs + '/err.txt', 'w'), text=True, env={**os.environ, 'ROOT': v.fs, **env}); v.procs.append(e); turn(None); return 1
        def turn(_):
            for e in v.procs:
                if _ is not None: e.stdin.write('\n'); e.stdin.flush()
                while True:
                    l = e.stdout.readline()
                    if not l: raise Exception('engine: ' + open(v.fs + '/err.txt').read()[:3000])
                    if l.strip() == '.': break
        def stop():
            for e in v.procs: e.stdin.close(); e.wait(); e.stdout.close()
        s.addCleanup(stop)
        v.g.LOAD_, v.g.TURN_ = load, turn
        v.lua.execute('''os.requireu=function(p) return LOAD_(p) end os.delay=function() TURN_(1) end
            os.devinfo=function(p) if not files.exists(p) then return nil end if p=="uma0:" then return {max=15900000000,free=3400000000,used=12500000000} end return {max=250000000000,free=9000000000,used=1} end
            game.launch=function(id) LAUNCHED=id error("LAUNCHED",0) end''')
        return v
    def play(s, v, keys):
        try: v.play('uma0_menu()', keys)
        except Exception as e:
            if 'LAUNCHED' not in str(e) and 'RESTART' not in str(e): raise
        return v.g.LAUNCHED
    def test_reads(s):
        v = s.app(draw=True); out = os.environ.get('SHOTS'); s.play(v, [''] * 90 + ['@list', '', 'triangle', '', '@card', '', 'cancel', '', 'start', '', '@menu', '', 'cancel', 'cancel'])
        for n in ('list', 'card', 'menu'):
            s.assertIn(n, v.shots)
            if out: v.shots[n].convert('RGB').save(f'{out}/{n}.png')
    def to(s, v, title, key):
        """the keys that bring to a game, in the order of the names, and what is pressed on it"""
        names = sorted(['broken.iso', 'Copper Sky', 'Dust Harbour', 'Glass Runner', 'Moss Kingdom', 'Neon Meridian', 'Pixel Forge', 'Sand Clock', 'Velvet Circuit'] if 0 else s.names(v), key=str.lower)
        return [''] + ['down'] * names.index(title) + [key]
    def names(s, v):
        if not hasattr(v, 'all'):
            s.play(v, ['', 'cancel']); v.all = [l.split('\t')[8] for l in v.read('ux0:data/AUTOPLUGRT/uma0/list.txt').split('\n') if '\t' in l]; v.msgs.clear()
        return v.all
    def test_vita_from_nothing(s):
        """X on a game without bubble and without plugin: the bubble is made, the plugin goes in config.txt and is turned on, the game starts"""
        v = s.app(); k = s.to(v, 'Neon Meridian', 'accept'); s.assertEqual(s.play(v, k + [''] * 9), 'PCSE90001')
        s.assertIn('ur0:tai/umabridge.skprx', v.read('ur0:tai/config.txt')); s.assertTrue(v.read('ur0:tai/config.txt').startswith('*KERNEL\nur0:tai/storagemgr.skprx\n')); s.assertTrue(v.exists('ur0:tai/umabridge.skprx'))
        for f in ('app/PCSE90001/umadiver.txt', 'patch/PCSE90001/umadiver.txt', 'app/PCSE90001/eboot.bin', 'user/00/savedata/PCSE90001/save.dat', 'license/app/PCSE90001/a.rif'): s.assertTrue(v.exists('ux0:' + f), f)
        s.assertFalse(v.exists('ux0:app/PCSE90001/data')); s.assertFalse(v.exists('ux0:data/umadiver/work')); s.assertFalse(v.exists('ux0:data/AUTOPLUGRT/pending.txt'))
        s.assertIn('PCSE90001', v.read('ur0:data/umadiver/last.txt')); s.assertRegex(v.read('ux0:data/umadiver/settings.txt'), r'item 0 1 uma0:app/PCSE90001'); s.assertEqual(len(v.msgs), 1, v.msgs)
        # opened again: the plugin has written nothing of it, which is said once
        v.msgs.clear(); v.g.LAUNCHED = None; v.answer = 0; s.play(v, ['', 'cancel']); s.assertTrue(any('PCSE90001' in m for m in v.msgs), v.msgs); v.msgs.clear(); s.play(v, ['', 'cancel']); s.assertEqual(v.msgs, [])
    def test_restart_first(s):
        v = s.app(); k = s.to(v, 'Pixel Forge', 'accept'); v.lua.execute('CONFIG_START=table.concat(tai.raw,"\\n") tai.put("main","ur0:tai/new.suprx") change=true')
        s.assertIsNone(s.play(v, k + [''] * 9 + ['cancel'] + [''] * 9 + ['cancel'])) # left: nothing starts
        s.assertEqual(s.play(v, [''] + k[1:] + [''] * 9 + ['down', 'accept'] + [''] * 9), 'HBREW0001' if 'HBREW0001' in v.read('ux0:data/AUTOPLUGRT/uma0/list.txt') else v.g.LAUNCHED); s.assertTrue(v.g.LAUNCHED); s.assertTrue(v.exists('ux0:data/AUTOPLUGRT/pending.txt'))
        # AutoPlugin opened again, the console is the same: still said. After a restart no more
        v.lua.execute('change=false CONFIG_START=table.concat(tai.raw,"\\n")'); s.assertTrue(v.g.uma_unsaved()); v.write('ux0:data/AUTOPLUGRT/pending.txt', '1000'); s.assertFalse(v.g.uma_unsaved())
    def test_restart_chosen(s):
        v = s.app(); k = s.to(v, 'Pixel Forge', 'accept'); v.lua.execute('CONFIG_START=table.concat(tai.raw,"\\n") tai.put("main","ur0:tai/new.suprx") change=true exit_bye_bye=function() GONE=true end')
        s.play(v, k + [''] * 9 + ['accept'] + [''] * 9 + ['cancel']); s.assertTrue(v.g.GONE); s.assertIsNone(v.g.LAUNCHED)
    def test_psp(s):
        v = s.app(); k = s.to(v, 'Copper Sky', 'accept'); s.assertIn(s.play(v, k + ['']), ('RETROLNCR', 'ADRLANCHR')); b = open(v.path('ux0:app/%s/data/boot.bin' % v.g.LAUNCHED), 'rb').read(); s.assertEqual((b[:3], len(b)), (b'ABB', 320)); s.assertIn(b'uma0:pspemu/', b)
        s.assertNotIn('umabridge', v.read('ur0:tai/config.txt')) # PSP does not need it
        s.play(v, k[:-1] + ['triangle', '', 'down', 'accept', '', 'cancel', 'cancel']); s.assertTrue(v.exists('ux0:app/PSPEMU001/sce_sys/livearea/contents/bg0.png')); s.assertEqual(open(v.path('ux0:app/PSPEMU001/sce_sys/icon0.png'), 'rb').read()[25], 3)
        v.lua.execute('psp_home=function() PSP=true end'); shutil.rmtree(v.path('ux0:app/PSPEMUCFW')); v.g.LAUNCHED = None; s.assertIsNone(s.play(v, k + ['', 'cancel'])); s.assertTrue(v.g.PSP)
    def test_whole_copy(s):
        v = s.app(); k = s.to(v, 'Dust Harbour', 'triangle'); s.play(v, k + ['', 'down', 'down', 'accept', '', 'cancel', '', 'cancel']); s.assertTrue(v.exists('ux0:app/PCSB90002/data/big.bin')); s.assertFalse(v.exists('ux0:app/PCSB90002/umadiver.txt')); s.assertNotIn('umabridge', v.read('ur0:tai/config.txt'))
        s.assertEqual(s.play(v, k[:-1] + ['accept', '', '']), 'PCSB90002'); s.assertNotIn('umabridge', v.read('ur0:tai/config.txt'))
    def test_refused(s):
        v = s.app(env={'REFUSE': '1'}); k = s.to(v, 'Neon Meridian', 'accept'); s.assertIsNone(s.play(v, k + ['', '', 'cancel'])); s.assertTrue(any('80AA0001' in m for m in v.msgs), v.msgs); s.assertFalse(v.exists('ux0:app/PCSE90001')); s.assertNotIn('umabridge', v.read('ur0:tai/config.txt'))
    def test_no_space(s):
        v = s.app(env={'FREE': '1000'}); k = s.to(v, 'Neon Meridian', 'accept'); s.assertIsNone(s.play(v, k + ['', '', 'cancel'])); s.assertEqual(len(v.msgs), 2)
    def test_menu(s):
        v = s.app(); s.play(v, ['', 'start', '', 'down', 'accept', '', 'cancel', 'cancel']); s.assertEqual(v.read('ur0:data/umadiver/way.txt'), '2')
        s.play(v, ['', 'start', '', 'accept'] + [''] * 9 + ['cancel', 'cancel']); s.assertIn('umabridge.skprx', v.read('ur0:tai/config.txt')); s.assertIsNone(v.g.LAUNCHED); s.assertFalse(v.g.change)
        v.g.OSK = 'neon'; s.play(v, ['', 'start', '', 'down', 'down', 'down', 'accept', '', 'cancel', '', 'cancel', 'cancel'])
    def test_favourites(s):
        v = s.app(); s.names(v); v.write('ux0:data/umadiver/settings.txt', 'sort 0\nlist 1\nlang 1\nfont 2\nitem 1 7 uma0:app/GONE00001\n'); s.play(v, ['', 'square', '', 'cancel']); t = v.read('ux0:data/umadiver/settings.txt')
        for l in ('list 1', 'font 2', 'item 1 7 uma0:app/GONE00001'): s.assertIn(l, t)
        s.assertEqual(len(re.findall(r'(?m)^item 1 ', t)), 2); s.assertEqual(len(re.findall('(?m)^sort', t)), 1)
    def test_kinds(s):
        for gcd, kind in (('GCD=ux0\nMCD=uma0\n', 'sony'), ('MCD=ux0\nGCD=uma0\n', 'sd'), ('GCD=ux0\nUMA=uma0\n', 'usb'), ('GCD=ux0\nINT=uma0\n', 'int'), ('', 'other')):
            v = s.app(gcd=gcd); c = v.g.uma_card(); s.assertEqual((c.kind, c.gb), (kind, 16), gcd)
        for size, gb in ((3900000000, 4), (7900000000, 8), (31200000000, 32), (63800000000, 64), (128000000000, 128), (62534975488, 64)): v.g.SIZE = size; v.lua.execute('os.devinfo=function(p) return {max=SIZE,free=1} end'); s.assertEqual(v.g.uma_card().gb, gb)
    def test_without_uma0(s):
        v = s.app(uma=False, adrenaline=False, draw=True); v.lua.execute('sd2vita=function() SD=true end'); s.play(v, ['', '@no', '', 'accept', '', 'cancel']); s.assertTrue(v.g.SD); s.assertEqual(v.procs, [])
        if os.environ.get('SHOTS'): v.shots['no'].convert('RGB').save(os.environ['SHOTS'] + '/no.png')
    def test_engine_missing(s):
        v = s.app(); v.lua.execute('os.requireu=function() return 0 end os.delay=function() end'); s.play(v, ['', 'cancel']); s.assertEqual(len(v.msgs), 1)
    def test_in_the_app(s):
        v = s.app(); rec = next(p for p in v.g.plugins.values() if p.path == 'umabridge.skprx'); s.assertTrue(v.g.plugin_setup(rec)); s.assertIsNone(rec.vpk); s.assertIsNone(v.g.plugin_companion(rec))
        v.lua.execute('uma0_menu=function() OPENED=true end'); v.play('games_menu()', ['', 'accept', '', 'cancel']); s.assertTrue(v.g.OPENED)
    def test_languages(s):
        for l in os.listdir(ROOT + '/AUTOPLUG2/lang'):
            if l != 'Langdatabase.lua': s.assertEqual(len(re.findall(r'"RT_U0_', open(ROOT + '/AUTOPLUG2/lang/' + l, encoding='utf-8').read())), 110, l)
    def test_every_language_on_screen(s):
        out = os.environ.get('SHOTS')
        for l in ('GERMAN', 'RUSSIAN', 'JAPANESE'):
            v = s.app(lang=l, draw=True); s.play(v, [''] * 40 + ['@list', '', 'start', '', '@menu', '', 'cancel', 'cancel'])
            if out: v.shots['list'].convert('RGB').save(f'{out}/{l}.png')
class Shim(unittest.TestCase):
    def test_print(s):
        c = tempfile.mkdtemp(); s.addCleanup(shutil.rmtree, c); open(c + '/t.c', 'w').write('''
#include <stdio.h>
#include <string.h>
int shim_print(char *, size_t, const char *, ...); int shim_scan(const char *, const char *, char *, long long *);
#define E(...) do { char a[40], b[40]; int x = snprintf(a, 40, __VA_ARGS__), y = shim_print(b, 40, __VA_ARGS__); if (x != y || strcmp(a, b)) { printf("%s != %s\\n", a, b); return 1; } } while (0)
int main(void) { E("%s/%s", "a", "b"); E("%.9s|", "PCSE900012"); E("%.*s", 3, "abcdef"); E("%d %u %d", -5, 4000000000u, 0); E("%08X %X", 0xAB, 0x1234); E("PSPEMU%03d", 7); E("%lld %lld", -123456789012LL, 1LL << 60); E("100%%"); E("%s", "0123456789012345678901234567890123456789012345"); E("%05d", -42); E("%4d|", 7);
 char id[12]; long long z = 0; if (shim_scan("PCSE90001 123\\n", "", id, &z) != 2 || z != 123 || strcmp(id, "PCSE90001") || shim_scan("x", "", id, &z) != 1 || shim_scan("", "", id, &z)) return 2; return 0; }'''); subprocess.run(['gcc', '-w', '-o', c + '/t', c + '/t.c', U + 'engine/shim.c'], check=True); s.assertEqual(subprocess.run([c + '/t']).returncode, 0)
if __name__ == '__main__': unittest.main()
