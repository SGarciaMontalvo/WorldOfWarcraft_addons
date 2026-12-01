-- Better Bags Forever core.
--
-- Better Bags Forever protects items in the bags: the player marks an item as
-- locked and the addon puts a confirmation modal in front of the destructive
-- actions on it, selling it at a vendor or throwing it away.
--
-- The locks are kept per item id, so a lock survives moving the item between
-- bags, changing the bag size and logging in again. Locking one Healthstone
-- locks every Healthstone the character carries, which is the safe side of
-- the trade off: an item that is never sold by accident is worth more than
-- the ability to lock a single copy.
--
-- Everything that does not need the WoW client lives here, so it can be
-- exercised with a plain Lua 5.1 interpreter.

local Core = {}

--- Lock registry -----------------------------------------------------------

Core.Lock = {}

--- @param locks table|nil
--- @param itemId number|nil
--- @return boolean
function Core.Lock.isLocked(locks, itemId)
  if type(locks) ~= "table" then
    return false
  end
  local id = tonumber(itemId)
  if not id then
    return false
  end
  return locks[id] == true
end

--- @param locks table|nil
--- @param itemId number|nil
--- @param locked boolean
--- @return boolean the resulting state of the item
function Core.Lock.setLocked(locks, itemId, locked)
  local id = tonumber(itemId)
  if not id or type(locks) ~= "table" then
    return false
  end
  if locked then
    locks[id] = true
  else
    locks[id] = nil
  end
  return locked == true
end

--- @param locks table|nil
--- @param itemId number|nil
--- @return boolean the resulting state of the item
function Core.Lock.toggle(locks, itemId)
  local id = tonumber(itemId)
  if not id then
    return false
  end
  local nextState = not Core.Lock.isLocked(locks, id)
  Core.Lock.setLocked(locks, id, nextState)
  return nextState
end

--- @param locks table|nil
--- @return number
function Core.Lock.count(locks)
  if type(locks) ~= "table" then
    return 0
  end
  local total = 0
  for _ in pairs(locks) do
    total = total + 1
  end
  return total
end

