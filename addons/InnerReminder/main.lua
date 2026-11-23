-- InnerReminder: the WoW client side.
--
-- Inner Fire in WoW: Forever is a self buff with no cooldown: six ranks from
-- level 12, it adds armor, it carries 20 charges that every hit consumes and it
-- lasts 10 minutes. There is no timer to watch, so the only question is
-- "is the buff on me right now?".
--
-- Reading that is where the 12.0 secret value rules come in: while combat
-- restrictions apply the player auras are secret and
-- C_UnitAuras.GetUnitAuraBySpellID returns nothing instead of failing. The
-- addon therefore treats "no answer while in combat" as "unknown" and keeps the
-- last known state instead of nagging about a buff it cannot see.

---@diagnostic disable: undefined-global

local Core = InnerReminderCore

local ADDON_NAME = "InnerReminder"
local NOTIFY_INTERVAL = 10
local FALLBACK_ICON = "Interface\\Icons\\Spell_Holy_InnerFire"

-- The six ranks of Inner Fire in this client. Only the rank the player
-- actually knows matters at runtime; the list is only used to find it.
local INNER_FIRE_RANKS = { 588, 589, 602, 603, 10951, 10952 }

local db
local strings
local frame
local eventFrame
local icon
local border
local label
local pulse
local learnedRankId
local learnedRankName
local previousMode = "hidden"
local lastNotifiedAt = nil
local ticker

-- applyIcon is defined below refreshSpell, which calls it, so it is declared
-- here: otherwise the call finds a global and raises an error.
local applyIcon

--- Helpers -----------------------------------------------------------------

local function now()
  if type(GetTime) == "function" then
    return GetTime()
  end
  return os.time()
end

local function printMessage(message)
  local chat = rawget(_G, "DEFAULT_CHAT_FRAME")
  if chat and type(chat.AddMessage) == "function" then
    chat:AddMessage("|cff66ccffInnerReminder|r: " .. message)
  elseif type(print) == "function" then
    print("InnerReminder: " .. message)
  end
end

--- Spell book ---------------------------------------------------------------

local function isSpellKnown(spellId)
  if C_SpellBook and type(C_SpellBook.IsSpellKnown) == "function" then
    local ok, known = pcall(C_SpellBook.IsSpellKnown, spellId)
    if ok then
      return known == true
    end
  end
  if type(IsSpellKnown) == "function" then
    local ok, known = pcall(IsSpellKnown, spellId)
    if ok then
      return known == true
    end
  end
  return false
end

local function spellInfo(spellId)
  if C_Spell and type(C_Spell.GetSpellInfo) == "function" then
    local ok, info = pcall(C_Spell.GetSpellInfo, spellId)
    if ok then
      return info
    end
  end
  return nil
end

--- Finds the rank of Inner Fire the player knows and its localized name.
local function refreshSpell()
  learnedRankId = nil
  learnedRankName = nil

  for _, spellId in ipairs(INNER_FIRE_RANKS) do
    local info = spellInfo(spellId)
    if info and isSpellKnown(spellId) then
      learnedRankId = spellId
      learnedRankName = info.name
    end
  end

  applyIcon()
end

--- Aura reading -------------------------------------------------------------

--- Reads a numeric field of an aura, refusing secret values.
local function auraNumber(aura, field)
  if type(aura) ~= "table" then
    return nil
  end
  local ok, value = pcall(function()
    return aura[field]
  end)
  if not ok or type(value) ~= "number" then
    return nil
  end
  if Core.Secret.isSecret(value) then
    return nil
  end
  return value
end

