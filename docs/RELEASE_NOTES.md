Tested in a simulator, **not yet confirmed on a real console**. Copy `ur0:tai/config.txt` to a PC first.

| File | |
| --- | --- |
| `...-standard.vpk` | Small. Plugin files are downloaded when you install them |
| `...-full.vpk` | Plugin files are inside |

Same app, same Title ID `RTAP00001`: one replaces the other. [User guide](https://github.com/SilverCrow2323/AutoPlugin-Rt3/blob/master/docs/GUIDE.md) · [Guida in italiano](https://github.com/SilverCrow2323/AutoPlugin-Rt3/blob/master/docs/GUIDA.it.md)

## New

- Bigger text: the usual size is one step up, details and guides more than that, with tables that no longer cut the words. Settings goes up to 130 %.
- Groups have a small folder in the plugin list, and say how many plugins are inside.
- Select in the plugin list opens *Search / view*: the four views can be changed without leaving the page.
- Plugins made for single games are no longer in the main list. They are all in *Plugins by game*, which has a new tab, *By plugin*, also for games that are not installed. The search and *Installed* still find them.
- vita-memio and Turbo Storage: installing one now takes out every line of the other. Before, the second file and the settings page of Turbo Storage stayed. This goes for all plugins that cannot stay together.
- If two plugins in config.txt should not be together, the app asks which one to keep as soon as it opens, once.
- config.txt is checked against taiHEN's own reader. New problems found and repaired: lines of 256 characters or more (taiHEN skips everything below them), hidden bytes, notes written after a plugin on the same line, letters that are not allowed. The app never writes a file with these.

## From beta 6

- Boot Pit-Stop, a new plugin (experimental): hold R + Square at start for a recovery menu. Start without plugins or with storage drivers only, leave out or turn off single plugins, choose what goes on ux0: for that start, read the logs, restart, turn off.
- It logs every plugin that taiHEN loads, with its result. If one stops the start, the next time the menu opens by itself and goes on without it.
- Config & boot > Boot Pit-Stop: the logs of the last starts, and the offer to turn off the plugin that stopped one.

**Try Boot Pit-Stop last**, with a copy of `config.txt` on a PC. If it gives trouble, start holding L and remove it from *Config & boot*.

## From beta 5

- Two editions: Standard downloads the plugin files when they are needed, Full has them inside. *Settings > Download all the files* turns the first into the second.
- New logo, Rt:3rd: at start the first AutoPlugin screen breaks up into it. Any button skips it, Settings turns it off. A holographic puzzle piece turns in the title bar.
- Home page: plugins in the config files, how many are on, off, wrong or in conflict, and the free space.
- Once a day the repository takes new and newer plugins from AutoPlugin2.
- Fixed: changing the language stopped the app with an error.
- Fixed: with updates on at start, new plugin versions were counted but never offered.
- Removed what nobody used any more: the old self-updater, 172 texts, files and images without a use.
- New README, guides in English and Italian, plugin list and notes for developers.

14 plugin files are still only on Brewology and are downloaded from there in both editions. VitaTuner, OoE-Plugin, LumiVita and JamaisVu are left out because they have no complete public release.
