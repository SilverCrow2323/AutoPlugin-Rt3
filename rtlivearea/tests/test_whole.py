#!/usr/bin/env python3
"""Both halves of the plugin on a PC, each a process of its own as on the console: apply, restart, starts that fail."""
import ctypes as C, os, shutil, subprocess, sys, tempfile, unittest, time, threading
import test_rtlivearea as T
HERE, TMP = T.HERE, T.TMP; SO = TMP + '/whole.so'
if __name__ == '__main__' or not os.path.exists(SO):
    subprocess.run(['gcc', '-std=gnu17', '-g', '-w', '-fPIC', '-c', '-Dmodule_start=order_start', '-Dmodule_stop=order_stop', '-I' + HERE + '/pc', '-I' + HERE + '/../src', HERE + '/../src/order_main.c', '-o', TMP + '/order_main.o'], check=True)
    subprocess.run(['gcc', '-std=gnu17', '-g', '-w', '-shared', '-fPIC', '-I' + HERE + '/pc', '-I' + HERE + '/../src', HERE + '/pc/pc.c', TMP + '/order_main.o', *(HERE + f'/../src/{f}.c' for f in ('order', 'apps', 'page', 'main', 'sql')), '-Wl,-z,muldefs', '-Wl,-Bsymbolic', '-lsqlite3', '-o', SO], check=True)
D = 'ur0/data/rtlivearea/'; DB = 'ur0/shell/db/app.db'
class Vita:
    def __init__(s, db): s.root = tempfile.mkdtemp(dir=TMP); os.makedirs(s.root + '/ur0/shell/db'); os.makedirs(s.root + '/ur0/data'); shutil.copy(db, s.root + '/' + DB)
    def do(s, code, **kw):  # in a process of its own
        r = subprocess.run([sys.executable, '-c', f'import ctypes as C,os,sys,threading,time\nos.environ["VITA"]={s.root!r}\nL=C.CDLL({SO!r}); L.pc_hook.restype=C.c_void_p; L.page_text.restype=C.c_char_p\n' + code], capture_output=True, text=True, env={**os.environ, 'VITA': s.root}); assert r.returncode == 0, r.stderr[-1500:]; return r.stdout
    def boot(s, ticks=400, extra=''): return s.do(f'{extra}\nL.pc_start(1); L.pc_run({ticks}); print(C.c_char_p(C.addressof(C.c_char.in_dll(L,"opened"))).value.decode())')
    def settings(s, code, shell=True):  # while the home screen's half goes on in its own process
        p = subprocess.Popen([sys.executable, '-c', f'import ctypes as C,time,os\nL=C.CDLL({SO!r})\nL.pc_start(1)\nL.pc_run(120)\nprint("up",flush=True)\nfor i in range(400): L.pc_run(105); time.sleep(.01)'], env={**os.environ, 'VITA': s.root}, stdout=subprocess.PIPE) if shell else None
        if p: p.stdout.readline()
        try: return s.do('''CB=C.CFUNCTYPE(C.c_int,C.c_int); cb=CB(lambda _: time.sleep(.02) or 0); C.c_void_p.in_dll(L,"pc_other").value=C.cast(cb,C.c_void_p).value
L.pc_start(0); C.CFUNCTYPE(C.c_int,C.c_char_p,C.c_int,C.c_void_p,C.c_int,C.c_void_p,C.c_void_p)(L.pc_hook(0x2DCC4AFA))(b"system_settings_core",0,None,0,None,None)
XML=b'<x plugin="system_settings_plugin"><setting_list id="m"><link id="henkaku_settings" a="b"/><setting_list id="z"></setting_list></setting_list></x>'
seen=[]; C.CFUNCTYPE(C.c_int,C.c_void_p,C.c_char_p,C.c_int,C.c_void_p)(L.pc_hook(0x19FE55A8))(None,XML,len(XML),None)
setting=C.CFUNCTYPE(C.c_int,C.c_char_p,C.c_char_p,C.c_int)(L.pc_hook(0xD72EA399)); put=lambda k,v: setting(b"/CONFIG/RTLA",k.encode(),v)
calls=(C.c_uint64*8)(); 
def press(i): r=L.on_button_pc(i.encode()); return r, L.page_text(b"rtla_error").decode() if r<0 else "", C.c_int.in_dll(L,"resets").value
''' + code)
        finally:
            if p: p.kill(); p.wait()
    def db(s): return T.look(s.root + '/' + DB)
    def state(s): return s.settings('print(L.page_text(b"rtla_t_state").decode())', shell=False)
    def log(s): return open(s.root + '/' + D + 'log.txt').read()
    def has(s, f): return os.path.exists(s.root + '/' + D + f)