--- @return table|false|nil aura table when the buff is up, false when it is
--- not, nil when the state cannot be read.
local function readBuff()
  if type(InCombatLockdown) == "function" and InCombatLockdown() then
    return nil
  end

  if learnedRankId and C_UnitAuras and type(C_UnitAuras.GetUnitAuraBySpellID) == "function" then
    local ok, aura = pcall(C_UnitAuras.GetUnitAuraBySpellID, "player", learnedRankId)
    if ok and aura then
      return aura
    end
  end

  -- The aura may carry a different spell id than the spell that applies it, so
  -- the localized name is the second, independent way to find it.
  if learnedRankName and C_UnitAuras and type(C_UnitAuras.GetAuraDataBySpellName) == "function" then
    local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", learnedRankName, "HELPFUL")
    if ok and aura then
      return aura
    end
  end

  return false
end

--- Widgets -----------------------------------------------------------------

applyIcon = function()
  if not icon then
    return
  end

  local texture = nil
  if learnedRankId and C_Spell and type(C_Spell.GetSpellTexture) == "function" then
    local ok, iconID = pcall(C_Spell.GetSpellTexture, learnedRankId)
    if ok and type(iconID) == "number" then
      texture = iconID
    end
  end
  if not texture and learnedRankId and type(GetSpellTexture) == "function" then
    local ok, path = pcall(GetSpellTexture, learnedRankId)
    if ok and type(path) == "string" then
      texture = path
    end
  end

  if texture then
    pcall(icon.SetTexture, icon, texture)
  end
  if not icon:GetTexture() then
    pcall(icon.SetTexture, icon, FALLBACK_ICON)
  end
end

local function buildFrame()
  local created
  local ok, result = pcall(CreateFrame, "Frame", "InnerReminderFrame", UIParent, "BackdropTemplate")
  if ok and result then
    created = result
  else
    created = CreateFrame("Frame", "InnerReminderFrame", UIParent)
  end
  frame = created

  frame:SetSize(44, 62)
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self)
    if db and db.locked then
      return
    end
    self:StartMoving()
  end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relativePoint, x, y = self:GetPoint()
    db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
  end)

  border = frame:CreateTexture(nil, "BACKGROUND")
  border:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  border:SetColorTexture(0.55, 0.12, 0.12)

  icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
  icon:SetSize(40, 40)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  label:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -4)
  label:SetJustifyH("CENTER")
  label:SetWidth(40)

  pulse = border:CreateAnimationGroup()
  pulse:SetLooping("REPEAT")
  pulse:Fade("ALPHA", 0.25, 0.5)
  pulse:Fade("ALPHA", 1.0, 0.5)

  applyIcon()
end

--- Update ------------------------------------------------------------------

local function playSound()
  if not db or not db.sound then
    return
  end
  local kit = rawget(_G, "SOUNDKIT")
  local soundId = kit and kit.RAID_WARNING
  if soundId then
    pcall(PlaySound, soundId, "Master")
  end
end

local function applyDecision(decision, charges, maxCharges, remaining)
  if not decision.visible then
    frame:Hide()
    return
  end

  frame:Show()
  if pulse:IsPlaying() then
    pulse:Stop()
  end

  if decision.mode == "missing" then
    border:SetColorTexture(0.75, 0.12, 0.12)
    label:SetText(strings.missing)
    if not pulse:IsPlaying() then
      pulse:Play()
    end
  elseif decision.mode == "active" then
    border:SetColorTexture(0.15, 0.45, 0.15)
    local chargeText = Core.Reminder.formatCharges(charges, maxCharges)
    if chargeText then
      label:SetText(chargeText)
    else
      label:SetText(Core.Reminder.formatRemaining(remaining) or strings.active)
    end
  else
    border:SetColorTexture(0.35, 0.35, 0.35)
    label:SetText(strings.unknown)
    icon:SetAlpha(0.55)
    return
  end

  icon:SetAlpha(1)
end

