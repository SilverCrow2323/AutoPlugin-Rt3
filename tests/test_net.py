"""scripts/net.lua with two real threads, each with a Lua state of its own like on the console: never two downloads together."""
import os, sys, threading, time, unittest
import lupa.lua51 as lupa
sys.path.insert(0, os.path.dirname(__file__))
import onelua_dialect
NET = os.environ.get('NET_LUA') or os.path.join(os.path.dirname(__file__), '..', 'AUTOPLUG2', 'scripts', 'net.lua')

class Cell:
    def __init__(s): s.v = 0
class Console:
    """The library of the network, that notes when it is used twice, and the two counters."""
    def __init__(s): s.mine, s.back, s.now, s.most, s.log = Cell(), Cell(), 0, 0, []; s.lock = threading.Lock()
    def state(s, who, behind, blocks, size=True, stuck=False):
        lua = lupa.LuaRuntime(unpack_returned_tuples=True); g = lua.globals()
        def download(url, path):
            with s.lock: s.now += 1; s.most = max(s.most, s.now)
            done = 'ok'
            for i in range(blocks):
                time.sleep(0.005)
                if size and g.onNetGetFile is None: s.log.append(who+' without a callback')
                if size and g.onNetGetFile is not None and g.onNetGetFile(blocks, 0 if stuck else i, 1) == 0: done = 'stopped'; break
            with s.lock: s.now -= 1
            s.log.append(f'{who} {url} {done}')
            return lua.table(success=True, headers=lua.table(status_code=200)) if done == 'ok' else lua.table(success=False)
        def cell(c): return lua.table(get=lambda _: c.v, set=lambda _, v: setattr(c, 'v', v))
        g.PYD = download; g.PYS = lambda ms: time.sleep(ms/1000/5)
        lua.execute('http={download=function(u,p) return PYD(u,p) end} os.delay=PYS files={}')
        mine, other = cell(s.mine), cell(s.back)
        if behind: mine, other = other, mine
        else: g.NET_FRONT, g.NET_BACK = mine, other
        g.MINE, g.OTHER = mine, other
        lua.execute(onelua_dialect.convert(open(NET, encoding='latin-1').read()))
        lua.execute('net_guard(MINE,OTHER,'+('true' if behind else 'nil')+')')
        return lua

class Net(unittest.TestCase):
    def test_a_train_of_downloads_behind_and_the_app(s):
        c = Console(); back, front = c.state('back', True, 60), c.state('front', False, 20)
        got = []
        t = threading.Thread(target=lambda: [got.append(back.eval(f'(function() local r=http.download("b{i}","x") return r and r.success or false end)()')) for i in range(12)])
        t.start(); time.sleep(0.1); waits = []
        for i in range(6):
            at = time.time()
            s.assertTrue(front.eval(f'http.download("f{i}","x").success')); waits.append(time.time()-at)
            time.sleep(0.05)
        t.join(60)
        s.assertEqual(c.most, 1, c.log); s.assertEqual(got, [True]*12, c.log)
        s.assertLess(max(waits), 1.0); s.assertFalse([x for x in c.log if 'without' in x]); s.assertEqual((c.mine.v, c.back.v), (0, 0))
    def test_both_at_the_same_instant(s):
        c = Console(); back, front = c.state('back', True, 1), c.state('front', False, 1)
        t = threading.Thread(target=lambda: [back.execute('http.download("b","x")') for _ in range(150)])
        t.start()
        for _ in range(150): front.execute('http.download("f","x")')
        t.join(60); s.assertEqual(c.most, 1)
    def test_when_the_way_does_not_clear_it_fails_and_never_starts(s):
        c = Console(); front = c.state('front', False, 1); c.back.v = 1
        front.execute('local n=0 os.time=function() n=n+1 return n end')
        s.assertTrue(front.eval('http.download("f","x")==nil')); s.assertEqual((c.log, c.mine.v), ([], 0))
        c.back.v = 0; s.assertTrue(front.eval('http.download("f","x").success'))
    def test_circle_leaves_the_wait(s):
        c = Console(); front = c.state('front', False, 1); c.back.v = 1
        front.execute('SEEN=0 ui={wait=function() SEEN=SEEN+1 end} buttons={cancel=true,read=function() buttons.cancel=SEEN>3 end}')
        s.assertTrue(front.eval('http.download("f","x")==nil')); s.assertEqual(front.eval('SEEN'), 4)
    def test_a_download_that_stands_still_is_given_up(s):
        c = Console(); front = c.state('front', False, 400, stuck=True)
        front.execute('local n=0 os.time=function() n=n+1 return n end')
        s.assertFalse(front.eval('http.download("f","x").success')); s.assertEqual(c.log, ['front f stopped'])
    def test_the_picture_stays_and_its_errors_do_no_harm(s):
        c = Console(); front = c.state('front', False, 5)
        front.execute('onNetGetFile=function() error("no") end KEEP=onNetGetFile')
        s.assertTrue(front.eval('http.download("f","x").success')); s.assertTrue(front.eval('onNetGetFile==KEEP'))
    def test_closing_stops_what_is_behind(s):
        c = Console(); back, front = c.state('back', True, 2000), c.state('front', False, 1); got = []
        t = threading.Thread(target=lambda: got.append(back.eval('http.download("b","x")==nil'))); t.start(); time.sleep(0.1)
        at = time.time(); front.execute('net_close()'); t.join(20)
        s.assertEqual(got, [True]); s.assertLess(time.time()-at, 1.0)
if __name__ == '__main__': unittest.main()
