# WoW: Forever addon API notes

Everything here was verified against the sources listed at the bottom, on the
`1.60.1` client (interface `16001`). It is not a general WoW API guide: it is
what is *different* in Forever, plus the rules that constrain addon code.

## What Forever is

- A permanent home for classic-era play, launched **2026-11-04**, level 1-60,
  set before Molten Core.
- It is **not** a Classic client: it runs the **mainline 12.x UI codebase**,
  so the modern namespaced API is available. Game types `forever` and
  `camelot` (`WOW_PROJECT_CAMELOT` = 18).
- The client `1.60.1` ships in two distributions, both with interface `16001`:
  the main channel (product `wowf`, folder `_forever_`, game types
  `forever`/`camelot`) and the beta distribution (product `wow_classic_beta`,
  folder `_classic_beta_`, game type `camelot-beta`). The same addon build
  works in both. Classic Era (`_classic_era_`, interface `11509`) and Classic
  (`_classic_`, `50504`) are different clients.
- No specializations: `GetSpecialization*` does not exist. Classes are the
  classic ones with talents, not specs.

## TOC file

```text
## Interface: 16001
## Title: Better Bags Forever
## SavedVariables: BetterBagsForeverDB
```

- `## Interface:` must match the client, otherwise the client skips the addon
  as out of date.
- `## AllowLoadGameType: forever` plus `## ExcludeLoadGameType: standard, classic`
  restricts an addon to Forever only. Not needed when the interface number is
  already unique to Forever, and `AllowLoadGameType: forever` would also
  exclude the beta distribution (game type `camelot-beta`). The addons here
  carry no game-type directive on purpose: interface `16001` already covers the
  whole Forever family.
- `_Forever.toc` and `_Camelot.toc` suffixes are accepted; the unsuffixed
  `.toc` is the fallback.
- The `.toc` file name must match the addon folder name.
- Directives: `## Title`, `## Notes`, `## Author`, `## Version`,
  `## SavedVariables`, `## IconTexture`, `## X-Category`.

## API generation

Modern, namespaced. Legacy globals moved: `GetItemInfo` to `C_Item.GetItemInfo`,
`GetSpellInfo` to `C_Spell.GetSpellInfo`, `UnitAura`/`UnitBuff` to
`C_UnitAuras`. `C_Timer`, `C_AddOns`, `C_ChatInfo` and `C_UnitAuras.GetUnitAuras`
all exist. `GetSpecialization*` does not.

## Secret values (the big one)

Introduced in 12.0 and **active in Forever**. While combat restrictions apply,
unit health, power, auras, cooldowns, casts and threat come back as *secret
values*.

What you may do with a secret value:

- store it in a variable or a table field;
- pass it to another function;
- hand it to a whitelisted native API, for example `StatusBar:SetValue(value)`,
  `StatusBar:SetTimerDuration(duration)`.

What you may **not** do:

- compare it, do arithmetic on it, format it (`string.format` on a secret
  number is blocked by the numeric formatter predicate);
- read the fields of a secret struct (aura data structs are fully secret while
  auras are secret);
- store a secret value in SavedVariables (that is an error).

Testing is allowed: `issecretvalue(value)` returns whether a value is secret,
and `canaccessvalue(value)` whether the caller may operate on it. Branching on
the *boolean* result is the sanctioned escape hatch.

Further restrictions:

- `C_UnitAuras` APIs that take an index, slot or instance ID **raise a Lua
  error** while auras are secret. APIs that take a spell id or name still work.
- `C_UnitAuras.GetUnitAuras` returns conditional secret contents: a vector
  whose contents may be secret.
- `UNIT_AURA` delivers a fully secret payload while auras are secret.
- Cooldowns are secret in combat (`SecretWhenCooldownsRestricted`); individual
  spells may be flagged never/always secret.
- Unit identity can be secret in restricted maps; compound unit tokens are
  always secret for comparison.

### Patterns that work

