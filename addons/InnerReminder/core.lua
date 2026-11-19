-- InnerReminder core.
--
-- Inner Fire in WoW: Forever has no cooldown: it is a self buff with 20 charges
-- that every hit consumes and a 10 minute duration. So the addon never has to
-- watch a timer, only the presence of the aura.
--
-- Everything that does not need the WoW client lives here, so it can be
-- exercised with a plain Lua 5.1 interpreter.

local Core = {}

--- Secret value helpers ----------------------------------------------------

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

--- @param value any
-- @param fallback any
-- @return any
function Core.Secret.text(value, fallback)
  if Core.Secret.isSecret(value) then
    return fallback
  end
  return value
end

--- Reminder ----------------------------------------------------------------

Core.Reminder = {}

Core.Reminder.MODES = {
  HIDDEN = "hidden",
  ACTIVE = "active",
  MISSING = "missing",
  UNKNOWN = "unknown",
}

--- Decides how the reminder should look for the given state.
--
--- @param state table
---   known: boolean, whether the player knows the spell
---   buffActive: boolean|nil, nil when the state cannot be read
--- @return table with the fields mode, visible and nag
function Core.Reminder.decide(state)
  state = state or {}

  if not state.known then
    return { mode = Core.Reminder.MODES.HIDDEN, visible = false, nag = false }
  end

  if state.buffActive == nil then
    return { mode = Core.Reminder.MODES.UNKNOWN, visible = true, nag = false }
  end

  if state.buffActive then
    return { mode = Core.Reminder.MODES.ACTIVE, visible = true, nag = false }
  end

  return { mode = Core.Reminder.MODES.MISSING, visible = true, nag = true }
end

--- Renders the charges left on the buff.
-- @param charges number|nil
-- @param maximum number|nil
-- @return string|nil
function Core.Reminder.formatCharges(charges, maximum)
  local current = tonumber(charges)
  local total = tonumber(maximum)
  if not current or not total or total <= 0 then
    return nil
  end
  return string.format("%d/%d", math.floor(current), math.floor(total))
end

--- Renders the time left on the buff.
-- @param seconds number|nil
-- @return string|nil
function Core.Reminder.formatRemaining(seconds)
  local total = tonumber(seconds)
  if not total then
    return nil
  end
  if total < 0 then
    total = 0
  end
  total = math.floor(total)

  local minutes = math.floor(total / 60)
  local secs = total % 60

  if minutes > 0 then
    if secs > 0 then
      return string.format("%dm %02ds", minutes, secs)
    end
    return string.format("%dm", minutes)
  end

  return string.format("%ds", secs)
end

--- Whether the reminder should make noise about a missing buff.
--
--- It only speaks when the buff has just gone missing, never while it keeps
--- being missing, and never twice inside the minimum interval.
--
--- @param previousMode string|nil
--- @param newMode string
--- @param now number
--- @param lastNotifiedAt number|nil
--- @param minInterval number
-- @return boolean
function Core.Reminder.shouldNotify(previousMode, newMode, now, lastNotifiedAt, minInterval)
  if newMode ~= Core.Reminder.MODES.MISSING then
    return false
  end
  if previousMode == Core.Reminder.MODES.MISSING then
    return false
  end
  if lastNotifiedAt and minInterval and (now - lastNotifiedAt) < minInterval then
    return false
  end
  return true
end

--- Locale ------------------------------------------------------------------

Core.locale = {}

--- @param locale string|nil
-- @return string "en" or "es"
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
    missing = "Cast Inner Fire!",
    active = "Active",
    unknown = "Inner Fire?",
    hidden = "hidden",
    shown = "shown",
    soundOn = "sound on",
    soundOff = "sound off",
    help = "/ir | sound | reset | help",
  },
  es = {
    missing = "¡Fuego Interno!",
    active = "Activo",
    unknown = "¿Fuego Interno?",
    hidden = "oculto",
    shown = "visible",
    soundOn = "sonido activado",
    soundOff = "sonido desactivado",
    help = "/ir | sound | reset | help",
  },
}

--- @param language string
-- @return table
function Core.strings(language)
  return STRINGS[language] or STRINGS.en
end

_G.InnerReminderCore = Core

return Core
