# warcraft

Personal World of Warcraft addons, built for **WoW: Forever** (client `1.60.1`,
interface `16001`).

This repository is standalone. It shares no code, no runtime and no build with
any other project in the store: it is a Lua addon workshop, not an application.

## Layout

```text
addons/<AddonName>/      one folder per addon, with its .toc and .lua files
  core.lua               pure logic, no WoW globals (unit testable)
  main.lua               the client side glue: frames, events, slash commands
test/<name>_spec.lua     specs for the pure core, run with plain Lua 5.1
tools/test/run.sh        test runner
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
tools/test/run.sh                      # whole suite
tools/test/run.sh test/core_spec.lua   # one spec
```

Specs must only use Lua 5.1 syntax: the game runs 5.1, so `goto`, integer
division and `table.unpack` are not available in shipped code.

## Package and install

```bash
tools/package.sh addons/FelWatch
# -> dist/FelWatch-0.1.0.zip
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

## Addons

| Addon | What it does | Status |
| --- | --- | --- |
| `FelWatch` | Movable frame with health/mana bars, level and experience, zone, session time and death counter, plus counts of tracked consumables (Healthstone by default). | v0.1.0, awaiting in-game check |
| `InnerReminder` | Warns you when Inner Fire is not active on you, and shows the charges left on it. | v0.1.0, awaiting in-game check |
| `Baglock` | Locks the objects in your bags so they are not sold or thrown away by mistake: the locked item gets a red frame, and a modal asks before selling it or dropping it. | v0.1.0, awaiting in-game check |

## Guides

| Guide | What it covers |
| --- | --- |
| [`docs/guia-pvp-sacerdote-sombras.md`](docs/guia-pvp-sacerdote-sombras.md) | JcJ guide for a Shadow Priest on a Forever realm, in Spanish with Blizzard's official spell names: talent build, rotation, control chains, defensives, burst, mana, matchups, battlegrounds, open world, gear, consumables, common mistakes, a four-week practice plan and an English-to-Spanish glossary. |
| [`docs/guia-pvp-sacerdote-sombras.html`](docs/guia-pvp-sacerdote-sombras.html) | The same guide as **one self-contained HTML file**, skinned like the game client UI: the real client spell icons, official battleground maps, a quest-log index, collapsible panels and a print stylesheet. Every image is embedded as a `data:` URI, so this single file needs no `assets/` folder and no network: copy it anywhere, double click it. |

The guide speaks the client's own Spanish: **Explosión mental** (Mind Blast), **Despelleje mental**
(Mind Flay), **Palabra de las Sombras: dolor**, **Peste devoradora**, **Alarido psíquico**, **Forma de las
Sombras**. Every name comes from Wowhead's tooltip service with `locale=6` (the esES localisation the
game ships), never from a hand translation.

## Guide sources and build

```text
tools/templates/guia-jcj.template.html              editable HTML, points at docs/assets/ (small diffs)
docs/guia-pvp-sacerdote-sombras.html                THE guide: same page, images inlined (~743 KB)
tools/build_guide.py                                template + assets -> single file
docs/assets/
  build_icons.py         fetches every official name + icon and writes the manifest
  manifest.json          key -> { id, es, icon, source, file }
  icons/<key>.jpg        34 spell icons, 56x56, straight from the Wowhead CDN
  maps/*.jpg             official Warsong Gulch, Arathi Basin and Alterac Valley maps
```

Edit the **template**, then rebuild the single file:

```bash
python3 tools/build_guide.py                 # template + assets -> docs/guia-...html
python3 docs/assets/build_icons.py           # refresh names/icons (needs network once)
```

`build_guide.py` fails loudly if an image is missing or if any `src`/`href` still points at `assets/`,
so a half-embedded file never reaches the docs folder. Never edit the generated HTML by hand: the next
build overwrites it.

Five talents exist only in Forever (`Despelleje mental mejorado`, `Contagio devorador`, `Muerte
temprana`, `Inspiración oscura`, `Disciplinas gemelas`): Wowhead has no entity for them yet, so their
name follows the official translation of the ability they improve and they borrow its icon. The
manifest marks them `source: derived` and the guide says so.

Icons and maps are © Blizzard Entertainment, kept locally as personal reference material.

## Rules of the road for this client

WoW: Forever runs the mainline 12.x UI codebase, so the modern namespaced API
is available. It also inherits the 12.0 *secret values* rules: in combat,
unit health, power, auras and cooldowns come back as secret values that cannot
be compared or formatted. `docs/api-notes.md` has the details and the safe
patterns; read it before writing anything that reads combat data.
