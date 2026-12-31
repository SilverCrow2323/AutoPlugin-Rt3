# Development

[Home](../README.md) · [Plugin list](PLUGINS.md)

The app is written in Lua and runs on [ONElua](https://github.com/ONElua) (`eboot.bin`), a Lua 5.1 with a few additions such as `+=`, `!=` and `continue`.

## Folders

| Folder | Content |
| --- | --- |
| `AUTOPLUG2/` | The app: everything here goes into the VPK |
| `AUTOPLUG2/plugins/` | Lists: plugins, PSP plugins, apps, groups, load order, data folders |
| `AUTOPLUG2/scripts/` | Code. `ui.lua` draws, `psvita/installer.lua` installs, `psvita/check.lua` checks the config, `psvita/assets.lua` finds or downloads files |
| `AUTOPLUG2/resources/` | Plugin files |
| `AUTOPLUG2/lang/`, `AUTOPLUG2/guides/` | Texts and guides, one per language. English is used when one is missing |
| `docs/jp/` | The page for the phone that turns the key of Vita JP Overlay into a QR code. Published with GitHub Pages from `docs/` |
| `feed/` | `catalog.json`: what is new since each version of the app, read by it at every start. Generated |
| `plugins/` | Copies of the lists for the versions before 3.6.0. Generated |
| `screenshots/`, `font/`, `vpks/`, `Translations/` | Read online by the app, not in the VPK |
| `scripts/release/` | Build, checks, daily sync |
| [`zeppelin/`](../zeppelin/README.md) | Source of Tai Zeppelin, in C. The built file is in `AUTOPLUG2/resources/plugins` |
| [`settingsdeploy/`](../settingsdeploy/README.md) | Source of SettingsDeploy, in C |
| [`explorer/`](../explorer/README.md) | Source of Esplora Risorse, in C and C++ (GPL-3.0) |
| `tests/` | The app on a simulated Vita |

## Change the lists

Edit `AUTOPLUG2/plugins/plugins.lua` or `psp.lua`, then run:

```sh
pip install lupa pillow
python3 scripts/release/sync_catalog.py   # feed/catalog.json, online copies and list of files
python3 scripts/release/make_docs.py      # docs/PLUGINS.md
```

Raise `version` when the files of a plugin change: that is what offers the update to people who have it.

| Field | Meaning |
| --- | --- |
| `name`, `KEY`, `desc`, `v`, `cat` | Name "by" author, text key, description, version shown, category |
| `path` + `section`, `path2` + `section2`, `path3` + `section3` | File and taiHEN section. `"?"`: the user picks a game; `"?*"`: a game or `*ALL` |
| `sections` | More sections for `path` |
| `path_url`, `path2_url`, ... | Direct link. Without it the file comes from `AUTOPLUG2/resources/plugins` |
| `archive`, `archive_url`, `archive_dirs` | Zip with the files, and the folders inside it |
| `extra` | Other files: `{file, to, keep}`; `keep` never overwrites the user's copy |
| `dir` | Subfolder of `ur0:tai/` |
| `needs` | Kernel helpers added first (`ioplus.skprx`, `kuio.skprx`, `ds3.skprx`) |
| `requires` | Plugin the user must install first |
| `clash`, `hard` | Plugins that cannot be active together; `hard` never offers to remove them |
| `replaces` | Variants of the same plugin, taken out on install |
| `top`, `after`, `before` | Position in the section |
| `hw`, `fw` | Only this model / these firmware versions |
| `qm`, `qm_required` | File for QuickMenuReborn, copied when it is installed |
| `REMOVE` | Not in the list: it has a menu of its own |
| `games` | Title IDs the plugin is made for: it appears in Plugins by game |
| `note` | Text key shown before the install |
| `old` | Marked as older in the list |

`groups.lua` joins plugins about the same thing, `order.lua` holds the load orders asked for by authors, `datafolders.lua` says who owns the folders in `ux0:data`, `apps.lua` lists apps and installers.

## Test

```sh
cd tests && python3 -m unittest test_tai test_app test_history test_pre test_feed test_jp test_upstream
python3 ../zeppelin/tests/test_zeppelin.py
python3 ../settingsdeploy/tests/test_settingsdeploy.py
python3 ../explorer/tests/test_explorer.py
```

Every plugin of the list is installed and removed on a simulated console. What it writes in `config.txt` is read back by the real taiHEN parser (`tests/taihen-parser`, MIT, by Davee). This does not replace a test on a real console.

## Build

```sh
python3 scripts/release/build_vpk.py --version 3.6.1 --edition standard --output dist
python3 scripts/release/build_vpk.py --version 3.6.1 --edition full --output dist
```

A release also has `...-update.zip`, made by `scripts/release/build_update.py`: the files that are not the same in the releases from 3.4.5 on. The app compares itself with `...-standard.vpk.files.txt` (or the full one), takes that package, asks one by one for what is still missing, checks everything and changes only those files. When it cannot, it takes the whole VPK. It is not a VPK because the installer of the console replaces the whole folder of the app.

The Standard edition leaves out the plugin files listed in `AUTOPLUG2/plugins/files.lua` and downloads them from the `master` branch: publish the sources before a Standard VPK. `sce_sys/package` must not exist, because a `head.bin` with another Title ID stops the install at 99%.

## Release

Set `VERSION` in `.github/workflows/release-vita.yml`, write `docs/RELEASE_NOTES.md` and push to `master` with `[release]` in the commit message, or start the workflow by hand. It tests, builds both editions and publishes them as a prerelease.

## Daily sync with AutoPlugin2

`.github/workflows/sync-upstream.yml` runs `sync_upstream.py` once a day:

- a plugin missing here is added;
- one that is here is updated only if theirs is newer, or if they rebuilt the same version;
- what is the same or newer here is left alone;
- records with a menu of their own, or files that are missing, are only listed in the report.

It commits only when the tests pass. `scripts/release/upstream.json` remembers what has been seen, so a plugin removed here does not come back.

## News

`AUTOPLUG2/news/index.txt` has one line for each, the newest first: `id|date|revision|icon|kind` (`APP`, `PLUGIN` or `LAB`). The texts are `AUTOPLUG2/news/<LANGUAGE>/<id>.md`: a title, a line that sums it up, the rest. Besides Markdown there are `:::box info|ok|warn|stop Title`, `:::flow` with `A -> B -> C`, `:::icons` with `picture|name` and `:::bar-chart`, each closed by `:::`. Pictures go in `screenshots/`. What is new in the catalogue is always listed, each with what it does. A push to `master` is enough: the app downloads what it does not have. Raise the revision to show one again.

## Guides and screenshots

`AUTOPLUG2/know/index.txt` names the pages of *Guides & know-how*, `know/<LANGUAGE>/<name>.md` holds them, written like the news. A language without a page shows the English one. `python3 tests/screens.py` draws the pictures of the documentation again.

## New releases of the authors

`check-authors.yml` runs every night and keeps one issue with the plugins and apps that have a newer release, and the files of it that we do not install.

`shots.yml` runs every week: `get_shots.py` looks for the screenshots of the apps that have none, and keeps them in `plugins/shots`.

`update-plugins.yml` runs every day and updates by itself the plugins whose new release has the same files in the same places, after two days. Kernel plugins, previews and anything with other parts are left to a person: they are in the summary of the run. `python3 scripts/release/update_plugins.py report.md --dry` only says what it would do.

## Previews

An app of `plugins/apps.lua` with `cat = "PREVIEW"`, `lab = true` and a `repo` says COMING SOON until that repository has a release, or a prerelease, with a `.vpk`. The newest one is offered from then on. Drafts do not count, and the VPK must have the Title ID written in the list.

## Self update

`git/release.lua` reads the releases of GitHub, `scripts/update.lua` downloads and checks, `git/apply.lua` puts the files in place from a copy in `ux0:data/AUTOPLUGRT/updates/`. For a new release change three things together: `VERSION` in the workflow, `APP_RELEASE` in `AUTOPLUG2/git/shared.lua` and the changelog; the build stops when the first two differ. `build_vpk.py` writes `git/files.txt` (size and name of every file), which the app checks before it replaces itself.

## New things without a new version

Everything in `AUTOPLUG2/plugins`, the texts it uses, the guides, the icons of the apps and `AUTOPLUG2/news` reach the consoles by themselves from 3.6.0 on:

1. Change the lists in `AUTOPLUG2`, or add a page to `AUTOPLUG2/news` (a line in `index.txt`, a text for each language).
2. `python3 scripts/release/sync_catalog.py`, then the tests.
3. Push to `master` without `[release]`: at the next start the apps have it.

A record that needs code of a newer app takes `min_app = "3.7.0"`. An id like `zeppelin-3.0` goes in the box of Tai Zeppelin, `3.6.0` in the one of the app, `new-emulators` stands on its own. `scripts/release/feed_state.json` holds the numbers of the changes: never delete it.
