"""The list that the app reads at every start (feed/catalog.json) and the boxes of the newsletter."""
import os, re, sys, unittest
sys.path.insert(0, os.path.dirname(__file__)); sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'scripts', 'release'))
from vita_ui import App
import feed
ROOT = os.path.join(os.path.dirname(__file__), '..')
RAW = 'https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/'
URL = RAW + 'feed/catalog.json'
BASE = '*KERNEL\nur0:tai/mine.skprx\n\n*main\nur0:tai/henkaku.suprx\n\n*NPXS10015\nur0:tai/henkaku.suprx\n\n*NPXS10016\nur0:tai/henkaku.suprx\n\n*ALL\n'
def empty(**k): return {'format': 1, 'rev': 500, 'plugins': [], 'psp': [], 'apps': [], 'gone': [], 'tables': {}, 'texts': {}, 'files': {}, 'assets': {}, 'news': feed.news(), **k}
NEW = {'KEY': 'INSTALLP_DESC_BRANDNEW', 'name': 'Brand New by Me', 'path': 'brandnew.suprx', 'section': 'main', 'cat': 'HOME', 'version': '0001', 'v': 'v1', 'date': '2027-01-05', 'desc': '@@INSTALLP_DESC_BRANDNEW'}
APP = {'id': 'NEWA00001', 'name': 'New App', 'author': 'Me', 'cat': 'TOOL', 'desc': 'RT_APP_NEWA', 'url': 'https://example.com/a.vpk', 'repo': 'me/newapp', 'v': 'v1'}
TEXTS = {'INSTALLP_DESC_BRANDNEW': {'n': 500, 't': {'ENGLISH_US': 'Does it', 'ITALIAN': 'Lo fa'}}, 'RT_APP_NEWA': {'n': 500, 't': {'ENGLISH_US': 'An app "quoted" è'}}}

