# warcraft

Personal World of Warcraft addons, built for **WoW: Forever** (client `1.60.1`,
interface `16001`).

This repository is standalone. It shares no code, no runtime and no build with
any other project in the store: it is a Lua addon workshop, not an application.

Published at <https://github.com/SGarciaMontalvo/WorldOfWarcraft_addons>.
One folder per addon under `addons/`, and each addon carries its `.toc`, its
code and its own specs, so two addons never share a file.

## Layout

```text
addons/<AddonName>/      one folder per addon, with its .toc and .lua files
  core.lua               pure logic, no WoW globals (unit testable)
  main.lua               the client side glue: frames, events, slash commands
  test/*_spec.lua        the specs of that addon, run with plain Lua 5.1
tools/test/run.sh        test runner: every addons/*/test/*_spec.lua
tools/package.sh         packages an addon into dist/ as a zip to copy by hand
docs/api-notes.md        verified API facts and the secret-value rules of Forever
docs/roadmap.md          candidate addons, ranked, with the API risk of each
odd/tasks/               ODD feature documents
odd/runbooks/            operational procedures (deploy, debugging)
```

## Requirements

- `lua5.1` — the interpreter the WoW client embeds. `sudo apt-get install -y lua5.1`
- `zip` for packaging. `python3` does the same job when `zip` is not installed.

## Test

```bash
tools/test/run.sh                                              # whole suite
tools/test/run.sh addons/BetterBagsForever/test/core_spec.lua   # one spec
```

Specs must only use Lua 5.1 syntax: the game runs 5.1, so `goto`, integer
division and `table.unpack` are not available in shipped code.

## Package and install

```bash
tools/package.sh addons/BetterBagsForever
# -> dist/BetterBagsForever-<version>.zip
```

Copy the zip to the gaming PC and unzip it into the `Interface\AddOns` folder of
the client you actually launch:

```text
World of Warcraft\_forever_\Interface\AddOns\        # product wowf
World of Warcraft\_classic_beta_\Interface\AddOns\   # product wow_classic_beta
```

Both folders are **WoW: Forever** (client `1.60.1`, interface `16001`): `wowf`
is the main Forever channel and `wow_classic_beta` is its beta distribution.
The same zip works for both, because the addon targets interface `16001`,
which belongs to the Forever family only. Classic Era (`_classic_era_`,
interface `11509`) and Classic (`_classic_`, `50504`) are different clients
and skip the addon as out of date.

To know which one you have, look at the folders in the Battle.net install path,
or read the build in the bottom left of the login screen: `1.60.1` is Forever.

The zip keeps the addon folder on top, so unzipping straight into
`Interface\AddOns` lands it in the right place.

In game, run `/reload` to pick up the change. A brand new folder needs the
client restarted or a logout/login.

The specs stay out of the published zip: they run here, the client never loads
them, and they were over half the download.

## Publish

The zip in `dist/` is also what CurseForge receives.
`tools/publish_curseforge.sh addons/<Addon> --dry-run` packages the addon and
prints the metadata without sending anything; the same script without
`--dry-run` uploads it. One tag, `<AddonName>-v<version>`, runs the whole thing
in CI: tests, zip, GitHub release and CurseForge upload, and only for the addon
named in the tag.

The pipeline stays inert until the repository carries `secrets.CF_API_KEY` and
the two `vars.CF_PROJECT_ID_*`. The manual half (creating the projects, the
token, the review of the first file) is in
`odd/runbooks/publish-curseforge.md`.

## Addons

| Addon | What it does | Status |
| --- | --- | --- |
| `Better Bags Forever` | Bags with two signals at a glance: alt+click locks an item and a red cross replaces the old red frame, a modal asks before selling or dropping the item, and an item that belongs to a set saved with the client's equipment manager carries an armor icon. | v0.3.0, awaiting in-game check |
| `Priest Guide` | The priest guide from `tools/wiki/`, inside the game: index, search, the 28 dungeons and the 4 battlegrounds, in the client's own gold dialog frame. It opens by itself when you enter a place the guide covers. | v0.1.0, awaiting in-game check |

Better Bags Forever commands, in game: `/bbf` locks or unlocks the item under
the cursor (or the last one clicked), `/bbf list`, `/bbf clear`, `/bbf scan`
looks at the bags again and `/bbf debug` prints what the addon sees, which is
the output to paste in a bug report. `/bl` and `/baglock` keep working as
aliases of the old name.

The two icons of a slot:

| Icon | Where | What it means |
| --- | --- | --- |
| Armor (`INV_Chest_Plate01`) | top right of the slot | the item belongs to a set saved with the client's equipment manager |
| Red cross (`UI-GroupLoot-Pass-Up`) | top right of the slot | the item is locked; the cross replaces the four red borders of v0.2.0 |

