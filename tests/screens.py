#!/usr/bin/env python3
"""Draws the screenshots of the documentation again, from the app as it is now: python3 tests/screens.py
The bubbles and Tai Zeppelin have pictures of their own."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vita_ui import App
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = ROOT + '/docs/images/'
CONFIG = '''*KERNEL
ur0:tai/taizeppelin.skprx
ux0:app/PSPEMUCFW/sce_module/adrenaline_kernel.skprx
ur0:tai/kubridge.skprx
ur0:tai/VitaTuner_Kernel.skprx
#ur0:tai/vitabright.skprx
*main
ur0:tai/henkaku.suprx
ur0:tai/quickmenuplus.suprx
ur0:tai/VitaTuner_Shell.suprx
*NPXS10015
ur0:tai/henkaku.suprx
ur0:tai/settingsdeploy.suprx
ur0:tai/VitaTuner_Settings.suprx
*NPXS10016
ur0:tai/henkaku.suprx
*PCSB00245
ur0:tai/VitaGrafix.suprx
'''
GAMES = [('PCSB00245', 'Persona 4 Golden'), ('PSPEMUCFW', 'Adrenaline'), ('VITASHELL', 'VitaShell')]


def app(theme='rt'):
    v = App(CONFIG, draw=True, lang='ENGLISH_US', games=GAMES, files=re.findall(r'(?m)^#?(\w+0:\S+prx)', CONFIG))
    v.lua.execute('INI["LOOK/theme"]="%s" INI["LOOK/size"]="100" INI["LOOK/lab"]="1" INI["CHECK/seen"]="x" ui.load()' % theme)
    for n in v.g.news_list().values():
        v.lua.execute('INI["NEWS/%s"]="%s"' % (n.id, n.rev))
    v.lua.execute('INI["NEWS/%s"]=nil' % v.g.news_list()[1].id)
    return v


def shot(v, call, keys, name, folder=OUT):
    v.play(call, [''] + keys + ['', '@' + name, ''] + ['cancel'] * (0 if 'menu.lua' in call else 1))
    v.shots[name].convert('RGB').save(folder + name + '.png')


if __name__ == '__main__':
    for theme in ('rt', 'mega', 'ap2', 'classic', 'neon', 'phosphor', 'wires', 'wave', 'sakura'):
        v = app(theme); shot(v, 'dofile("menu.lua")', [], 'home-' + theme); v.close()
    v = app()
    shot(v, 'plugins_menu()', ['down'], 'menu')
    shot(v, 'menu_settings()', ['r', 'down', 'down'], 'settings')
    shot(v, 'installers_page()', ['down', 'down', 'down', 'accept'], 'installers')
    shot(v, 'downloads()', ['r', 'r', 'down'], 'apps')
    shot(v, 'downloads(6)', [], 'previews')
    shot(v, 'news_page()', [], 'news')
    shot(v, 'news_open(2,nil,know_list())', [''] * 20, 'guides')
    shot(v, 'games_menu()', [], 'games')
    shot(v, 'psp_menu()', ['down'], 'psp')
    shot(v, 'app_manager()', ['r'], 'manager')
    v.lua.execute('__VIEW=1'); shot(v, 'autoplugin()', ['down'] * 4, 'plugins')
    v.lua.execute('for i=1,#GROUPS do if tostring(GROUPS[i].name):find("Quick Menu") or tostring(GROUPS[i].id):find("QUICK") then QM=GROUPS[i] end end')
    if v.g.QM: shot(v, 'group_page(QM)', ['down'], 'group')
    shot(v, 'dofile("menu.lua")', [], 'HOMERT', ROOT + '/screenshots/')
    shot(v, 'menu_settings()', ['r', 'down', 'down'], 'SETTINGSRT', ROOT + '/screenshots/')
    shot(v, 'change_font()', ['down', 'down'], 'fonts')
    shot(v, 'apps_menu()', ['down'], 'TOOLSET', ROOT + '/screenshots/')
    v.close()