| Need | Pattern |
| --- | --- |
| Health bar | Capture `UnitHealthMax` out of combat, `SetMinMaxValues(0, max)` once, then `bar:SetValue(UnitHealth("player"))` every update. Never compute a percentage. |
| Cooldown bar | `C_DurationUtil.CreateDuration(seconds)` then `StatusBar:SetTimerDuration(duration)`. |
| Colour by value | `C_CurveUtil.CreateCurve()` / `C_CurveUtil.CreateColorCurve()`. |
| Text of a secret value | Do not print it. Show a placeholder, or show the value only when `issecretvalue(value)` is false. |

### Open questions (verify in game)

- Does `StatusBar:SetMinMaxValues` accept a secret maximum?
- Which API exposes remaining charges of an item (Healthstone has charges)?
- Is `UnitHealthMax("player")` secret while in combat, or only for units the
  player does not control?
- What is the item cooldown API in this client, and is it secret in combat?

## Inner Fire in Forever

Inner Fire is **not** the old "+5% crit" buff. In this client it is the TBC
style redesign: a self buff with **no cooldown**, six ranks learned from level
12, that adds armor, carries **20 charges that every hit consumes** and lasts
**10 minutes**.

| Rank | Level | Spell id |
| --- | --- | --- |
| 1 | 12 | 588 |
| 2 | 20 | 589 |
| 3 | 30 | 602 |
| 4 | 40 | 603 |
| 5 | 50 | 10951 |
| 6 | 60 | 10952 |

Because it has no cooldown, an addon cannot watch a timer: the only question
is "is the aura on me right now?". Two independent ways to answer it, both
available in this client:

- `C_UnitAuras.GetUnitAuraBySpellID("player", spellId)` returns the aura.
- `C_UnitAuras.GetAuraDataBySpellName("player", localizedName, "HELPFUL")`
  returns it as well, which covers the case where the aura carries a different
  spell id than the spell that applies it.

Both are guarded by `RequiresNonSecretAura`: while the aura is secret they
return **nothing instead of failing**, which is why the addon treats "no answer
while in combat" as "unknown" and keeps the last known state.

## Items and spells in Forever

- Healthstone is item **5512**, same id as in Classic Era. Ranks are created by
  `Create Healthstone` (spell ids 5699, 11729, 11730, ...) and the resulting
  stones are 5510 (Greater) and friends.
- The warlock spellbook in Forever is close to Classic Era: 54 abilities,
  172 ranks, level 1-60, with 28 changed and 4 new compared to Classic Era.
- There is no `Wild Magic` proc: that is a Retail 11.x warlock mechanic and
  does not exist in Forever.
- Priest spells confirmed in this client: `C_SpellBook.IsSpellKnown(spellID)`
  tells whether the player learned a rank, `C_Spell.GetSpellInfo(id)` returns
  the localized name and the icon id, and `C_Spell.GetSpellTexture(id)` returns
  the icon file id.

## Frame scripts

The client calls a frame script with the **frame first** and the event name
second: `handler(frame, event, ...)`. An `OnEvent` handler written as
`onEvent(event, ...)` reads the frame as if it were the event name, never
matches a branch and leaves the addon loaded but inert. This is not a Forever
quirk, but it is the trap that left the earlier addons loaded and inert until
Better Bags Forever forced the question.

Two traps of the same family, both found while verifying Better Bags Forever:

- A local function used **before** its declaration resolves to a global, not
  to the local that comes later: `refreshSpell` calling `applyIcon` raised
  `attempt to call global 'applyIcon'`. Declare the local before its first
  use.
- The frame of the script arrives as the first argument, so naming that
  parameter `frame` shadows the frame of the addon, and the saved position
  ends up applied to the event frame while the frame of the addon stays
  without anchors in the top left corner.

## Bag items in Forever

The bag surface was the only part of the client still unverified when Better Bags Forever
was written, so this is what the addon relies on and what still has to be
checked in game.

What the API documentation says exists in this client:

- `C_Container.GetContainerItemLink(containerIndex, slotIndex)` returns the
  link of the item in a bag slot. The wiki lists the game type `forever` for
  it, so it is the primary lookup Better Bags Forever uses, with the legacy global
  `GetContainerItemLink` as the fallback.
