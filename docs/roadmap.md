# Roadmap: candidate addons

Ranked for a warlock levelling a fresh character on a Forever realm. The API
risk column is the honest part: on this client, combat data is *secret* while
combat restrictions apply, so anything that reads auras, health or cooldowns
needs the patterns in `api-notes.md`.

## 1. Consumable tracker (Healthstone, food, water)

Value: high. Healthstones have charges and a cooldown, and running out mid-pull
is the classic warlock death.

Blocked on: the API that exposes remaining item charges, and whether item
cooldowns are secret in combat.

Effort: small once the two unknowns are settled.

## 2. Target DoT uptime tracker

Value: high for damage oriented play, shows Shadow Bolt, Agony and Corruption
uptime on the current target.

Blocked on: `C_UnitAuras` by-index APIs raise a Lua error while auras are
secret, so a naive implementation breaks in combat. The 12.1 AuraContainer
framework is the sanctioned way to display auras; it has to be studied before
this addon is worth writing.

Effort: medium, and the risky one to get wrong.

## 3. Pet and demon tracker

Value: medium. Pet health, duration of the demon, and warnings when it expires.

Blocked on: pet health is unit data, so it is secret in combat. A bar fed with
`StatusBar:SetValue` would work; a numeric readout would not.

Effort: small, once the secret pattern is reused from FelWatch.

## 4. Quest and objective tracker

Value: medium, and completely safe: quest data is not part of the restricted
set.

Blocked on: nothing.

Effort: small.

## 5. Session statistics

Value: low to medium. Deaths, experience per hour, time in combat. The session
part already exists in FelWatch.

Blocked on: experience per hour needs a timer and a safe source of experience.

Effort: small.

## 6. Target frame

Value: medium. A minimal name, level and health frame for the current target.

Blocked on: same secret rules as the uptime tracker, but only for the health
bar; name and level are usually safe.

Effort: small.

## Order of work

Do 1 and 3 next: they reuse the patterns already proven in FelWatch. Leave 2
until the AuraContainer path is understood, because it is the one that can
break a live session with a Lua error.
