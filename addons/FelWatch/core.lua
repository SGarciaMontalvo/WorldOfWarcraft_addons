-- FelWatch core.
--
-- Every piece of logic that does not need the WoW client lives here, so it can
-- be exercised with a plain Lua 5.1 interpreter (the dialect the game embeds).
-- Nothing in this file may touch a WoW global, except the optional
-- `issecretvalue` probe, which is looked up defensively.

local Core = {}

--- Formatting -------------------------------------------------------------

local function floor(value)
  return math.floor(value)
end

--- Formats a duration as a compact "1h 01m 01s" style string.
-- @param seconds number|nil
-- @return string
function Core.formatDuration(seconds)
  local total = tonumber(seconds) or 0
  if total < 0 then
    total = 0
  end
  total = floor(total)

  local hours = floor(total / 3600)
  local minutes = floor((total % 3600) / 60)
  local secs = total % 60

  if hours > 0 then
    if secs > 0 then
      return string.format("%dh %02dm %02ds", hours, minutes, secs)
    end
    return string.format("%dh %02dm", hours, minutes)
  end

  if minutes > 0 then
    if secs > 0 then
      return string.format("%dm %02ds", minutes, secs)
    end
    return string.format("%dm", minutes)
  end

  return string.format("%ds", secs)
end

--- Formats an integer with a thousands separator.
-- @param value number|nil
-- @param separator string|nil defaults to ","
-- @return string
function Core.formatNumber(value, separator)
  local number = tonumber(value) or 0
  local rounded = floor(number + 0.5)
  local sign = ""
  if rounded < 0 then
    sign = "-"
    rounded = -rounded
  end

  local groupSeparator = separator or ","
  local digits = tostring(rounded)
  local grouped = digits:reverse():gsub("(%d%d%d)", "%1" .. groupSeparator):reverse()
  return sign .. grouped
end

--- Formats a percentage with one decimal, clamped to 0..100.
-- @param value number|nil
-- @return string
function Core.formatPercent(value)
  local number = tonumber(value) or 0
  if number < 0 then
    number = 0
  elseif number > 100 then
    number = 100
  end
  return string.format("%.1f%%", number)
end

--- Percentage of the current level that has been earned.
-- @param current number|nil
-- @param maximum number|nil
-- @return number
function Core.xpPercent(current, maximum)
  local xp = tonumber(current) or 0
  local max = tonumber(maximum) or 0
  if max <= 0 or xp <= 0 then
    return 0
  end
  return (xp / max) * 100
end

--- Secret value helpers.
--
-- Since patch 12.0 (and therefore in WoW: Forever) some unit data is returned
-- as a "secret value" while combat restrictions apply. A secret value can be
-- stored and handed over to a whitelisted native API such as
-- `StatusBar:SetValue`, but it cannot be compared or formatted. These helpers
-- let the rest of the addon branch on the *boolean* result of
-- `issecretvalue`, which is always allowed.
Core.Secret = {}

--- @param value any
-- @return boolean
function Core.Secret.isSecret(value)
  local checker = rawget(_G, "issecretvalue")
  if type(checker) ~= "function" then
    return false
  end
  local ok, result = pcall(checker, value)
  if not ok then
    return false
  end
  return result == true
end

--- Returns the value when it is safe to use, the fallback when it is secret.
-- @param value any
-- @param fallback any
-- @return any
function Core.Secret.text(value, fallback)
  if Core.Secret.isSecret(value) then
    return fallback
  end
  return value
end

--- Tracked item registry --------------------------------------------------

---@class FelWatchItem
---@field id number
---@field label string

---@class FelWatchItemRegistry
---@field items table<number, FelWatchItem>

Core.ItemRegistry = {}
Core.ItemRegistry.__index = Core.ItemRegistry

local MAX_LABEL_LENGTH = 40

--- @return FelWatchItemRegistry
function Core.ItemRegistry.new()
  return setmetatable({ items = {} }, Core.ItemRegistry)
end

--- Normalises a user supplied label: single line, trimmed, length capped.
-- @param label any
-- @return string
function Core.ItemRegistry:sanitizeLabel(label)
  local text = tostring(label or "")
  text = text:gsub("[\r\n\t]", " ")
  text = text:gsub("%s+", " ")
  text = text:gsub("^%s+", "")
  text = text:gsub("%s+$", "")
  if #text > MAX_LABEL_LENGTH then
    text = text:sub(1, MAX_LABEL_LENGTH)
  end
  return text