- `C_Item.DeleteItem(itemGUID)` and `C_Item.ConfirmDeleteItem(itemGUID)` exist
  in `forever`, and both carry restrictions. They are the game's own destroy
  path. Better Bags Forever does not call or override them: the modal goes in front of the
  gesture that starts that path, in the bag button, and not in front of the
  protected call.
- `C_Item.GetItemGUID` and `C_Item.GetItemIDByGUID` exist, so the identity of
  a single item instance is reachable. Better Bags Forever does not use them yet: it locks
  by item id, which already survives moving the item between bags and
  logging in again.

How the bag UI is driven:

- Since 10.0 the bag buttons are driven by the `ContainerFrameItemButtonMixin`
  mixin (`ContainerFrameItemButton_OnModifiedClick` no longer exists as a
  global). The bag comes from `self:GetBagID()` and the slot from
  `self:GetSlotID()`; `self:GetID()` is a frame id, not the slot, and on a
  slot button it is 0. Reading `GetID()` as the slot is the mistake that made
  the first version of Better Bags Forever do nothing at all in the game.
- `StaticPopupDialogs` plus `StaticPopup_Show` is the sanctioned way to put a
  modal in front of an action, and it is what Better Bags Forever uses.

Open questions (verify in game):

- Whether the wrapped handler of a slot button keeps its tooltip, since the
  client rewrites the `OnEnter` script of the button when it repopulates a bag.
- The exact invocation style of the cached handler in this client: the addon
  calls it with the button first, which is how the client calls a frame
  script, and it never captures its own wrapper as the original.
- Whether the modal has to move from the bag button to the popup the client
  shows when an item is destroyed.

## Bag frames and slot buttons

What the game does, and what an addon that touches the bags has to assume:

- **The bag frames and their slot buttons are created lazily.** They do not
  exist at `PLAYER_LOGIN`: the client creates them the first time the player
  opens each bag, and it rewrites the scripts of a button when it repopulates
  a bag. An addon that scans the bags only at login wraps nothing and its
  wrappers are silently replaced on the next update. This was the first of
  the two bugs of v0.1.0, when the addon was still called Baglock: the click
  reached the game, never the addon.
- **The slot is `GetSlotID()` (or the `slotID` field), not `GetID()`.** `GetID()`
  is a frame id and it is 0 on a slot button. Reading it as the slot resolves
  a slot that holds no item, so the addon reads no item link and does nothing
  without any error. That was the second bug.
- **Slot ids are 1-based.** A bag slot is never 0 and never negative, so
  rejecting those candidates is what keeps a frame id from being read as a
  slot.
- **Bag ids are 0 for the backpack, 1 to 4 for the equipped bags and negative
  for the bank.** A bag id may therefore be any integer, and it is chosen by
  the order of the candidates, not by its range.
- **The slot buttons can be nested.** When the bag frames put their buttons in
  a scroll box they are not direct children, so the scan walks children with a
  depth limit instead of looking one level down.
- **`hooksecurefunc` is the way to observe the client without replacing it.**
  It takes a global function name or a mixin table plus the method name:
  `hooksecurefunc("ContainerFrame_Update", fn)` and
  `hooksecurefunc(ContainerFrameItemButtonMixin, "OnLoad", fn)` both leave the
  client's own function in place and are what let Better Bags Forever see a bag that opens
  after login.
- **A hidden rescan is still needed.** The hooks cover the moments the client
  announces; a throttled `OnUpdate` scan is the net for the rest, at 0.5s while
  a bag frame is on screen and at 2s otherwise.

## Equipment sets and the bag markers

Better Bags Forever marks two things on a bag slot: a red cross when the item
is locked, and the armor of the equipment manager when the item belongs to a
set the player saved. Both are textures anchored to the slot button, never
frames, so the tooltip, the click and the drag of the slot keep working.

- The sets come from `C_EquipmentSet.GetEquipmentSetIDs()` and
  `C_EquipmentSet.GetItemIDs(setID)`, both read inside `pcall`. The addon never
  creates, edits or equips a set: it only reads what the player saved.
- The item ids are cached in one lookup and rebuilt when the client fires
  `EQUIPMENT_SETS_CHANGED`, so a repaint of the bags never walks the sets again.
- When the client does not expose `C_EquipmentSet`, the armor marker simply
  never appears and the rest of the addon works as before.
