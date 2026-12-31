#!/usr/bin/env python3
"""The screenshots of the manual (README), in English and Italian: python3 tests/manual_shots.py [en|it]"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import screens
from vita_ui import App
OUT = screens.ROOT + '/docs/manual/'
K = 'nonpdrm repatch_ex kubridge storagemgr PSVshell vitabright'.split()
CONFIG = ('*KERNEL\nur0:tai/taizeppelin.skprx\n' + ''.join('ur0:tai/%s.skprx\n' % k for k in K) + '#ur0:tai/sharpscale.skprx\nux0:app/PSPEMUCFW/sce_module/adrenaline_kernel.skprx\n'
          '*main\nur0:tai/henkaku.suprx\nur0:tai/quickmenuplus.suprx\nur0:tai/shellbat.suprx\n*ALL\nur0:tai/pngshot.suprx\n*NPXS10015\nur0:tai/henkaku.suprx\nur0:tai/settingsdeploy.suprx\n*NPXS10016\nur0:tai/henkaku.suprx\n')
GAMES = [('PCSB00245', 'Persona 4 Golden'), ('PCSF00017', 'Gravity Rush'), ('PCSB00170', 'Tearaway'), ('PSPEMUCFW', 'Adrenaline'), ('VITASHELL', 'VitaShell')]
D, A, C = 'down', 'accept', 'cancel'
SHOTS = [  # name, what is run, buttons before the picture, home style
    ('home', 'dofile("menu.lua")', [''] * 40, 'nexus'), ('orbit', 'dofile("menu.lua")', [''] * 40, 'orbit'), ('tiles', 'dofile("menu.lua")', [''] * 40, 'tiles'), ('term', 'dofile("menu.lua")', [''] * 40, 'term'), ('strip', 'dofile("menu.lua")', [''] * 40, 'strip'),
    ('goals', 'goals_page()', ['right'], None), ('goal', 'goal_page(GOALS[2])', ['right'], None), ('time', 'goal_run(GOALS[1],goal_steps(GOALS[1]),goal_marks(goal_steps(GOALS[1]))) goal_run(GOALS[2],goal_steps(GOALS[2]),{true,false,true}) goal_run(GOALS[7],goal_steps(GOALS[7]),goal_marks(goal_steps(GOALS[7]))) history_page()', ['down'], None), ('find', 'finder_page("controller")', [D], None),
    ('quick', 'plugins_menu()', ['select', ''], None), ('plugins', 'plugins_menu()', [], None), ('catalogue', 'autoplugin()', [D] * 3, None),
    ('group', 'group_page(QM)', [D], None), ('manager', 'pluginsmanager()', [D, D, D], None), ('order', 'pluginsmanager()', [D, D, D, 'triangle', 'up'], None), ('config', 'config_menu()', [D], None),
    ('apps', 'apps_menu()', [], None), ('appcat', 'downloads()', ['r', 'r', D], None), ('appman', 'app_manager()', [D], None),
    ('games', 'games_menu()', [], None), ('psp', 'psp_home()', [], None), ('pspplug', 'psp_menu()', [D], None), ('setup', 'setup_page(SETUPS[1])', [], None),
    ('console', 'console_menu()', [], None), ('sd', 'sd2vita()', [], None), ('care', 'care_menu()', [], None), ('know', 'know_menu()', [], None),
    ('settings', 'menu_settings()', [], None), ('themes', 'menu_settings()', ['r', D, D], None), ('news', 'news_page()', [], None), ('zeppelin', 'zeppelin_menu()', [D, D, D], None)]
def main():
    for tag, lang in (('en', 'ENGLISH_US'), ('it', 'ITALIAN')):
        if len(sys.argv) > 1 and tag not in sys.argv[1:]: continue
        only = [a for a in sys.argv[1:] if a not in ('en', 'it')]
        for name, call, keys, home in SHOTS:
            if only and name not in only: continue
            v = App(CONFIG, draw=True, lang=lang, games=GAMES, files=re.findall(r'(?m)^#?(\w+0:\S+prx)', CONFIG))
            v.lua.execute('INI["LOOK/theme"]="rt" INI["LOOK/size"]="100" INI["LOOK/lab"]="0" INI["CHECK/seen"]="x" INI["WARNING/hide"]="1" ui.load()')
            for n in v.g.news_list().values(): v.lua.execute('INI["NEWS/%s"]="%s"' % (n.id, n.rev))
            if home: v.g.home_set(home); v.g.homefx.set(3)
            if 'QM' in call: v.lua.execute('for i=1,#GROUPS do if tostring(GROUPS[i].name):find("Quick Menu") or tostring(GROUPS[i].id):find("QUICK") then QM=GROUPS[i] end end')
            try:
                v.play(call, [''] + keys + ['', '@x', ''] + ([] if home else [C]))
                v.shots['x'].convert('RGB').quantize(192, dither=0).save(OUT + f'{name}-{tag}.png', optimize=True); print(name, tag)
            except Exception as e: print('--', name, tag, str(e)[:200])
            v.close()
if __name__ == '__main__': main()