--- @param locks table|nil
--- @return table array of item ids, ascending
function Core.Lock.list(locks)
  local ids = {}
  if type(locks) ~= "table" then
    return ids
  end
  for id in pairs(locks) do
    local number = tonumber(id)
    if number then
      ids[#ids + 1] = number
    end
  end
  table.sort(ids)
  return ids
end

--- Item links --------------------------------------------------------------

Core.Link = {}

--- Reads the item id out of a container item link.
--
--- @param link string|nil
--- @return number|nil
function Core.Link.parseItemId(link)
  if type(link) ~= "string" then
    return nil
  end
  local id = link:match("item:(%d+)")
  return tonumber(id)
end

--- Reads the item name out of a container item link.
--
--- @param link string|nil
--- @return string|nil
function Core.Link.parseItemName(link)
  if type(link) ~= "string" then
    return nil
  end
  local name = link:match("%[([^%]]*)%]")
  if name and name ~= "" then
    return name
  end
  return nil
end

--- Bag and slot ids ---------------------------------------------------------

Core.Slot = {}

--- @param value any
--- @return number|nil the value as an integer, nil when it is not one
local function asInteger(value)
  local number = tonumber(value)
  if not number or number ~= math.floor(number) then
    return nil
  end
  return number
end

--- Picks the bag id out of the candidates, in the order they are given.
---
--- The backpack is bag 0, the equipped bags are 1 to 4 and the bank bags are
--- negative, so any integer is a candidate: the bag id is chosen for its
--- position in the list, never for its range.
---
--- @param ... any
--- @return number|nil
function Core.Slot.pickBag(...)
  for index = 1, select("#", ...) do
    local number = asInteger((select(index, ...)))
    if number then
      return number
    end
  end
  return nil
end

--- Picks the slot id out of the candidates, in the order they are given.
---
--- Bag slots are 1-based, so zero and the negative numbers are never a slot.
--- That is what keeps the frame id of a slot button from being read as its
--- slot, which is the trap the client sets for this addon: the button exposes
--- the slot through GetSlotID, while GetID returns a frame id.
---
--- @param ... any
--- @return number|nil
function Core.Slot.pickSlot(...)
  for index = 1, select("#", ...) do
    local number = asInteger((select(index, ...)))
    if number and number >= 1 then
      return number
    end
  end
  return nil
end

--- Equipment sets ----------------------------------------------------------

Core.Sets = {}

--- Records the item ids of one saved equipment set.
---
--- The client hands the item ids of a set as a plain array, so anything that
--- is not a positive integer is not an item and is dropped here instead of
--- reaching the lookup the bag slots query on every repaint.
---
--- @param registry table|nil
--- @param itemIds table|nil array of item ids
--- @return table the registry
function Core.Sets.add(registry, itemIds)
  local sets = registry or {}
  if type(itemIds) ~= "table" then
    return sets
  end
  for _, value in ipairs(itemIds) do
    local id = tonumber(value)
    if id and id > 0 then
      sets[id] = true
    end
  end
  return sets
end

--- Merges every saved equipment set into one item id lookup.
---
--- @param lists table|nil array of arrays of item ids, one per set
--- @return table registry
function Core.Sets.build(lists)
  local sets = {}
  if type(lists) ~= "table" then
    return sets
  end
  for _, itemIds in ipairs(lists) do
    Core.Sets.add(sets, itemIds)
  end
  return sets
end

--- @param registry table|nil
--- @param itemId number|nil
--- @return boolean
function Core.Sets.isIn(registry, itemId)
  if type(registry) ~= "table" then
    return false
  end
  local id = tonumber(itemId)
  if not id then
    return false
  end
  return registry[id] == true
end

--- @param registry table|nil
--- @return number
function Core.Sets.count(registry)
  if type(registry) ~= "table" then
    return 0
  end
  local total = 0
  for _ in pairs(registry) do
    total = total + 1
  end
  return total
end

--- Markers -----------------------------------------------------------------

Core.Marker = {}

Core.Marker.CORNERS = {
  TOPRIGHT = "TOPRIGHT",
  TOPLEFT = "TOPLEFT",
}

--- Decides where each marker of a bag slot goes.
---
--- A locked item shows the red cross on the top right corner, and the cross
--- replaces the four red borders of the old version instead of adding to
--- them. An item that belongs to a saved equipment set shows the armor in the
--- same corner, so when the item is both the armor moves to the top left:
--- that keeps the two signals visible at the same time without stacking one
--- on top of the other.
---
--- @param inSet boolean|nil
--- @param locked boolean|nil
--- @return table plan with the fields set, locked and setCorner
function Core.Marker.plan(inSet, locked)
  local isSet = inSet == true
  local isLocked = locked == true
  local corner = Core.Marker.CORNERS.TOPRIGHT
  if isSet and isLocked then
    corner = Core.Marker.CORNERS.TOPLEFT
  end
  return { set = isSet, locked = isLocked, setCorner = corner }
end

--- Action decisions --------------------------------------------------------

Core.Action = {}

Core.Action.ACTIONS = {
  TOGGLE = "toggle",
  PROMPT = "prompt",
  ALLOW = "allow",
}

Core.Action.GESTURES = {
  CLICK = "click",
  DRAG = "drag",
}

--- Decides what the addon does with a click or a drag on a bag item.
--
--- The shortcut modifier toggles the lock of the item. Everything else is
--- allowed, unless the item is locked and the gesture can destroy it: the right
--- click, which sells the item at a vendor and opens the item menu where it
--- can be destroyed, or the drag, which throws the item on the ground.
--
--- @param context table|nil
---   gesture: string, "click" or "drag"
---   locked: boolean
---   modifier: boolean, the lock shortcut modifier is held
---   button: string|nil, the mouse button of a click
--- @return table with the fields action and reason
function Core.Action.decide(context)
  context = context or {}

  local locked = context.locked == true
  local gesture = context.gesture or Core.Action.GESTURES.CLICK

  if context.modifier == true and gesture == Core.Action.GESTURES.CLICK then
    return { action = Core.Action.ACTIONS.TOGGLE, reason = "shortcut" }
  end

  if locked then
    if gesture == Core.Action.GESTURES.DRAG then
      return { action = Core.Action.ACTIONS.PROMPT, reason = "drag" }
    end
    if context.button == "RightButton" then
      return { action = Core.Action.ACTIONS.PROMPT, reason = "right-click" }
    end
  end

  return { action = Core.Action.ACTIONS.ALLOW, reason = "not-protected" }
end

--- Locale ------------------------------------------------------------------

Core.locale = {}

--- @param locale string|nil
--- @return string "en" or "es"
function Core.locale.pick(locale)
  local tag = tostring(locale or "")
  local language = tag:match("^([%a][%a]?)")
  if language == "es" then
    return "es"
  end
  return "en"
end

--- User facing strings -----------------------------------------------------

local STRINGS = {
  en = {
    prompt = "The item is locked. Are you sure you want to continue with this action?",
    locked = "locked",
    unlocked = "unlocked",
    protected = "protected",
    none = "no locked items",
    cleared = "locks cleared",
    list = "locked items:",
    help = "/bbf | list | clear | scan | debug | help",
    hint = "Alt+click an item in your bags to lock or unlock it.",
    unknown = "unknown item",
    scanned = "bags rescanned, slot buttons:",
    noConfirm = "no confirmation dialog available, the action was cancelled",
  },
  es = {
    prompt = "El objeto está bloqueado, seguro que quieres seguir con esta acción?",
    locked = "bloqueado",
    unlocked = "desbloqueado",
    protected = "protegido",
    none = "no hay objetos bloqueados",
    cleared = "bloqueos borrados",
    list = "objetos bloqueados:",
    help = "/bbf | list | clear | scan | debug | help",
    hint = "Alt+clic en un objeto de la bolsa para bloquearlo o desbloquearlo.",
    unknown = "objeto desconocido",
    scanned = "bolsas reexploradas, botones de ranura:",
    noConfirm = "no se pudo mostrar la confirmación, acción cancelada",
  },
}

--- @param language string
--- @return table
function Core.strings(language)
  return STRINGS[language] or STRINGS.en
end

_G.BetterBagsForeverCore = Core

return Core
