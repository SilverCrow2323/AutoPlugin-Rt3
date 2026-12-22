Tested in a simulator, **not yet confirmed on a real console**. Copy `ur0:tai/config.txt` to a PC first.

| File | |
| --- | --- |
| `...-standard.vpk` | Small. Plugin files are downloaded when you install them |
| `...-full.vpk` | Plugin files are inside |

Same app, same Title ID `RTAP00001`: one replaces the other. [User guide](https://github.com/SilverCrow2323/AutoPlugin-Rt3/blob/master/docs/GUIDE.md) · [Guida in italiano](https://github.com/SilverCrow2323/AutoPlugin-Rt3/blob/master/docs/GUIDA.it.md)

## New

- Boot Pit-Stop is now **Tai Zeppelin**. The app replaces the old one by itself if you had installed it.
- Two versions of the menu at start: hold **Square** for the text one, **R + Square** for the one with graphics.
- *Turn off those with problems*, at start and in the app: turns off in config.txt the plugin that stopped the last start and those with an error, all at once.

**Try Tai Zeppelin last**, with a copy of `config.txt` on a PC. If it gives trouble, start holding L and remove it from *Config & boot*.

## From beta 7

- Bigger text: the usual size is one step up, details and guides more than that, with tables that no longer cut the words. Settings goes up to 130 %.
- Groups have a small folder in the plugin list, and say how many plugins are inside.
- Select in the plugin list opens *Search / view*: the four views can be changed without leaving the page.
- Plugins made for single games are no longer in the main list. They are all in *Plugins by game*, which has a new tab, *By plugin*, also for games that are not installed. The search and *Installed* still find them.
- vita-memio and Turbo Storage: installing one now takes out every line of the other. Before, the second file and the settings page of Turbo Storage stayed. This goes for all plugins that cannot stay together.
- If two plugins in config.txt should not be together, the app asks which one to keep as soon as it opens, once.
- config.txt is checked against taiHEN's own reader. New problems found and repaired: lines of 256 characters or more (taiHEN skips everything below them), hidden bytes, notes written after a plugin on the same line, letters that are not allowed. The app never writes a file with these.

Older versions: [changelog](https://github.com/SilverCrow2323/AutoPlugin-Rt3/blob/master/CHANGELOG.md).

14 plugin files are still only on Brewology and are downloaded from there in both editions. VitaTuner, OoE-Plugin, LumiVita and JamaisVu are left out because they have no complete public release.
