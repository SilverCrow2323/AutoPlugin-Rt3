"""New releases taken by themselves: only the same parts in the same places."""
import datetime, io, json, shutil, struct, sys, tempfile, unittest, zipfile
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]; sys.path.insert(0, str(ROOT / 'scripts/release'))
import update_plugins as U
DAY = datetime.date(2027, 1, 10)
def zipped(*names):
    b = io.BytesIO(); z = zipfile.ZipFile(b, 'w'); [z.writestr(n, 'x') for n in names]; z.close(); return b.getvalue()
def vpk(title_id):
    key, value = b"TITLE_ID\0", title_id.encode("ascii") + b"\0"
    key_offset, data_offset = 36, 36 + len(key)
    header = struct.pack("<4sIIII", b"\0PSF", 0x00000101, key_offset, data_offset, 1)
    entry = struct.pack("<HHIII", 0, 0x0204, len(value), len(value), 0)
    sfo = header + entry + key + value
    b = io.BytesIO()
    with zipfile.ZipFile(b, "w") as z: z.writestr("sce_sys/param.sfo", sfo)
    return b.getvalue()
class Web:
    """GitHub, with one repository"""
    def __init__(s, old, new, day='2027-01-05', pre=False, readme=('ur0:tai/zz.suprx', 'ur0:tai/zz.suprx')):
        s.r = {'v1.0': old, 'v1.2': new}; s.day, s.pre, s.readme = day, pre, dict(zip(('v1.0', 'v1.2'), readme))
    def __call__(s, url):
        if 'api.github.com' in url:
            t = 'v1.2' if url.endswith('/latest') else url.rsplit('/', 1)[1]
            return json.dumps(dict(tag_name=t, prerelease=s.pre and t == 'v1.2', published_at=s.day + 'T00:00:00Z', assets=[dict(name=n, browser_download_url=f'https://github.com/a/zz/releases/download/{t}/{n}') for n in s.r[t]])).encode()
        if 'raw.githubusercontent' in url: return (s.readme[url.split('/')[5]] + '\nVersion 1.0').encode()
        t, n = url.split('/')[-2:]; return s.r[t][n]