class Feed(unittest.TestCase):
    def app(self, *a, **k): v = App(*(a or (BASE,)), **k); self.addCleanup(v.close); return v
    def rec(self, v, key): return next((p for p in v.g.plugins.values() if p.KEY == 'INSTALLP_DESC_' + key), None)
    def thread(self, v):
        v.lua.execute('L_,U_,A_=LANGUAGE,ui,apps ui=nil'); v.run('scripts/thread/thread_plugins.lua'); v.lua.execute('LANGUAGE,ui,apps=L_,U_,A_')
    def serve(self, v, f): v.answers[URL] = feed.text_of(f).encode() if isinstance(f, dict) else f
    def there(self, v, name): return os.path.exists(v.path('ux0:data/AUTOPLUGRT/updates/' + name))
    def full(self, v):
        dmr = feed.plain(feed.load('plugins')['plugins']); old = next(r for r in dmr if r['KEY'] == 'INSTALLP_DESC_DMR')
        return empty(plugins=[{'n': 500, 'k': NEW['KEY'], 'after': 'x', 'r': NEW}, {'n': 500, 'k': old['KEY'], 'r': {**old, 'v': 'v9', 'version': '0099'}}], apps=[{'n': 500, 'k': 'NEWA00001|New App', 'r': APP}], texts=TEXTS)
    def test_in_sync(self): feed.main(True)
    def test_every_record_goes_and_comes_back_the_same(self):
        v = self.app(); items = feed.collect(); f = empty(rev=999)
        for (part, key), (_, body) in items.items():
            if isinstance(f[part], list): f[part].append({'n': 999, **body})
            elif part in ('tables', 'texts'): f[part][key] = {'n': 999, **body}
        v.lua.execute('''function DUMP(t,seen) if type(t)~="table" then return tostring(t) end local k={} for a in pairs(t) do if a~="group" and a~="fed" and a~="members" and a~="row" and a~="both" and a~="other" then k[#k+1]=tostring(a).."="..DUMP(t[a]) end end table.sort(k) return "{"..table.concat(k,",").."}" end
          function ALL() groups_build() return DUMP(plugins)..DUMP(psp_catalog)..DUMP(apps)..DUMP(GROUPS)..DUMP(CONFLICTS)..DUMP(ORDER)..DUMP(DATAFOLDERS)..DUMP(VITAGRAFIX_GAMES)..DUMP(CREDITS)..DUMP(app_shots) end''')
        before = v.lua.eval('ALL()'); self.serve(v, f); self.assertTrue(v.lua.eval('select(2,feed_fetch())')); self.assertEqual(len(v.g.feed_apply()), 0); self.assertEqual(v.lua.eval('ALL()'), before)
    def test_new_things_by_themselves(self):
        v = self.app(); n = len(v.g.plugins), len(v.g.apps); v.lua.execute('catalog_news_start() catalog_news_read()'); self.serve(v, self.full(v)); self.thread(v)
        self.assertTrue(self.there(v, 'feed.txt')); v.lua.execute('SAID=nil ui.say=function(t) SAID=t end'); v.g.feed_poll()
        self.assertEqual((len(v.g.plugins), len(v.g.apps)), (n[0] + 1, n[1] + 1)); self.assertEqual(self.rec(v, 'BRANDNEW').desc, 'Lo fa'); self.assertEqual(self.rec(v, 'DMR').v, 'v9'); self.assertEqual(v.g.T('RT_APP_NEWA').encode('latin-1').decode(), 'An app "quoted" è')
        self.assertIn('3', v.g.SAID); names = [x.obj.name for x in v.g.catalog_news().values() if x.unread]; self.assertIn('Brand New by Me', names); self.assertIn('New App', names)
        self.assertFalse(self.there(v, 'feed.txt')); self.thread(v); self.assertFalse(self.there(v, 'feed.txt'))  # the same list says nothing
        v.net = False; self.assertEqual(len(v.g.feed_apply()), 0); self.assertEqual(len(v.g.plugins), n[0] + 1)  # twice is once
    def test_it_is_there_at_the_next_start_without_the_net(self):
        v = self.app(); self.serve(v, self.full(v)); v.g.feed_fetch(); text = v.read('ux0:data/AUTOPLUGRT/feed/catalog.json')
        w = self.app(); w.net = False; w.write('ux0:data/AUTOPLUGRT/feed/catalog.json', text); w.g.feed_apply(); self.assertTrue(self.rec(w, 'BRANDNEW')); self.assertEqual(w.g.catalog_news_start(), None)
    def test_what_the_app_already_has_is_skipped(self):
        v = self.app(); f = self.full(v); v.lua.execute('CATALOG_REV=500'); self.serve(v, f); v.g.feed_fetch(); self.assertEqual(len(v.g.feed_apply()), 0); self.assertIsNone(self.rec(v, 'BRANDNEW'))
    def test_a_bad_list_changes_nothing(self):
        good = feed.text_of(self.full(None))
        for bad, why in ((good[:len(good)//2], 'net'), (good + 'x', 'net'), ('<html>404</html>', 'net'), ('{}', 'net'), (good.replace('"format":1', '"format":2'), 'app'), ('[' * 5000, 'net')):
            v = self.app(); n = len(v.g.plugins); self.serve(v, bad.encode()); self.assertEqual(v.lua.eval('(function() local a,b=feed_fetch() return tostring(a)..tostring(b) end)()'), 'nil' + why, bad[:30])
            self.assertEqual(len(v.g.feed_apply()), 0); self.assertEqual(len(v.g.plugins), n); v.msgs.clear(); v.play('psvita_plugins_online()', ['cancel']); self.assertEqual(len(v.msgs), 1)
        v = self.app(); f = empty(plugins=[{'n': 500, 'k': 'X', 'r': {'KEY': 'X'}}, {'n': 500, 'k': 'Y', 'r': {**NEW, 'min_app': '99.0'}}, 7], texts={'RT_NEWS': {'n': 500, 't': 3}}, tables={'os': {'n': 500, 't': {}}}, files={'a': {'n': 500, 'size': 'x'}})
        n = len(v.g.plugins); self.serve(v, f); v.g.feed_fetch(); v.g.feed_apply(); self.assertEqual(len(v.g.plugins), n); self.assertTrue(v.lua.eval('os.date~=nil'))
    def test_never_back(self):
        v = self.app(); self.serve(v, self.full(v)); v.g.feed_fetch(); self.serve(v, empty(rev=499)); self.assertFalse(v.lua.eval('select(2,feed_fetch())')); v.g.feed_apply(); self.assertTrue(self.rec(v, 'BRANDNEW'))
    def test_withdrawn(self):
        v = self.app(); self.serve(v, empty(gone=[{'n': 500, 'list': 'plugins', 'k': 'INSTALLP_DESC_DMR'}])); v.g.feed_fetch(); v.g.feed_apply(); self.assertIsNone(self.rec(v, 'DMR'))
    def test_only_guides_and_pictures_are_written(self):
        v = self.app(); a = {'guides/ITALIAN/zz.md': b'# ciao', 'guides/FRENCH/zz.md': b'# salut', 'imgs/apps/ZZ.png': b'\x89PNGx', 'script.lua': b'evil', 'guides/ITALIAN/../../script.lua': b'evil', 'scripts/ui.lua': b'evil', 'guides/ITALIAN/short.md': b'half'}
        for k, d in a.items(): v.answers[RAW + 'AUTOPLUG2/' + k] = d
        self.serve(v, empty(assets={k: {'n': 500, 'size': len(d) + (k.endswith('short.md'))} for k, d in a.items()})); v.g.feed_fetch()
        self.assertEqual((v.read('guides/ITALIAN/zz.md'), os.path.exists(v.path('imgs/apps/ZZ.png'))), ('# ciao', True)); self.assertFalse(os.path.exists(v.path('guides/FRENCH/zz.md')) or os.path.exists(v.path('guides/ITALIAN/short.md'))); self.assertNotEqual(v.read('script.lua'), 'evil'); self.assertNotEqual(v.read('scripts/ui.lua'), 'evil')
        v.http.clear(); v.g.feed_fetch(); self.assertEqual([u.split('/')[-1] for u in v.http], ['catalog.json', 'short.md'])
    def test_update_of_an_installed_one(self):
        for yes in (1, 0):
            v = self.app(); r = self.rec(v, 'DMR'); self.assertTrue(v.g.plugins_installation(r, v.lua.table_from(dict(quiet=True, app=False)))); v.g.plugin_mark(r); v.lua.execute('tai.sync()'); cfg = v.read('ur0:tai/config.txt'); self.serve(v, self.full(v)); self.thread(v); v.g.feed_poll()
            self.assertEqual(v.lua.eval('cont_global:get()'), 1); v.http.clear(); v.msgs.clear(); v.answer = yes; v.play('psvita_plugins_online()', ['', 'cancel']); self.assertEqual(v.lua.eval('cont_global:get()'), 0); self.assertEqual(v.read('ur0:tai/config.txt'), cfg)
            self.assertEqual([u.split('/')[-1] for u in v.http if u.endswith('prx')], ['DMR.skprx'] if yes else []); self.assertEqual(len(v.g.feed_mine(True)), 0 if yes else 1)
    def test_the_generator(self):
        real = feed.collect(); s0 = {'rev': 0, 'gone': {}, 'items': {}}; was = feed.collect
        try:
            now = dict(real); feed.collect = lambda: now; s1, f1 = feed.build(s0); self.assertEqual((s1['rev'], f1['plugins'], f1['texts']), (1, [], {})); s2, f2 = feed.build(s1); self.assertEqual((s2, f2), (s1, f1))
            k = ('plugins', 'INSTALLP_DESC_DMR'); now = {**real, k: ('other', real[k][1])}; s3, f3 = feed.build(s2); self.assertEqual((s3['rev'], [x['k'] for x in f3['plugins']]), (2, [k[1]]))
            now = {a: b for a, b in now.items() if a != k}; s4, f4 = feed.build(s3); self.assertEqual((s4['rev'], f4['plugins'], f4['gone']), (3, [], [{'n': 3, 'list': 'plugins', 'k': k[1]}])); self.assertEqual(feed.build(s4)[0], s4)
            now = dict(real); s5, f5 = feed.build(s4); self.assertEqual((s5['rev'], f5['gone'], [x['n'] for x in f5['plugins']]), (4, [], [4]))
        finally: feed.collect = was

class Newsletter(unittest.TestCase):
    def test_one_box_each(self):
        v = App(BASE); self.addCleanup(v.close); self.assertEqual([v.g.news_topic(x) for x in ('3.5.1', 'zeppelin-3.0', 'taizeppelin-1.2', 'umao-1.0', 'settingsdeploy-1.1', 'big-news', 'top-10-plugins')], ['app', 'zeppelin', 'zeppelin', 'umao', 'settingsdeploy', None, None])
        v.lua.execute('SEEN={} local n=newScroll newScroll=function(t,l) SEEN[#SEEN+1]=t return n(t,l) end'); v.play('news_page()', ['', 'cancel']); rows = list(v.g.SEEN[1].values()); logs = [r for r in rows if r.logs]; ids = [[i.id for i in r.logs.values()] for r in logs]
        self.assertEqual(sum(len(x) for x in ids), len(v.g.news_list())); self.assertEqual(sum(any(re.match(r'\d', i) for i in x) for x in ids), 1); self.assertEqual(sum(any('zeppelin' in i for i in x) for x in ids), 1)
        dates = [r.date for r in rows]; self.assertEqual(dates, sorted(dates, reverse=True))
        for r in logs: self.assertEqual(r.date, r.logs[1].date)
    def test_news_on_its_own_in_the_middle(self):
        v = App(BASE); self.addCleanup(v.close); v.write('ux0:data/AUTOPLUGRT/news/index.txt', 'zeppelin-9.0|2027-03-01|1|news/images/zeppelin.png|PLUGIN\nrtx-one|2027-02-01|1|news/images/app.png|FEATURE\n')
        for i, t in (('zeppelin-9.0', '# Tai Zeppelin 9.0\n\nNine'), ('rtx-one', '# A thing\n\nLine')): v.write(f'ux0:data/AUTOPLUGRT/news/ENGLISH_US_1_{i}.md', t)
        v.lua.execute('news_reload() SEEN={} SAID={} local n=newScroll newScroll=function(t,l) SEEN[#SEEN+1]=t return n(t,l) end local p=screen.print screen.print=function(x,y,t,...) SAID[tostring(t)]=true return p(x,y,t,...) end'); v.play('news_page()', ['', 'accept', '', 'accept'] + [''] * 16 + ['cancel', '', 'cancel', '', 'down', 'accept'] + [''] * 16 + ['cancel', '', 'cancel'])
        rows = [r for r in v.g.SEEN[1].values()]; self.assertEqual([r.logs[1].id for r in rows[:2]], ['zeppelin-9.0', 'rtx-one']); self.assertGreater(len(rows[0].logs), 3)
        for t in ('Tai Zeppelin', 'Tai Zeppelin 9.0', 'A thing'): self.assertTrue(v.g.SAID[t], t)
        self.assertEqual(v.lua.eval('INI["NEWS/rtx-one"]'), '1')
if __name__ == '__main__': unittest.main()
