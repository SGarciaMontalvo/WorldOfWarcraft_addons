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

Copy the zip to the gaming PC and unzip it into:

```text
World of Warcraft\_classic_beta_\Interface\AddOns\
```

WoW: Forever ships as the `wow_classic_beta` product, so its client folder is
`_classic_beta_`. The zip keeps the addon folder on top, so unzipping straight
into `Interface\AddOns` lands it in the right place.

In game, run `/reload` to pick up the change. A brand new folder needs the
client restarted or a logout/login.

## Addons

| Addon | What it does | Status |
| --- | --- | --- |
| `FelWatch` | Movable frame with health/mana bars, level and experience, zone, session time and death counter, plus counts of tracked consumables (Healthstone by default). | v0.1.0, awaiting in-game check |
| `InnerReminder` | Warns you when Inner Fire is not active on you, and shows the charges left on it. | v0.1.0, awaiting in-game check |
| `Baglock` | Locks the objects in your bags so they are not sold or thrown away by mistake: the locked item gets a red frame, and a modal asks before selling it or dropping it. | v0.1.0, awaiting in-game check |

## Rules of the road for this client

WoW: Forever runs the mainline 12.x UI codebase, so the modern namespaced API
is available. It also inherits the 12.0 *secret values* rules: in combat,
unit health, power, auras and cooldowns come back as secret values that cannot
be compared or formatted. `docs/api-notes.md` has the details and the safe
patterns; read it before writing anything that reads combat data.
