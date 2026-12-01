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
| T1 | S1, S2 | inline: Lua emitter inside `tools/build_wiki.py` | |
| T2 | S1, S3 | inline: `addons/PriestGuide` skeleton and the client chrome | |
| T3 | S3, S5 | inline: navigation, scroll and search | |
| T4 | S4 | inline: open on the zone the player enters | |
| T5 | S1, S2 | inline: docs, packaging and the single regeneration command | |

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