When an item is both, the cross keeps the top right corner and the armor moves
to the top left, so neither signal hides the other. The sets are read from
`C_EquipmentSet`, never written: the addon does not create, edit or equip a set.

### Priest Guide

The guide is not written twice. `tools/wiki/` holds it, and one command
regenerates both targets:

```bash
tools/build_wiki.py            # or: python3 tools/build_wiki.py
```

- `docs/wiki/` — the pages served by Alexandria.
- `addons/PriestGuide/data.lua` — the same guide as data for the addon.

In game: `/guia` (or `/pg`) opens the window, `/guia <texto>` searches the guide
and opens the first match, and `/guia auto` turns the automatic opening on or
off. The window uses the client's gold dialog textures and its font objects, so
it follows the UI scale and the language of the client.

The window is movable, resizable from the bottom right corner, and its size is
remembered in `PriestGuideDB`.

## Priest wiki (WoW: Forever)

The guide is a small wiki, not a single page. Open `docs/wiki/index.html`; it works offline and
copies as a folder.

| Page | What it covers |
| --- | --- |
| [`index.html`](docs/wiki/index.html) | The ten priest changes that matter in Forever, the three specs in one line, and where to start. |
| [`configuraciones.html`](docs/wiki/configuraciones.html) | The three specs: racial priest spells for the six races, key talents, rotation, stats, consumables, macros. |
| [`pve-mazmorras.html`](docs/wiki/pve-mazmorras.html) | All 28 dungeons by level band, what a priest does in each, and the nine new dungeons with Blizzard's access notes. |
| [`pve-bandas.html`](docs/wiki/pve-bandas.html) | Barrow Deeps (10), Hyjal Summit (20) and Onyxia's Lair (40): attunement, boss counts and priest duties per spec. |
| [`pvp-campos.html`](docs/wiki/pvp-campos.html) | The four battlegrounds with client maps, open world, Honor and ranks, and one role per spec. |
| [`pvp-duelos.html`](docs/wiki/pvp-duelos.html) | All nine classes, one by one: what they do to you, your priority with each spec, and the mistake that kills you. |
| [`fuentes.html`](docs/wiki/fuentes.html) | Every source: Kunen's videos chapter by chapter, Blizzard's Spanish notes, class guides and the tooltip service behind the names and icons. |

The wiki speaks the client's own Spanish: **Explosión mental**, **Despelleje mental**, **Palabra de las
Sombras: dolor**, **Peste devoradora**, **Alarido psíquico**, **Forma de las Sombras**, **Sima Ígnea**,
**Cuenca de Arathi**. Names come from Wowhead's tooltip service with `locale=6` (the esES localisation
the game ships) or from Blizzard's Spanish articles, never from a hand translation.

## Wiki sources and build

```text
tools/wiki/site.json       page order, titles and navigation labels
tools/wiki/01..07-*.html   one body fragment per page (the only thing to edit)
tools/wiki/wiki.css        the shared skin
tools/build_wiki.py        fragments + shell -> docs/wiki/*.html, and copies the assets
docs/wiki/                 generated pages (never edit by hand)
docs/assets/
  build_icons.py           fetches every official name + icon and writes the manifest
  manifest.json            key -> { id, es, icon, source, file }
  icons/<key>.jpg          34 spell icons, 56x56, from the client via the Wowhead CDN
  maps/*.jpg               official Warsong Gulch, Arathi Basin and Alterac Valley maps
```

Edit a fragment, then rebuild:

```bash
python3 tools/build_wiki.py                  # fragments -> docs/wiki/*.html + assets
python3 docs/assets/build_icons.py           # refresh names/icons (needs network once)
tools/test/run.sh                            # addon suite, unrelated but cheap
```

Five talents exist only in Forever (`Despelleje mental mejorado`, `Contagio devorador`, `Muerte
temprana`, `Inspiración oscura`, `Disciplinas gemelas`): Wowhead has no entity for them yet, so their
name follows the official translation of the ability they improve and they borrow its icon. The
manifest marks them `source: derived` and the wiki says so.

Icons and maps are © Blizzard Entertainment, kept locally as personal reference material.

## Rules of the road for this client

WoW: Forever runs the mainline 12.x UI codebase, so the modern namespaced API
is available. It also inherits the 12.0 *secret values* rules: in combat,
unit health, power, auras and cooldowns come back as secret values that cannot
be compared or formatted. `docs/api-notes.md` has the details and the safe
patterns; read it before writing anything that reads combat data.
