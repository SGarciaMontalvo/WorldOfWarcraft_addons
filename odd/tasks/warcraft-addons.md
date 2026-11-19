# FelWatch and the addon workshop

**Feature**: a standalone workshop for personal World of Warcraft addons, plus
the first addon (FelWatch) that proves the pipeline end to end.

**Repo**: `/home/deploy/projects/warcraft` (local git only, no remote).

## Specs

- **S1** — "Este proyecto está completamente separado del resto, no tiene nada que
  ver ni con alexandria, cadete ni nada."
  The repository is self contained: its own git history, its own toolchain, no
  shared code or runtime with any other project in the store.
- **S2** — "estoy enganchado a World of Warcraft forever, y me gustaría crar mis
  propios addons para el juego"
  Every addon targets WoW: Forever: client 1.60.1, interface 16001, game type
  `forever`/`camelot`, modern namespaced API.
- **S3** — "¿Serías capaz de hacerlo? ¿Cómo lo haríamos?"
  Deliver both the answer and the proof: a real addon that loads in the client,
  plus a repeatable way to build the next ones (tests, packaging, documentation
  of the client constraints).
- **S4** — "En otro PC Windows, copia manual"
  Deployment is a packaged zip that Sergio copies by hand into the client.
- **S5** — "Solo local, git en /projects/warcraft"
  Local git repository, no remote.
- **S6** — "Todavia no lo tengo decidido" (primer addon)
  The first addon must be a low regret baseline that proves the pipeline, and
  the warlock specific shortlist must be delivered as a ranked roadmap for him
  to choose from.

## Tasks

| ID | Specs | Route | Commit |
| --- | --- | --- | --- |
| T1 | S1, S5 | inline: repo, toolchain, test runner, packager | `2b2cf26` chore(herramientas): bootstrap del taller de addons de WoW |
| T2 | S2, S3 | inline: pure core of FelWatch, test first | `e7f9531` feat(felwatch): nucleo puro con sus specs |
| T3 | S2, S3, S4 | inline: client glue, TOC, packaging for manual copy | `94c7302` feat(felwatch): frame de cliente y comandos slash |
| T4 | S2, S3 | inline: API notes, roadmap, README, runbook | `9964528` docs: notas de API de Forever, roadmap y runbook de despliegue |
| T5 | S3 | inline: record the slice boundary and the real commits | `pendiente` docs: registrar el corte de slices y los commits reales |

## Slices

The branch `feature/felwatch-foundation` carries 1339 authored lines in 3
commits since `main` (`2b2cf26`). That is over the ~400 line review slice, so
the boundary is recorded here and the delivery shape is chosen here:

- **Delivery shape**: there is no remote and no pull request. The delivery
  artefact is the packaged zip per addon (`tools/package.sh`), and the branch
  is what the in-game check runs against.
- **Verifiable boundary**: the useful split is behavioural, not volumetric.
  `core.lua` plus its 39 specs are pure logic and are verified here; `main.lua`
  is the part that only the game can verify.
- **Merge**: the branch is not merged into `main` yet, because the in-game check
  (L5) is still pending. Merging is Sergio's call once the addon loads.

## Log

- **L1** — "Este proyecto está completamente separado del resto, no tiene nada que
  ver ni con alexandria, cadete ni nada. La cosa es que estoy enganchado a World
  of Warcraft forever, y me gustaría crar mis propios addons para el juego,
  ¿Serías capaz de hacerlo? ¿Cómo lo haríamos?"
- **L2** — Answers to the framing questions: the target client is "World of
  Warcraft Forever, que es uno que han lanzado hace un par de semanas"; the game
  runs on another Windows PC and changes are copied by hand; the first addon is
  "Todavia no lo tengo decidido"; the code lives in a local git repository.
- **L3** — Evidence: WoW: Forever launched 2026-11-04, runs the mainline 12.x UI
  codebase (interface 16001, product `wow_classic_beta`), inherits the 12.0
  secret value rules, and its warlock spellbook is close to Classic Era with no
  `Wild Magic` proc. Healthstone keeps item id 5512.
- **L4** — Decision: the first addon is a baseline (FelWatch: vitals, experience,
  zone, session, tracked consumables) instead of a combat tracker, because
  combat data is secret in this client and a naive tracker would raise Lua
  errors in live play. The warlock specific candidates are ranked in
  `docs/roadmap.md` for the next step.
- **L5** — Open item for the in-game check: confirm that `StatusBar:SetValue`
  accepts a secret health value in Forever, and find the API for item charges.
- **L6** — Decision on delivery: no remote and no pull request, so the review
  slice is recorded in the feature document and the delivery artefact is the
  packaged zip. The branch stays unmerged until the in-game check passes.