end

--- Registers an item id.
-- @param id number|string
-- @param label string
-- @return boolean added
function Core.ItemRegistry:add(id, label)
  local itemId = tonumber(id)
  if type(itemId) ~= "number" or itemId % 1 ~= 0 or itemId <= 0 then
    return false
  end
  if self.items[itemId] ~= nil then
    return false
  end
  self.items[itemId] = { id = itemId, label = self:sanitizeLabel(label) }
  return true
end

--- Removes an item id.
-- @param id number|string
-- @return boolean removed
function Core.ItemRegistry:remove(id)
  local itemId = tonumber(id)
  if type(itemId) ~= "number" then
    return false
  end
  if self.items[itemId] == nil then
    return false
  end
  self.items[itemId] = nil
  return true
end

--- @param id number|string
-- @return boolean
function Core.ItemRegistry:has(id)
  local itemId = tonumber(id)
  if type(itemId) ~= "number" then
    return false
  end
  return self.items[itemId] ~= nil
end

--- All tracked items, sorted by id.
-- @return table
function Core.ItemRegistry:list()
  local entries = {}
  for _, entry in pairs(self.items) do
    entries[#entries + 1] = entry
  end
  table.sort(entries, function(left, right)
    return left.id < right.id
  end)
  return entries
end

--- Session state ----------------------------------------------------------

---@class FelWatchSession
---@field start number
---@field deathCount number

Core.Session = {}
Core.Session.__index = Core.Session

--- @param startTime number
-- @return FelWatchSession
function Core.Session.new(startTime)
  return setmetatable({
    start = tonumber(startTime) or 0,
    deathCount = 0,
  }, Core.Session)
end

--- Seconds since the session started, never negative.
-- @param now number
-- @return number
function Core.Session:elapsed(now)
  local current = tonumber(now) or 0
  local elapsed = current - self.start
  if elapsed < 0 then
    return 0
  end
  return elapsed
end

function Core.Session:recordDeath()
  self.deathCount = self.deathCount + 1
end

--- @return number
function Core.Session:deaths()
  return self.deathCount
end

--- @param now number
function Core.Session:reset(now)
  self.start = tonumber(now) or self.start
  self.deathCount = 0
end

--- Locale -----------------------------------------------------------------

Core.locale = {}

--- Picks the closest supported language for a client locale tag.
-- @param locale string|nil e.g. "esES"
-- @return string "en" or "es"
function Core.locale.pick(locale)
  local tag = tostring(locale or "")
  local language = tag:match("^([%a][%a]?)")
  if language == "es" then
    return "es"
  end
  return "en"
end

--- User facing strings ----------------------------------------------------

local STRINGS = {
  en = {
    title = "FelWatch",
    session = "Session",
    deaths = "Deaths",
    level = "Level",
    xp = "XP",
    health = "Health",
    mana = "Mana",
    zone = "Zone",
    tracked = "Tracked",
    usage = "Usage",
    locked = "locked",
    unlocked = "movable",
    hidden = "hidden",
    help = "/fw | lock | unlock | reset | add <itemId> [name] | rm <itemId> | list",
    added = "Added",
    removed = "Removed",
    notTracked = "Not tracked",
    invalidId = "Invalid item id",
    noItems = "No items tracked",
  },
  es = {
    title = "FelWatch",
    session = "Sesión",
    deaths = "Muertes",
    level = "Nivel",
    xp = "EXP",
    health = "Vida",
    mana = "Maná",
    zone = "Zona",
    tracked = "Objetos",
    usage = "Uso",
    locked = "fijado",
    unlocked = "movible",
    hidden = "oculto",
    help = "/fw | lock | unlock | reset | add <idItem> [nombre] | rm <idItem> | list",
    added = "Añadido",
    removed = "Eliminado",
    notTracked = "No está en la lista",
    invalidId = "Id de objeto inválido",
    noItems = "Sin objetos seguidos",
  },
}

--- @param language string
-- @return table
function Core.strings(language)
  return STRINGS[language] or STRINGS.en
end

_G.FelWatchCore = Core

return Core