local function update()
  if not frame or not db then
    return
  end

  local known = learnedRankId ~= nil
  local aura = readBuff()
  local active
  if aura == nil then
    active = nil
  elseif aura == false then
    active = false
  else
    active = true
  end

  local charges, maxCharges, remaining
  if active == true then
    charges = auraNumber(aura, "charges")
    maxCharges = auraNumber(aura, "maxCharges")
    local expirationTime = auraNumber(aura, "expirationTime")
    if expirationTime then
      remaining = expirationTime - now()
    end
  end

  local decision = Core.Reminder.decide({
    known = known,
    buffActive = active,
    charges = charges,
    maxCharges = maxCharges,
  })

  applyDecision(decision, charges, maxCharges, remaining)

  if Core.Reminder.shouldNotify(previousMode, decision.mode, now(), lastNotifiedAt, NOTIFY_INTERVAL) then
    lastNotifiedAt = now()
    playSound()
  end
  previousMode = decision.mode
end

--- Slash commands -----------------------------------------------------------

SLASH_INNERREMINDER1 = "/ir"
SLASH_INNERREMINDER2 = "/innerreminder"

SlashCmdList["INNERREMINDER"] = function(message)
  if not db or not frame then
    return
  end

  local command = string.lower(tostring(message or ""):match("^(%S*)") or "")

  if command == "" then
    if frame:IsShown() then
      frame:Hide()
      printMessage(strings.hidden)
    else
      frame:Show()
      printMessage(strings.shown)
    end
  elseif command == "sound" then
    db.sound = not db.sound
    if db.sound then
      printMessage(strings.soundOn)
    else
      printMessage(strings.soundOff)
    end
  elseif command == "reset" then
    db.position = { point = "CENTER", relativePoint = "CENTER", x = 220, y = 0 }
    frame:ClearAllPoints()
    frame:SetPoint(db.position.point, UIParent, db.position.relativePoint, db.position.x, db.position.y)
  elseif command == "help" then
    printMessage(strings.help)
  else
    printMessage(strings.help)
  end
end

--- Lifecycle ----------------------------------------------------------------

--- The client calls a frame script with the frame as the first argument and
--- the name of the event as the second one. That frame is named "owner" here,
--- so it does not shadow the frame of the addon.
---
--- @param owner table frame of the event frame
--- @param event string name of the event
local function onEvent(owner, event, ...)
  if event == "ADDON_LOADED" then
    local name = ...
    if name ~= ADDON_NAME then
      return
    end

    db = _G.InnerReminderDB or {}
    _G.InnerReminderDB = db

    if type(db.position) ~= "table" then
      db.position = { point = "CENTER", relativePoint = "CENTER", x = 220, y = 0 }
    end
    if type(db.sound) ~= "boolean" then
      db.sound = false
    end
    if type(db.locked) ~= "boolean" then
      db.locked = false
    end
  elseif event == "PLAYER_LOGIN" then
    strings = Core.strings(Core.locale.pick(type(GetLocale) == "function" and GetLocale() or nil))
    buildFrame()

    local position = db.position
    frame:ClearAllPoints()
    frame:SetPoint(position.point or "CENTER", UIParent, position.relativePoint or "CENTER",
      position.x or 220, position.y or 0)

    owner:RegisterEvent("PLAYER_ENTERING_WORLD")
    owner:RegisterEvent("PLAYER_LEVEL_UP")
    owner:RegisterEvent("SPELLS_CHANGED")
    owner:RegisterEvent("UNIT_AURA")
    owner:RegisterEvent("PLAYER_REGEN_DISABLED")
    owner:RegisterEvent("PLAYER_REGEN_ENABLED")

    refreshSpell()
    update()

    if C_Timer and type(C_Timer.NewTicker) == "function" then
      if ticker then
        ticker:Cancel()
      end
      ticker = C_Timer.NewTicker(1, update)
    end
  elseif event == "PLAYER_ENTERING_WORLD" then
    refreshSpell()
    update()
  elseif event == "PLAYER_LEVEL_UP" or event == "SPELLS_CHANGED" then
    refreshSpell()
    update()
  elseif event == "UNIT_AURA" then
    local unit = ...
    if unit == "player" then
      update()
    end
  elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
    update()
  end
end

eventFrame = CreateFrame("Frame")
eventFrame:SetScript("OnEvent", onEvent)
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