class Whole(unittest.TestCase):
    def vita(s): return Vita(T.database([{0: T.A, 1: T.B, 2: T.SET, 3: T.D, 4: T.G(1)}, {0: T.G(3)}]))
    def test_all(s):
        v = s.vita(); first = v.db(); v.boot(); s.assertEqual(len(open(v.root + '/' + D + 'system.txt').read().splitlines()), 3)
        out = v.settings('put("hideNPXS10000",1); put("hideNPXS10002",1); print(press("rtla_b_apply"))'); s.assertEqual(out, "(0, '', 1)\n", v.log()); s.assertEqual(v.db(), first); s.assertTrue(v.has('go'))
        v.boot(); s.assertEqual(v.db(), ([{0: T.B, 1: T.SET, 2: T.G(1)}, {0: T.G(3)}], {}, [T.A, T.D]), v.log()); s.assertFalse(v.has('go') or v.has('trial') or v.has('new.db') or v.has('work.db')); s.assertEqual(len(open(v.root + '/' + D + 'system.txt').read().splitlines()), 3)
        s.assertIn('già così', v.settings('print(press("rtla_b_apply"))')); v.boot()
        s.assertEqual(v.settings('put("on",0); print(press("rtla_b_apply"))'), "(0, '', 1)\n"); v.boot(); s.assertEqual(v.db(), first); s.assertEqual(open(v.root + '/' + D + 'apps.cfg').read(), 'on=0\nmode=0\nhide=NPXS10000\nhide=NPXS10002\n')
    def test_open(s):
        v = s.vita(); v.boot(); s.assertEqual(v.settings('print(press("rtla_o_NPXS10001"))', shell=False), "(0, '', 0)\n"); s.assertTrue(v.has('open'))
        s.assertEqual(v.boot(200, 'import builtins').strip(), '')  # asked before the start: forgotten
        open(v.root + '/' + D + 'x', 'w'); s.assertEqual(v.do('L.pc_start(1); open(os.environ["VITA"]+"/ur0/data/rtlivearea/open","w").write("NPXS10001"); L.pc_run(130); print(C.c_char_p(C.addressof(C.c_char.in_dll(L,"opened"))).value.decode())').strip(), 'NPXS10001')
    def test_starts_that_fail(s):
        v = s.vita(); first = v.db(); v.boot(); v.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))')
        for i in range(3): v.boot(100); s.assertNotEqual(v.db(), first, i)
        v.boot(100); s.assertEqual(v.db(), first); s.assertIn('order of before is back', v.log()); s.assertFalse(v.has('trial') or v.has('places.dat')); v.boot(); s.assertEqual(v.db(), first)
    def test_nothing_is_lost_when_a_step_fails(s):
        for k in (1, 2, 3):
            v = s.vita(); first = v.db(); v.boot(); v.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))'); v.boot(400, f'C.c_int.in_dll(L,"pc_fail_rename").value={k}'); s.assertTrue(v.db()[0]); v.boot(); s.assertIn(v.db()[2], ([], [T.A])); s.assertEqual(sorted(os.listdir(v.root + '/ur0/shell/db')), ['app.db'])
        v = s.vita(); v.boot(); v.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))'); open(v.root + '/' + D + 'new.db', 'ab').write(b'x'); first = v.db(); v.boot(); s.assertEqual(v.db(), first); s.assertIn('not used', v.log())
        v = s.vita(); v.boot(); v.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))'); open(v.root + '/' + DB + '-journal', 'wb').write(b'\xd9\xd5\x05\xf9' + b'x' * 600); first = v.db.__self__ and open(v.root + '/' + DB, 'rb').read(); v.boot(); s.assertEqual(open(v.root + '/' + DB, 'rb').read(), first)
        os.rename(v.root + '/' + DB, v.root + '/' + DB + '.old'); os.remove(v.root + '/' + DB + '-journal'); v.boot(); s.assertTrue(v.db()[0])
        v = s.vita(); v.boot(); open(v.root + '/' + DB + '-journal', 'wb').write(bytes(600)); v.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))'); v.boot(); s.assertEqual(v.db()[2], [T.A], v.log())  # kept blank: nothing is unfinished
    def test_in_use(s): # it cannot be renamed: the same bytes, written inside it
        v = s.vita(); first = v.db(); v.boot(); v.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))'); v.boot(400, 'C.c_int.in_dll(L,"pc_fail_rename").value=1'); s.assertEqual(v.db()[2], [T.A], v.log()); s.assertIn('written inside', v.log()); s.assertIn('App nascoste: 1', v.state())
        v.settings('put("on",0); print(press("rtla_b_apply"))'); v.boot(); s.assertEqual(v.db(), first)
    def test_what_the_page_says(s):
        v = s.vita(); v.boot(); s.assertIn('mai usato', v.state()); v.settings('put("hideNPXS10000",1); put("hideNPXS10002",1); print(press("rtla_b_apply"))'); s.assertIn('aspetta il riavvio', v.state()); v.boot(100); s.assertIn('controllo', v.state())
        v.boot(); s.assertIn('App nascoste: 2', v.state(), v.log())
        w = s.vita(); db = open(w.root + '/' + DB, 'rb').read(); w.boot(); w.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))'); w.boot(100); open(w.root + '/' + DB, 'wb').write(db); w.boot(); s.assertIn('da sola. Ancora nascoste: 0', w.state())  # the home screen undid it
        w = s.vita(); w.boot(); w.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))', shell=False); s.assertIn('non risponde', w.state())
        w = s.vita(); w.boot(); w.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))'); open(w.root + '/' + D + 'new.db', 'ab').write(b'x'); w.boot(); s.assertIn('non è stato accettato', w.state())
    def test_no_answer(s):
        v = s.vita(); v.boot(); s.assertIn('non risponde', v.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))', shell=False)); s.assertFalse(v.has('ask') or v.has('go'))
    def test_without_its_file(s): # order.suprx is missing: said, and nothing is touched
        v = s.vita(); first = v.db(); v.boot(); os.environ['NO_ORDER'] = '1'
        try: s.assertIn('order.suprx', v.settings('put("hideNPXS10000",1); print(press("rtla_b_apply"))'))
        finally: del os.environ['NO_ORDER']
        s.assertFalse(v.has('go') or v.has('new.db')); v.boot(); s.assertEqual(v.db(), first)
    def test_the_old_version(s):
        v = s.vita(); os.makedirs(v.root + '/' + D); [open(v.root + '/' + D + f, 'w').write('x') for f in ('config.txt', 'disabled', 'page.rco')]; v.boot(); s.assertFalse(v.has('config.txt') or v.has('disabled') or v.has('page.rco'))
if __name__ == '__main__': unittest.main()
