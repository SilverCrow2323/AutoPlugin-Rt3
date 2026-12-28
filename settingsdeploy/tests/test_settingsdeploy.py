import ctypes as C,os,re,subprocess,unittest,xml.etree.ElementTree as X
H=os.path.dirname(os.path.abspath(__file__)); S='/tmp/sdpl.so'
TOP='<?xml version="1.0"?>\n<system_settings version="1.0" plugin="system_settings_plugin">\n<setting_list id="system_settings" title="msg_settings"><toggle_switch id="flight_mode" key="/a"/><setting_list id="x" title="y"><button id="b"/></setting_list><link id="network_settings" file="n.xml"/></setting_list>\n</system_settings>'
class Page(unittest.TestCase):
    @classmethod
    def setUpClass(k):
        subprocess.run(['cc','-std=gnu17','-Wall','-Wextra','-Werror','-Wno-missing-field-initializers','-fPIC','-shared','-g','-o',S,H+'/../src/page.c'],check=True); k.l=C.CDLL(S); k.l.page_text.restype=C.c_char_p; k.l.page_place.restype=C.c_void_p; k.l.value_of.restype=C.POINTER(C.c_int); k.l.needs_arming.restype=C.c_bool
    def rows(s): b=C.create_string_buffer(65536); n=s.l.page_rows(b,65536); s.assertGreater(n,3000); return b.value.decode()
    def text(s,i,it): C.c_int.in_dll(s.l,'page_language').value=it; t=s.l.page_text(i.encode()); return t and t.decode()
    def test_rows(s):
        r=X.fromstring(s.rows()); ids=[e.get('id') for e in r.iter()]; s.assertEqual(len(ids),len(set(ids)),'two ids alike crash Settings')
        for e in r.iter():
            for a in ('title','hint'):
                for it in (0,1):
                    if e.get(a): t=s.text(e.get(a),it); s.assertTrue(t,e.get(a)); s.assertLess(len(t.encode()),300); s.assertLess(len(t),62 if a=='title' and e.tag!='label' else 320)
            if e.get('key'): s.assertTrue(e.get('key').startswith('/CONFIG/SDPL/')); s.assertTrue(s.l.value_of(e.get('key').split('/')[-1].encode()))
        s.assertEqual(r[0].tag,'button'); s.assertEqual(r[0].get('id'),'sdpl_b_henkaku')
    def test_every_entry_of_vitadeploy(s):
        r=X.fromstring(s.rows()); b=[e for e in r.iter('button')]; what=[s.l.press_of(e.get('id').encode()) for e in b]; s.assertEqual(sorted(what),list(range(16)))
        t={s.text(e.get('title'),0) for e in r.iter()}
        for w in ('VitaShell','VitaDB Downloader','iTLS-Enso','Enso Installer','YAMT','Adrenaline','PKGj','vita-savemgr','Custom Themes Manager','batteryFixer','Registry Editor','PSVident','Use the Backup Server','Restart'): s.assertIn(w,t)
        s.assertEqual([e.get('value') for e in r.iter('list_item')],list('0123'+'01234'+'01234'+'765')); s.assertEqual(len(list(r.iter('toggle_switch'))),3+1+1+12)
        marked={s.l.press_of(e.get('id').encode()) for e in b if s.text(e.get('title'),1)[0]=='!'}; s.assertEqual(marked,{k for k in range(16) if s.l.needs_arming(k)}); s.assertEqual(marked,{1,2,3,5,7,8,9,11,12})
        for l in r.iter('setting_list'): # who has a dangerous entry has the switch for it at hand
            if any(e.tag=='button' and s.text(e.get('title'),0)[0]=='!' for e in l): s.assertTrue(any((e.get('key') or '').endswith('/armed') for e in l),l.get('id'))
    def test_place(s):
        x=TOP.encode(); p=C.create_string_buffer(x); a=s.l.page_place(p,len(x))-C.addressof(p); X.fromstring(x[:a]+s.rows().encode()+x[a:]); s.assertTrue(x[a:].startswith(b'</setting_list>\n</system')); y=x[:a]+s.rows().encode()+x[a:]
        r=X.fromstring(y)[0]; s.assertEqual(r[-1].get('id'),'sdpl_l_main')
        for z in (y,x.replace(b'system_settings_plugin',b'theme_settings_plugin'),x[:200],b''): s.assertIsNone(s.l.page_place(C.create_string_buffer(z),len(z)))
    def test_error_has_its_number(s):
        C.c_int.in_dll(s.l,'page_error').value=4; C.c_int.in_dll(s.l,'page_code').value=-2147418110; s.assertTrue(s.text('sdpl_error',1).endswith('(80010002)')); C.c_int.in_dll(s.l,'page_code').value=0; s.assertTrue(s.text('sdpl_error',0).endswith('.')); C.c_int.in_dll(s.l,'page_error').value=0
    def test_not_ours(s):
        for i in ('msg_x','sdpl_t_999','sdpl_t_00','sdpl_t_0011','sdpl_','sdpl_h_','rla_t_style',''): s.assertIsNone(s.text(i,0),i)
        s.assertEqual(s.l.press_of(b'id_ms'),-1); s.assertEqual(s.l.press_of(None),-1); s.assertFalse(s.l.value_of(b'zzz')); s.assertEqual(s.l.page_rows(C.create_string_buffer(100),100),0)
if __name__=='__main__': unittest.main()
