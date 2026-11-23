# Roadmap: candidate addons

Ranked for a priest levelling a fresh character on a Forever realm, with the
warlock list kept for later. The API risk column is the honest part: on this
client, combat data is *secret* while combat restrictions apply, so anything
that reads auras, health or cooldowns needs the patterns in `api-notes.md`.

## Done

- **Inner Fire reminder** (`addons/InnerReminder`). The buff has no cooldown and
  is eaten by hits, so the addon watches the aura and shows the charges left.
  The core is reusable for any "buff you always forget" spell.

- **Bag lock** (`addons/Baglock`). Locks the items in the bags by item id, so
  the lock survives moving the item and logging in again. A locked item gets a
  red frame, and a right click or a drag on it asks for confirmation in a
  modal before it can be sold or thrown on the ground.

## Next for a priest

1. **Shadow DoT uptime tracker.** Shows Mind Flay and Shadow Word: Pain uptime
   on the current target.

   Blocked on: the same wall as every combat tracker. `C_UnitAuras` by index
   raises a Lua error while auras are secret, so this needs the 12.1
   AuraContainer framework to be understood first.

   Effort: medium, and the risky one to get wrong.

2. **Power Word: Fortitude tracker.** Same shape as Inner Fire: a buff with no
   cooldown that damage consumes, and one that is easy to forget before a pull.
   The reminder core only needs the spell ids.

   Blocked on: nothing beyond knowing the spell ids.

   Effort: very small. This is the best next move.

3. **Shadowfiend and Mind Flay cooldown tracker.**

   Blocked on: cooldowns are secret in combat, but they are readable out of
   combat, which is exactly where a pre-pull reminder matters.

   Effort: small.

4. **Shadowfiend / pet tracker.** Duration of the pet, warnings when it
   expires, and its health.

   Blocked on: pet health is unit data, so it is secret in combat. A bar fed
   with `StatusBar:SetValue` works; a numeric readout does not.

   Effort: small.

5. **Quest and objective tracker.**

   Blocked on: nothing, quest data is not part of the restricted set.

   Effort: small.

## If you ever go back to a warlock

1. **Consumable tracker (Healthstone, food, water).** Value: high, but the API
   that exposes remaining item charges is still unconfirmed.
2. **Target DoT uptime tracker.** Same secret wall as the shadow DoT tracker.
3. **Pet and demon tracker.** Pet health is secret in combat.

## Order of work

Do 2 and 3 next: they reuse the patterns already proven in InnerReminder. Leave
the DoT trackers until the AuraContainer path is understood, because they are
the ones that can break a live session with a Lua error.
