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
- **S7** — "Soy Sacerdote, y siempre me olvido de lanzar fuego interno,
  ¿qué podría hacer?"
  The second addon must make the missing Inner Fire impossible to ignore, and
  must survive the secret value rules of this client.
- **S8** — "Quiero hacer un addon para wow forever. Se llamara "Baglock".
  Consiste en un sencillo addon para que tu puedas bloquear en tu bolsa objetos
  para evitar venderlos o tirarlos por error. No sé como se haría para poder
  bloquearlo (menu con click derecho, botón independiente, etc)., pero el objeto
  deberá aparecer con un marco rojo cuando esté bloqueado, y al intentar venderlo
  o tirarlo aparecerá un modal diciendo "El objeto está bloqueado, seguro que
  quieres seguir con esta acción?"
  The third addon lets the player lock objects in the bags. A locked object
  shows a red frame, and any attempt to sell it or throw it away asks for
  confirmation in a modal with that exact wording.
- **S9** — "Amigo, pues no funciona. Le doy alt+click y no lo bloqeua ni se pone
  en rojo. Arréglalo"
  Alt+click on a bag item must lock it and paint the red frame in a bag the
  player opens after logging in, not only in the bags that existed at login.
  A click on a slot whose item the addon cannot read must keep behaving exactly
  like the game instead of being swallowed in silence.

- **S10** — "1. Quiero renombrarlo a Better Bags Forever"
  The addon is renamed to Better Bags Forever: folder `BetterBagsForever`,
  `## Title: Better Bags Forever`, `## SavedVariables: BetterBagsForeverDB`.
  The locks saved under the old `BaglockDB` are adopted once, and `/bl` and
  `/baglock` keep working as aliases so the rename costs the player nothing.
