import ctypes as C,os,re,subprocess,unittest,xml.etree.ElementTree as X
H=os.path.dirname(os.path.abspath(__file__)); S='/tmp/sdpl.so'
TOP='<?xml version="1.0"?>\n<system_settings version="1.0" plugin="system_settings_plugin">\n<setting_list id="system_settings" title="msg_settings"><toggle_switch id="flight_mode" key="/a"/><setting_list id="x" title="y"><button id="b"/></setting_list><link id="network_settings" file="n.xml"/></setting_list>\n</system_settings>'
class Page(unittest.TestCase):
    @classmethod
    def setUpClass(k):
        subprocess.run(['cc','-std=gnu17','-Wall','-Wextra','-Werror','-Wno-missing-field-initializers','-fPIC','-shared','-g','-o',S,H+'/../src/page.c'],check=True); k.l=C.CDLL(S); k.l.page_text.restype=C.c_char_p; k.l.page_place.restype=C.c_void_p; k.l.value_of.restype=C.POINTER(C.c_int); k.l.allowed.restype=C.c_bool
    def rows(s): b=C.create_string_buffer(65536); n=s.l.page_rows(b,65536); s.assertGreater(n,3000); return b.value.decode()
    def text(s,i,it): C.c_int.in_dll(s.l,'page_language').value=5 if it else 1; t=s.l.page_text(i.encode()); return t and t.decode()
    def test_rows(s):
        r=X.fromstring(s.rows()); ids=[e.get('id') for e in r.iter()]; s.assertEqual(len(ids),len(set(ids)),'two ids alike crash Settings')
        for e in r.iter():
            for a in ('title','hint'):
                for it in (0,1):
                    if e.get(a): t=s.text(e.get(a),it); s.assertTrue(t,e.get(a)); s.assertLess(len(t.encode()),640); s.assertLess(len(t),62 if a=='title' and e.tag!='label' else 320)
            if e.get('key'): s.assertTrue(e.get('key').startswith('/CONFIG/SDPL/')); s.assertTrue(s.l.value_of(e.get('key').split('/')[-1].encode()))
    def test_entries(s):
        r=X.fromstring(s.rows()); s.assertEqual(sorted(s.l.press_of(e.get('id').encode()) for e in r.iter('button')),list(range(16))); s.assertEqual([e.tag for e in r][:3],['label','label','label']); s.assertIn('SKGleba',s.text(r[1].get('title'),0)); s.assertTrue(r[3].get('key').endswith('/armed')); s.assertEqual([e.get('value') for e in r.iter('list_item')],list('0123'+'01234'+'765'))
        s.assertNotIn('VitaDeploy app',s.rows())
    def test_power(s):
        b=C.create_string_buffer(3072); n=s.l.page_power(b,3072); s.assertGreater(n,0); r=X.fromstring(b.raw[:n]); s.assertEqual([e.get('id') for e in r.iter('button')],['sdpl_b_suspend','sdpl_b_reboot','sdpl_b_off','sdpl_b_screen','sdpl_b_close'])
        for e in r.iter():
            for a in ('title','hint'):
                for it in (0,1):
                    if e.get(a): s.assertTrue(s.text(e.get(a),it),e.get(a))
        s.assertEqual(sorted(s.l.press_of(e.get('id').encode()) for e in r.iter('button')),list(range(16,21))); s.assertTrue(all(s.l.allowed(e.get('id').encode()) for e in r.iter('button'))); s.assertEqual(s.text(r.get('title'),1),'Termina sessione'); s.assertNotIn('sdpl_b_reboot',s.rows())
    def test_wanted(s):
        out=C.create_string_buffer(400); v=C.c_int*17; a=v.in_dll(s.l,'values'); lines=lambda k:(lambda n:out.raw[:n].decode().splitlines())(s.l.page_wanted(k,out,400))
        s.assertEqual([len(lines(k)) for k in (7,12)],[5,5]); s.assertEqual(lines(7)[0],'app VITASHELL'); a[7]=0; a[12]=0; s.assertEqual([len(lines(k)) for k in (7,12)],[4,4]); a[7]=a[12]=1; s.assertEqual(s.l.page_wanted(7,out,20),0)
    def test_grey(s):
        on=lambda n,v: s.l.value_of(n.encode()).__setitem__(0,v); ok=lambda i:s.l.allowed(i.encode()); rows=[e.get('id') for e in X.fromstring(s.rows()).iter('button')]
        for n in('armed','accept','accept2'): on(n,0)
        s.assertEqual([i for i in rows if ok(i)],['sdpl_b_why','sdpl_b_credits','sdpl_b_files']); s.assertFalse(ok('sdpl_l_fw')); s.assertFalse(ok('sdpl_l_tools')); s.assertTrue(ok('sdpl_l_main'))
        on('accept',1); s.assertFalse(ok('sdpl_b_quick'),'the second switch alone is not enough'); on('armed',1); s.assertTrue(ok('sdpl_b_quick')); s.assertFalse(ok('sdpl_b_install')); on('accept',0); s.assertFalse(ok('sdpl_b_quick')); s.assertEqual([i for i in rows if not ok(i)],['sdpl_b_quick','sdpl_b_install']); on('armed',0); s.assertTrue(ok('their_button'))
    def test_place(s):
        x=TOP.encode(); p=C.create_string_buffer(x); a=s.l.page_place(p,len(x))-C.addressof(p); X.fromstring(x[:a]+s.rows().encode()+x[a:]); s.assertTrue(x[a:].startswith(b'</setting_list>\n</system')); y=x[:a]+s.rows().encode()+x[a:]
        r=X.fromstring(y)[0]; s.assertEqual(r[-1].get('id'),'sdpl_l_main')
        h=x.replace(b'<link id="network',b'<link id="henkaku_settings"\n title="m"/><link id="network'); p=C.create_string_buffer(h); a=s.l.page_place(p,len(h))-C.addressof(p); r=X.fromstring(h[:a]+s.rows().encode()+h[a:])[0]; i=[e.get('id') for e in r]; s.assertEqual(i[i.index('henkaku_settings')+1],'sdpl_l_main')
        n=set()
        for l in range(20): C.c_int.in_dll(s.l,'page_language').value=l; n.add(s.l.page_text(b'sdpl_t_000').decode())
        s.assertEqual(len(n),19); s.assertIn('Prepara la console',n)
        for z in (y,x.replace(b'system_settings_plugin',b'theme_settings_plugin'),x[:200],b''): s.assertIsNone(s.l.page_place(C.create_string_buffer(z),len(z)))
    def test_error_has_its_number(s):
        C.c_int.in_dll(s.l,'page_error').value=2; C.c_int.in_dll(s.l,'page_code').value=-2147418110; s.assertTrue(s.text('sdpl_error',1).endswith('(80010002)')); C.c_int.in_dll(s.l,'page_code').value=0; s.assertTrue(s.text('sdpl_error',0).endswith('.')); C.c_int.in_dll(s.l,'page_error').value=0
    def test_not_ours(s):
        for i in ('msg_x','sdpl_t_999','sdpl_t_00','sdpl_t_0011','sdpl_','sdpl_h_','rla_t_style',''): s.assertIsNone(s.text(i,0),i)
        s.assertEqual(s.l.press_of(b'id_ms'),-1); s.assertEqual(s.l.press_of(None),-1); s.assertFalse(s.l.value_of(b'zzz')); s.assertEqual(s.l.page_rows(C.create_string_buffer(100),100),0)
if __name__=='__main__': unittest.main()
