# Priest guide inside the game

An addon that shows the priest guide that already lives in `tools/wiki/` without
duplicating it: one source, two targets (the Alexandria site and the addon).

## Specs

- **S1** — The guide is available inside the game, in an addon, and its only
  source of truth stays `tools/wiki/` (the JSON data plus the hand-written
  fragments). Nothing is retyped for the addon.
- **S2** — One command regenerates both targets. Sergio: "En este segundo caso
  habría que actualizar el addon y la web con cada cambio" — so there is never
  a second place to edit.
- **S3** — Sergio: "dentro lo quiero bonito, ya sea con assets del juego o con
  lo que sea, pero no quiero que parezca una chapuza. Quiero que parezca una
  guia que está bien integrada dentro de la armonía artística del juego". The
  window uses the client's own chrome and typography; no flat grey boxes.
- **S4** — The guide opens with a slash command, and also by itself when the
  player enters a dungeon or a battleground that the guide documents.
- **S5** — It can be read: index, sections, scroll and a simple search, without
  leaving the game.
- **S6** — Nothing restricted: text, the client's textures and its fonts. The
  addon cannot read the web, and it does not try.

## Tasks

| ID | Specs | Route | Commit |
| --- | --- | --- | --- |
| T1 | S1, S2 | inline: Lua emitter inside `tools/build_wiki.py` | `5c5f9f8` |
| T2 | S1, S3 | inline: `addons/PriestGuide` skeleton and the client chrome | `d14d9f3` |
| T3 | S3, S5 | inline: navigation, scroll and search | `d14d9f3` |
| T4 | S4 | inline: open on the zone the player enters | `d14d9f3` |
| T5 | S1, S2 | inline: docs, packaging and the single regeneration command | `d14d9f3` |

## Log

- **L1** — "Hemos creado unas guias de sacerdote que hemos colgado en
  alexandria. ¿Sería posible acceder a ella desde dentro del juego con un
  addon? ¿ O bien replicarla? En este segundo caso habría que actualizar el
  addon y la web con cada cambio". Then: "Arranca pero aviso: dentro lo quiero
  bonito, ya sea con assets del juego o con lo que sea, pero no quiero que
  parezca una chapuza. Quiero que parezca una guia que está bien integrada
  dentro de la armonía artística del juego".
- **L2** — Design directions in `design/priest-guide-in-game/`:
  `01-marco-dorado.html` (native gold dialog, side index, dark panels),
  `02-pergamino.html` (quest-text parchment, tabs, single column) and
  `03-codice.html` (dark codex, master-detail, search and filters). The three
  are alternatives; none is chosen yet. Palette and component rules are captured
  in `design/system.md`, synced from `tools/wiki/wiki.css`.
- **L3** — Sergio chose `01-marco-dorado.html`: the client's gold dialog chrome
  with a side index. The addon therefore reuses the client's own
  `UI-DialogBox-Gold-*` textures and its font objects instead of painting boxes,
  which is what makes it read as part of the game rather than a panel.
- **L4** — Evidence: the emitter writes 7 pages, 28 dungeons, 4 battlegrounds and
  55 zone keys into a 77 KB `data.lua` that loads under `lua5.1`, is idempotent
  on a second run, and leaves the generated website byte-identical except for its
  daily date stamp. Suite: 97 passed, 0 failed (29 new specs: 21 for the core and
  8 for the emitted data). The two accent bugs the specs caught are real: a Lua
  pattern class works on bytes, and Lua 5.1 `lower()` leaves accented capitals
  alone, so `Sima Ígnea` searched as `sima Ígnea` until both were handled.
- **L5** — Slice boundary: `bea7411` (design and system, 724 lines) and
  `5c5f9f8` (emitter and data, 1136 lines) are the first two slices; the client
  glue and its docs close the feature in a third. Delivery shape: merge to `main`
  after the in-game check, like the previous addon.
- **L6** — Native review of `f1a88d6..6a746c7` (lineage `review-16bc29beef35a34a`,
  2957 lines, three lenses risk/resilience/reliability): **approved**, 14 advisory
  findings, no correction transition. Four of them were real and are fixed here:
  `/guia <texto>` fell through to a plain toggle whenever the first hit was a
  page, `lastOpened` was written before the window opened and never cleared when
  the player left a covered zone (so re-entering the same dungeon stayed silent),
  a note could paint its tag twice, and the slash handler rebuilt the whole
  search index on every command. The emitter now also drops control bytes. Specs:
  101 passed, 0 failed (4 new ones pin the routing).
- **L7** — Sergio asked what the guide was missing and chose four additions:
  triage, gear by level band, glossary and macros ("El resto no porque soy casi
  60"). Written as four new fragments registered in `site.json` (11 pages now),
  so they reach the website and the addon through the same single source. The
  gear page gives criteria and the real dungeons of the 40–60 stretch instead of
  inventing item names, because those depend on the client's localisation: said
  so on the page rather than pretending to know them. `pre` got its own style
  so macro blocks read like the rest of the guide.