SINGLE = '{ name = "ZZ by A", path = "zz.suprx", section = "main", path_url = "https://github.com/a/zz/releases/download/v1.0/zz.suprx", KEY = "K",\n  v = "v1.0", version = "0009", date = "2026-01-01", },'
class Rules(unittest.TestCase):
    def go(s, web, record=SINGLE): return U.look(record, DAY, web)
    def test_same_parts(s):
        what, why, new = s.go(Web({'zz.suprx': b'SCE\0a'}, {'zz.suprx': b'SCE\0b'})); s.assertEqual(what, 'yes'); r = U.changed(SINGLE, why[0], new)
        s.assertIn('/v1.2/zz.suprx"', r); s.assertIn('v = "v1.2", version = "0010", date = "2027-01-05"', r); s.assertIn('name = "ZZ by A", path = "zz.suprx"', r)
    def test_a_person_looks(s):
        a, b = {'zz.suprx': b'SCE\0a'}, {'zz.suprx': b'SCE\0b'}; k = SINGLE.replace('section = "main"', 'section = "KERNEL"')
        for web, rec, why in ((Web(a, b, pre=True), SINGLE, 'preview'), (Web(a, b, day='2027-01-09'), SINGLE, 'waits'), (Web(a, b), k, 'kernel'), (Web(a, {**b, 'zz_kernel.skprx': b'SCE\0'}), SINGLE, 'zz_kernel'),
                              (Web(a, b, readme=('ur0:tai/zz.suprx', 'ux0:data/zz/zz.suprx')), SINGLE, 'README'), (Web(a, {'zz.suprx': b'<html>'}), SINGLE, 'not a plugin'), (Web(a, {'yy.suprx': b'SCE\0'}), SINGLE, 'not the same')):
            what, said, _ = s.go(web, rec); s.assertEqual(what, 'no', why); s.assertIn(why, said)
        s.assertIsNone(s.go(Web(a, b), SINGLE.replace('v1.0/', 'v1.2/'))[0])
    def test_archives(s):
        rec = '{ name = "ZZ by A", path = "zz.suprx", section = "main", archive = "zz-1.0.zip", archive_url = "https://github.com/a/zz/releases/download/v1.0/zz-1.0.zip", archive_dirs = {"zz-1.0/tai/"}, KEY = "K",\n  v = "v1.0", version = "0001", date = "x", },'
        what, why, new = s.go(Web({'zz-1.0.zip': zipped('zz-1.0/tai/zz.suprx')}, {'zz-1.2.zip': zipped('zz-1.2/tai/zz.suprx')}), rec); s.assertEqual(what, 'yes', why); r = U.changed(rec, why[0], new); s.assertIn('archive = "zz-1.2.zip"', r); s.assertIn('{"zz-1.2/tai/"}', r); s.assertNotIn('1.0', r)
        s.assertIn('other files inside', s.go(Web({'zz-1.0.zip': zipped('tai/zz.suprx')}, {'zz-1.2.zip': zipped('tai/zz.suprx', 'tai/more.suprx')}), rec)[1])
    def test_the_list(s):
        t = Path(tempfile.mkdtemp()); s.addCleanup(shutil.rmtree, t, True); (t / 'f').mkdir(); (t / 'f/zz.suprx').write_bytes(b'SCE\0a'); old = U.LIST, U.FILES, U.APPS; U.APPS = t / 'none'; s.addCleanup(lambda: (setattr(U, 'LIST', old[0]), setattr(U, 'FILES', old[1]), setattr(U, 'APPS', old[2])))
        U.LIST, U.FILES = t / 'l.lua', t / 'f'; U.LIST.write_text('plugins = {\n' + SINGLE + '\n}\n'); d, w = U.main(t / 'r.md', get=Web({'zz.suprx': b'SCE\0a'}, {'zz.suprx': b'SCE\0b'}), today=DAY)
        s.assertEqual((len(d), len(w)), (1, 0)); s.assertIn('"v1.2"', U.LIST.read_text()); s.assertEqual((t / 'f/zz.suprx').read_bytes(), b'SCE\0b'); s.assertIn('ZZ by A', (t / 'r.md').read_text())
class Installers(unittest.TestCase):
    def test_cards(s):
        row = '{ name = "ZZ", id = "ZZZZ00001", cat = "PLUGIN", v = "v1.0", date = "2026-01-01", repo = "a/zz", url = "https://github.com/a/zz/releases/download/v1.0/zz_1.0.vpk", },'
        t, d = U.apps_new('apps = {\n' + row + '\n}', Web({'zz_1.0.vpk': vpk('ZZZZ00001')}, {'zz_1.2.vpk': vpk('ZZZZ00001')})); s.assertEqual(len(d), 1); s.assertIn('v = "v1.2", date = "2027-01-05"', t); s.assertIn('/v1.2/zz_1.2.vpk"', t); s.assertIn('ZZ', d[0])
        r2 = '{ name = "YY", id = "ZZZZ00001", repo = "a/zz", latest = "old-yy.vpk", url = "https://github.com/a/zz/releases/download/v1.0/old-yy.vpk", },'; t, d = U.apps_new(r2, Web({}, {'yy-new.vpk': vpk('ZZZZ00001'), 'yy.zip': b''})); s.assertIn('latest = "yy-new.vpk"', t); s.assertIn('/v1.2/yy-new.vpk', t); s.assertEqual(U.apps_new(r2, Web({}, {'a.vpk': b'', 'b.vpk': b''}))[1], [])
        s.assertEqual(U.apps_new(row, Web({'zz_1.0.vpk': b'a'}, {'other.zip': b'b'})), (row, []))
        wrong = Web({'zz_1.0.vpk': vpk('ZZZZ00001')}, {'zz_1.2.vpk': vpk('OTHER00001')})
        self.assertEqual(U.apps_new(row, wrong), (row, []))
        unreadable = Web({'zz_1.0.vpk': vpk('ZZZZ00001')}, {'zz_1.2.vpk': b'not a VPK'})
        self.assertEqual(U.apps_new(row, unreadable), (row, []))
if __name__ == '__main__': unittest.main()
