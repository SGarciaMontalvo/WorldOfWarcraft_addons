# Deploying an addon to the gaming PC

## 1. Package

```bash
cd /home/deploy/projects/warcraft
tools/package.sh addons/BetterBagsForever
```

Output: `dist/BetterBagsForever-<version>.zip`. The script refuses to run if the `.toc`
file is missing or named differently from the folder.

## 2. Copy

The zip goes to the gaming PC (any way Sergio prefers: file sharing, usb, mail
to self). On the gaming PC, unzip it into:

```text
World of Warcraft\_classic_beta_\Interface\AddOns\
```

Forever ships as the `wow_classic_beta` product, so the client folder is
`_classic_beta_`. The zip already contains the `BetterBagsForever` folder on top, so
unzipping into `Interface\AddOns` is enough.

## 3. Reload

- In game: `/reload`.
- A brand new addon folder is only picked up after a full client restart or a
  logout and login.

## 4. Read the errors

- `/console scriptErrors 1` turns Lua errors into chat messages.
- A Lua error catcher addon (BugSack or Lua Error Handler) keeps the full
  stack trace and the line number, which is what a fix needs.
- When reporting an error back, the useful bits are: the addon name, the file
  and the line, and the exact message.

## 5. Verify

`tools/test/run.sh` covers the pure logic. The client side can only be verified
in game, and that check is listed in `odd/tasks/warcraft-addons.md` (L5).

## 6. The guide data

`addons/PriestGuide/data.lua` is generated, not written by hand: it comes from
`tools/wiki/` through `tools/build_wiki.py`. Regenerate it before packaging
whenever the guide changed, and never edit the Lua file directly.

```bash
python3 tools/build_wiki.py     # regenerates docs/wiki and the addon data
tools/test/run.sh               # the data specs load the emitted file
tools/package.sh addons/PriestGuide
```

The web pages and the addon can never disagree, because there is a single
source and one command writes both.