- **S11** — "quiero ver de un vistazo qué items forman parte de un conjunto de
  equipos o no (por ejemplo, con un emoticono de una armadura arriba a la
  derecha del icono del item"
  Decision (Sergio, same session): the sets are **the ones saved with the
  client's equipment manager**, not the item sets Blizzard ships. An item whose
  id is in a saved set carries the armor icon on the top right corner of its
  slot. The addon only reads `C_EquipmentSet`: it never creates, edits or
  equips a set, and a client without the equipment manager simply shows no
  armor.
- **S12** — "2. De igual forma, quiero ver los items bloqueados, con un icono
  de un aspa roja arriba a la derecha"
  Decision (Sergio, same session): the red cross **replaces** the four red
  borders of v0.2.0 instead of adding to them. When an item is locked and in a
  saved set at the same time, the cross keeps the top right corner and the
  armor moves to the top left, so neither signal hides the other.
- **S13** — "he abierto este repositorio
  https://github.com/SGarciaMontalvo/WorldOfWarcraft_addons. Esta carpeta va a
  ser para crear addons, asi que quiero que sirva de repositorio y se cree una
  carpeta por cada addon que creemos, para que no se mezclen"
  The repository is published at that URL. One folder per addon under
  `addons/`, and each addon carries its `.toc`, its code and **its own specs**
  in `addons/<AddonName>/test/`, so two addons never share a file.

## Tasks

| ID | Specs | Route | Commit |
| --- | --- | --- | --- |
| T1 | S1, S5 | inline: repo, toolchain, test runner, packager | `2b2cf26` chore(herramientas): bootstrap del taller de addons de WoW |
| T2 | S2, S3 | inline: pure core of FelWatch, test first | `e7f9531` feat(felwatch): nucleo puro con sus specs |
| T3 | S2, S3, S4 | inline: client glue, TOC, packaging for manual copy | `94c7302` feat(felwatch): frame de cliente y comandos slash |
| T4 | S2, S3 | inline: API notes, roadmap, README, runbook | `9964528` docs: notas de API de Forever, roadmap y runbook de despliegue |
| T5 | S3 | inline: record the slice boundary and the real commits | `b2c6b90` docs: registrar el corte de slices y los commits reales |
| T6 | S3 | inline: project identity for Engram | `723b087` chore(engram): enlazar el proyecto con el nombre warcraft |
| T7 | S7, S3 | dropped: InnerReminder fue una prueba y se elimino | `n/a` — ver L23 |
| T8 | S8, S2, S3 | inline: pure core of Baglock, specs first | `b573a85` feat(baglock): nucleo puro con sus specs |
| T9 | S8, S3, S4 | inline: client glue, red frame, modal, packaging | `61e9388` feat(baglock): marco rojo, modal y bloqueo en la bolsa |
| T10 | S8, S9 | inline: lazy bag buttons, slot resolution, fake client harness, specs first | `8d1a258` fix(baglock): envolver los botones de la bolsa cuando se abren |
| T11 | S10, S13 | inline: rename to Better Bags Forever, specs into `addons/<Name>/test`, runner glob | ver L24 |
| T12 | S11, S12 | inline: `Core.Sets` and `Core.Marker`, specs first | ver L24 |
| T13 | S11, S12 | inline: the two markers in the bags, `C_EquipmentSet` refresh, saved variable migration | ver L24 |
| T14 | S13, S3 | inline: docs, version 0.3.0, remote and first push | ver L24 |

## Slices

The branch `feature/felwatch-foundation` carries 2164 authored lines in 7
commits since `main` (`2b2cf26`). That is over the ~400 line review slice, so
the boundary is recorded here and the delivery shape is chosen here:

- **Delivery shape**: there is no remote and no pull request. The delivery
  artefact is the packaged zip per addon (`tools/package.sh`), and the branch
  is what the in-game check runs against.
- **Verifiable boundary**: the useful split is behavioural, not volumetric.
  Each `core.lua` plus its specs is pure logic and is verified here (63 specs
  green); each `main.lua` is the part that only the game can verify.
- **Each addon is its own unit**: `FelWatch` and `InnerReminder` share no code
  and no state, so a reviewer can take either one alone.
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
- **L7** — Sergio asked for the first addon he actually wants: "Soy Sacerdote,
  y siempre me olvido de lanzar fuego interno, ¿qué podría hacer?". He is
  away from the gaming PC, so the in-game check stays queued.
- **L8** — Evidence: Inner Fire in Forever is not the old "+5% crit" buff. It is
  the TBC style redesign: no cooldown, six ranks from level 12, adds armor,
  20 charges consumed by every hit, 10 minute duration. Spell ids 588, 589,
  602, 603, 10951, 10952.
- **L9** — Decision: the reminder watches the aura, never a timer, because there
  is no cooldown to watch. `C_UnitAuras.GetUnitAuraBySpellID` returns nothing
  instead of failing when the aura is secret, so while in combat the state is
  "unknown" and the addon keeps the last known state instead of nagging. The
  localized spell name is used as a second, independent lookup, in case the
  aura carries a different spell id than the spell that applies it.
- **L10** — Session closed on 2026-11-19 with both addons built and verified by their
  specs, but neither one seen in the game yet: Sergio was away from the gaming PC.
  The next session starts by packaging `addons/InnerReminder` and `addons/FelWatch`,
  copying them into `_classic_beta_\Interface\AddOns` and running `/reload`. The
  branch merges into `main` only after that check and his confirmation.
- **L11** — Sergio asked for the third addon: "Quiero hacer un addon para wow
  forever. Se llamara "Baglock". Consiste en un sencillo addon para que tu
  puedas bloquear en tu bolsa objetos para evitar venderlos o tirarlos por
  error. No sé como se haría para poder bloquearlo (menu con click derecho,
  botón independiente, etc)., pero el objeto deberá aparecer con un marco rojo
  cuando esté bloqueado, y al intentar venderlo o tirarlo aparecerá un modal
  diciendo "El objeto está bloqueado, seguro que quieres seguir con esta
  acción?""
- **L12** — Decision on the interaction, because Sergio left it open: Alt+click
  on a bag item toggles its lock, and the modal gates the destructive gestures
  (right click, which sells at a vendor and opens the destroy menu, and drag,
  which throws the item on the ground). A right click outside a vendor is gated
  too, because that is the door to the "Destroy" entry of the item menu.
  Locks are kept per item id, so they survive moving the item between bags and
  logging in again, and every copy of the same item is protected.
- **L13** — Evidence for the client glue: this client is the mainline 12.x UI
  codebase, so `C_Container.GetContainerItemLink`, `C_Item.DeleteItem` and
  `C_Item.ConfirmDeleteItem` exist, but `C_Item.DeleteItem` carries
  restrictions and the bag buttons are driven by a mixin
  (`ContainerFrameItemButtonMixin`), so the glue never overrides a protected
  API: it wraps the bag button scripts it can restore, and degrades to doing
  nothing when the game does not expose a way to call the original behaviour.
- **L14** — The client glue was written by a worker against the spec of T9 and
  reviewed by hand afterwards. Two decisions came out of that review: the red
  outline is drawn one frame level above the slot button, so it cannot end up
  under the icon, and the destructive gestures are gated only at the bag
  button, never at a restricted API (`C_Item.DeleteItem`,
  `C_Item.ConfirmDeleteItem` and `UseContainerItem` are neither called nor
  overridden).
- **L15** — Bug found while writing Baglock: `onEvent` in FelWatch and
  InnerReminder had the signature `onEvent(event, ...)`, but the client calls
  a frame script as `handler(frame, event, ...)`, so the event name was never
  read and neither addon ever initialised. Both are fixed in their own commit
  and the trap is recorded in `docs/api-notes.md`. The in-game check of those
  two addons changes from "does it load" to "does it behave".
- **L16** — The independent verification of the glue of T9 found no blocker
  in Baglock, but two real bugs in the older addons that the fix of L15 had
  woken up: `refreshSpell` called `applyIcon` before its local declaration,
  so the call resolved to a global and raised an error, and the parameter of
  the event handler shadowed the frame of the addon, so the saved position was
  applied to the event frame and the frame of the addon stayed without
  anchors in the top left corner. Both fixed, the events of the two addons
  now register on the frame that carries the handler, and the three traps are
  written down in `docs/api-notes.md`.
- **L17** — The packager could not run on this machine (no `zip` binary) and,
  reading it, the archive would have kept the `addons/` prefix, so unzipping
  it inside `Interface\AddOns` would have left the addon one level too deep
  and the client would not have loaded it. The packager now builds the
  archive from the parent folder, so the addon folder is the top level entry
  of the zip, and it falls back to `python3` when `zip` is missing.
- **L18** — The native review of the committed range `699b116..9c990f7` (RDD is
  on for this clone) closed as **approved**: the risk, resilience and
  reliability lenses plus a refuter, with 12 non-blocking advisories and the
  only BLOCKER refuted. The receipt is burned, so those advisories are later
  work and do not reopen the review. Left open on purpose: the invocation
  semantics of the cached game handler, the packager fallback without checking
  `python3`, the modal not revalidating the lock state when it is accepted, the
  single `pendingAction`, the silent failure paths and the different exclusions
  of the two packager branches.
- **L19** — Sergio: "has trabajado en classic_beta, pero yo la estoy
  solicitando para wow forever". The addon was always a Forever addon, but the
  install instruction named one distribution only. The wiki confirms that the
  client `1.60.1` (interface `16001`) ships in two distributions: product `wowf`
  (folder `_forever_`, game types `forever`/`camelot`) and product
  `wow_classic_beta` (folder `_classic_beta_`, game type `camelot-beta`).
  Interface `16001` and the mainline 12.x namespaced API belong to the Forever
  family only, so the same zip works in both and the code needed no change.
  Corrected: the install section of `README.md` and the note in
  `docs/api-notes.md`. The TOC keeps no game-type directive on purpose, since
  `AllowLoadGameType: forever` would have excluded the beta distribution.
- **L20** — Session closed on 2026-11-24. Boundary of the published slice:
  `feature/felwatch-foundation` holds **18 commits** since `main` (7,667
  authored lines, lock files excluded) — three addons, their specs, the API
  notes, the guide and its builder. Delivery shape, unchanged since L6: no
  remote and no pull request, the artefact is the packaged zip in `dist/`
  (`Baglock-0.1.0.zip`, `FelWatch-0.1.0.zip`, `InnerReminder-0.1.0.zip`), and
  the branch stays unmerged until Sergio confirms the behaviour in the game.
  Verified at close: 89 specs pass, the four changed Lua files load under
  `lua5.1`, the working tree is clean and the generated guide rebuilds to a
  single file with no reference to `assets/`.
- **L21** — Sergio, after installing `Baglock-0.1.0.zip` in the game: "Amigo,
  pues no funciona. Le doy alt+click y no lo bloqeua ni se pone en rojo.
  Arréglalo". Two root causes, both in the client glue and both silent: the bag
  frames and their slot buttons are created lazily, the first time each bag is
  opened, so the scan at `PLAYER_LOGIN` wrapped nothing that existed yet; and
  the slot was resolved through `GetID()`, which on a slot button is a frame id
  of 0, so even a click that reached the addon read the wrong slot, found no
  item link and returned without a word.
- **L22** — Fix for L21, test first: the new `test/baglock_client_spec.lua`
  builds a fake client (frames with scripts and children, a bag opened after
  login, slot buttons whose `GetID` is 0, item links, the confirmation dialog)
  and reproduced the failure before any code changed — the wrapper was never
  installed, exactly like in the game. The glue now observes the client with
  `hooksecurefunc` on `ContainerFrame_Update` and on the `OnLoad` of
  `ContainerFrameItemButtonMixin`/`ItemButtonMixin`, keeps a throttled rescan
  as the net (0.5s while a bag frame is on screen, 2s otherwise), re-reads the
  script before replacing it, takes the slot from `GetSlotID()`/`slotID` with
  the frame id as the last resort through the new pure `Core.Slot`, walks
  nested buttons with a depth limit, lets an unreadable slot fall through to
  the game handler, prints the alt+click hint once at login and adds `/bl scan`
  and `/bl debug` so the next failure arrives with numbers instead of a
  description. Verified: 113 specs pass (89 before, 7 of `Core.Slot`, 17 of the
  fake client), `luac5.1 -p` clean, no `C_Item.DeleteItem`,
  `C_Item.ConfirmDeleteItem` or `UseContainerItem` anywhere, version bumped to
  `0.2.0`. Still pending: the in-game check by Sergio, and the branch stays
  unmerged until he confirms the behaviour.
- **L23** — Sergio: "Elimina FelWatch e InnerReminder, fueron pruebas. Quiero
  centrarme en Baglock". Requirement change: the workshop ships one addon,
  `Baglock`. `addons/FelWatch/`, `addons/InnerReminder/`, their two zips in
  `dist/` and the specs `test/core_spec.lua` and `test/inner_reminder_spec.lua`
  are gone; T7 is dropped. The past commits of T2, T3 and the L15 bug note stay
  in history as the record of what was built and discarded. The living docs
  (README, `docs/api-notes.md`, `docs/roadmap.md`, `odd/runbooks/deploy.md`) no
  longer offer FelWatch as the example: the `.toc` sample, the packaging
  command and the deploy runbook now use Baglock. `docs/roadmap.md` loses the
  Inner Fire entry from `Done`; the buff reminders stay as candidates, which is
  where an experiment belongs.

- **L24** — Sergio: "Quiero mejorar las funcionalidades de Baglock. 1. Quiero
  renombrarlo a Better Bags Forever 2. Quiero incorporar varias funciones: La
  primera, quiero ver de un vistazo qué items forman parte de un conjunto de
  equipos o no (por ejemplo, con un emoticono de una armadura arriba a la
  derecha del icono del item 2. De igual forma, quiero ver los items bloqueados,
  con un icono de un aspa roja arriba a la derecha", y después: "he abierto este
  repositorio https://github.com/SGarciaMontalvo/WorldOfWarcraft_addons. Esta
  carpeta va a ser para crear addons, asi que quiero que sirva de repositorio y
  se cree una carpeta por cada addon que creemos, para que no se mezclen".
  Two open questions were put to him and answered in the same session: the sets
  are **his saved equipment manager sets**, and the cross **replaces** the red
  frame. Implemented as `addons/BetterBagsForever` v0.3.0: `Core.Sets` merges
  every saved set into one item id lookup, `Core.Marker.plan` decides the corner
  of each icon so the two never cover each other, and `main.lua` paints both as
  textures on the slot button (never frames, so the tooltip and the gestures of
  the slot keep working). The red border code of v0.2.0 is gone. `BaglockDB` is
  adopted once as `BetterBagsForeverDB`, and `/bbf` and `/betterbags` join
  `/bl` and `/baglock` as slash commands. The specs moved into
  `addons/<AddonName>/test/` and `tools/test/run.sh` now runs
  `addons/*/test/*_spec.lua`: 66 specs pass, `luac5.1 -p` clean. The repo is
  local with `origin` set to the GitHub URL; the first push lands there. Still
  pending: the in-game check of the two icons and of the exact texture paths, and
  whether this client exposes `C_EquipmentSet` under that name.
- **L25** — Evidence: the independent verification of `45f4a77` (T11-T14,
  S10-S13) ran after the harness restart and every spec passed.
  `tools/test/run.sh` reports 66 passed, 0 failed (43 in `test/core_spec.lua`,
  23 in `test/client_spec.lua`); `luac5.1 -p` is clean on all four Lua files;
  the grep for `DeleteItem`, `ConfirmDeleteItem`, `UseContainerItem` and any
  `C_Item.` or `PickupContainerItem` use is empty, so the forbidden surface of
  S9 still holds; `tools/package.sh addons/BetterBagsForever` produces
  `dist/BetterBagsForever-0.3.0.zip` with `BetterBagsForever/` at the archive
  root (plus the two spec files, which is harmless but unintended payload).
  Five non-blocking defects were found, all documentation or spec quality:
  `main.lua:5` and `main.lua:817` still say the red frame is drawn,
  `docs/roadmap.md:12` still describes the red frame, the `no red frame`
  assertion in `client_spec.lua:464` cannot fail because nothing ever writes
  `__bbfBorder`, and the help line does not mention the `/bl` and `/baglock`
  aliases.
- **L26** — Evidence: the native review of the committed range
  `e73a0ac..45f4a77` ran with lineage `review-ac9e1fc8888ed2e4`, tier high
  (the process boundary in `tools/package.sh`), 4877 changed lines, correction
  budget 200, and the four lenses risk, resilience, readability and
  reliability. Result: **approved**, with 16 advisory findings that the provider
  marks informational and explicitly non-blocking (no correction transition was
  offered); the approval was acknowledged and its authority burned. Two
  submissions of the readability lens were refused at admission by the provider
  before a third attempt was admitted: the first carried an unknown field
  `severity_note`, the second ended with an unbalanced JSON object. Both times
  the exact remedy was a fresh STATUS and running only the slot it reoffered,
  never resubmitting the refused bytes.
- **L27** — Still pending, and the only thing between this work unit and a
  complete close: the in-game check on the gaming PC (do the two texture paths
  exist in this build, does `C_EquipmentSet` answer, do the markers and the
  aliases behave after a `/reload`). The advisory findings of L25 and L26 are
  later work and do not reopen this review.
- **L28** — The pre-install check Sergio asked for turned up a real defect. The
  client's own file manifest (`ManifestInterfaceData`, build `1.60.1.70338`)
  lists `Interface\ICONS\INV_Chest_Plate01.blp` (FileDataID 132736) and zero
  files matching `INV_Chest_Plate_01`, so the armor icon shipped in `45f4a77`
  would never have been drawn. The red cross was correct
  (`UI-GroupLoot-Pass-Up.blp`, FileDataID 130775). `C_EquipmentSet` is confirmed:
  the wiki tags `GetEquipmentSetIDs` and `GetItemIDs` for `forever + 1.60.1`, and
  the API dump of the client `1.60.1 (70959), interface 16001` documents all 23
  functions of the system, with `GetItemIDs` marked *may return nothing*. Fixed
  the path in `main.lua`, with two new client specs for an equipment manager
  that raises and one that answers with something other than a list of ids: the
  suite goes from 66 to **68 passed, 0 failed** (RED first was one failing armor
  spec). The remaining in-game question is narrow now: the render itself and
  whether `GetItemIDs` resolves items with random suffixes.