- The two icons ship with the client: `Interface\Icons\INV_Chest_Plate01` for
  the armor (FileDataID 132736) and `Interface\Buttons\UI-GroupLoot-Pass-Up`
  for the red cross (FileDataID 130775). The marker is one `CreateTexture` per
  slot and adds no frame to the bag.
- Both paths were checked against the file manifest the client itself ships
  (`ManifestInterfaceData`, build `1.60.1.70338`) before the addon was ever
  installed, and the check paid for itself: the older spelling of the armor
  icon, `INV_Chest_Plate_01` (with an underscore before the number), **does not
  exist** in this client. The manifest lists `INV_Chest_Plate01` and zero files
  matching `INV_Chest_Plate_01`, so the first build of v0.3.0 would have drawn
  no armor at all. Path resolution in the client is case insensitive, but it
  never forgives an extra separator.

Open questions (verify in game):

- Whether `GetItemIDs` returns the item ids of the items of a set that carry a
  random suffix. The function is also documented as *may return nothing*, which
  the addon already treats as "no items in this set".
- That the two textures render as intended over a real bag slot.

## The client's own chrome, for anything that must look native

A window that has to sit in the client's art should borrow the textures and the
font objects the client already ships, never a flat panel and never a hardcoded
font path. All of these were checked against the file manifest of build
`1.60.1.70338` (`ManifestInterfaceData`) before being used:

| Texture | FileDataID | What it is |
| --- | --- | --- |
| `Interface\DialogFrame\UI-DialogBox-Gold-Background` | in the manifest | the body of a gold dialog |
| `Interface\DialogFrame\UI-DialogBox-Gold-Border` | in the manifest | the gilded edge, meant for `edgeFile` with `edgeSize = 32` |
| `Interface\DialogFrame\UI-DialogBox-Gold-Header` | in the manifest | the title plate |
| `Interface\DialogFrame\UI-DialogBox-Gold-Dragon` | in the manifest | the dragon ornament of the header |
| `Interface\DialogFrame\UI-DialogBox-Divider` | in the manifest | the hairline under the title |
| `Interface\QUESTFRAME\UI-Quest-TopLeft` (and the other three corners) | in the manifest | the parchment of the quest log |

Rules that hold for any window built this way:

- The frame is `CreateFrame("Frame", name, UIParent, "BackdropTemplate")` and
the chrome arrives through `SetBackdrop`, which is what the client's own XML
does. Without the `BackdropTemplate` mixin, `SetBackdrop` does not exist.
- Typography comes from the font objects (`GameFontNormalLarge`, `GameFontNormal`,
`GameFontHighlight`, `GameFontHighlightSmall`, `GameFontDisableSmall`), so the
guide follows the player's locale and UI scale. A path such as
`Fonts\FRIZQT__.TTF` does not appear in `ManifestInterfaceData`, so it cannot be
verified the way textures are and should not be hardcoded.
- A filled rectangle can be a texture with `SetTexture(1, 1, 1, alpha)`; no
separate colour texture file is needed.

## Sources

- <https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes>
- <https://warcraft.wiki.gg/wiki/It's_Secret>
- <https://warcraft.wiki.gg/wiki/TOC_format>
- <https://warcraft.wiki.gg/wiki/API:C_EquipmentSet.GetEquipmentSetIDs>
- <https://warcraft.wiki.gg/wiki/API:C_EquipmentSet.GetItemIDs>
- <https://wago.tools/db2/ManifestInterfaceData/csv?build=1.60.1.70338>
- <https://warcraft.wiki.gg/wiki/Public_client_builds>
- <https://www.wowhead.com/forever/spell=5720/healthstone>
- <https://www.wowhead.com/forever/spell=5699/create-healthstone>
- <https://warcraft.wiki.gg/wiki/API:C_Container.GetContainerItemLink>
- <https://warcraft.wiki.gg/wiki/API:C_Item.DeleteItem>
- <https://warcraft.wiki.gg/wiki/API:C_Item.ConfirmDeleteItem>
- <https://warcraft.wiki.gg/wiki/Blizzard_Menu_implementation_guide>
