-- FelWatch: the WoW client side of the addon.
--
-- WoW: Forever runs the mainline 12.x UI codebase (game type "forever", client
-- 1.60.1, interface 16001), so the modern namespaced API is available. It also
-- inherits the 12.0 "secret values" rules: while combat restrictions apply,
-- unit health, power, auras and cooldowns come back as secret values. A secret
-- value can be stored and handed to a whitelisted native API such as
-- StatusBar:SetValue, but it cannot be compared or formatted.
--
-- That is why the bars below keep their maximum captured out of combat and
-- never compute anything out of a secret value: they only ever hand the value
-- over to the widget.

---@diagnostic disable: undefined-global

local Core = FelWatchCore

local ADDON_NAME = "FelWatch"
local BAR_WIDTH = 190
local DEFAULT_ITEM_ID = 5512 -- Healthstone, same item id in Forever as in Classic

local db
local strings
---@type FelWatchSession
local session
---@type FelWatchItemRegistry
local registry = Core.ItemRegistry.new()
local frame
local eventFrame
local healthBar, healthLabel
local manaBar, manaLabel
local rows = {}
local itemsText
local ticker
local lastItemsRefresh = 0

--- Small helpers ------------------------------------------------------------

local function now()
  if type(GetTime) == "function" then
    return GetTime()
  end
  return os.time()
end

local function printMessage(message)
  local chat = rawget(_G, "DEFAULT_CHAT_FRAME")
  if chat and type(chat.AddMessage) == "function" then
    chat:AddMessage("|cff33ff99FelWatch|r: " .. message)
  elseif type(print) == "function" then
    print("FelWatch: " .. message)
  end
end

local function itemCount(itemId)
  if type(GetItemCount) == "function" then
    local ok, count = pcall(GetItemCount, itemId)
    if ok and type(count) == "number" then
      return count
    end
  end
  if C_Item and type(C_Item.GetItemCount) == "function" then
    local ok, count = pcall(C_Item.GetItemCount, itemId)
    if ok and type(count) == "number" then
      return count
    end
  end
  return 0
end

local function zoneText()
  if type(GetRealZoneText) == "function" then
    local ok, text = pcall(GetRealZoneText)
    if ok and type(text) == "string" then
      return text
    end
  end
  return "?"
end

--- Widgets ------------------------------------------------------------------

local function createBar(parent, color)
  local bar = CreateFrame("StatusBar", nil, parent)
  bar:SetSize(BAR_WIDTH, 13)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  if bar:GetStatusBarTexture() == nil then
    local texture = bar:CreateTexture(nil, "BACKGROUND")
    texture:SetAllPoints()
    texture:SetColorTexture(color[1], color[2], color[3])
    bar:SetStatusBarTexture(texture)
  end

  local label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  label:SetPoint("CENTER", bar, "CENTER", 0, 0)
  return bar, label
end

local function createRow(parent, relativeTo, offset)
  local text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  text:SetJustifyH("LEFT")
  text:SetJustifyV("TOP")
  text:SetPoint("TOPLEFT", relativeTo, "BOTTOMLEFT", 0, offset or -2)
  return text
end

local function buildFrame()
  local created
  local ok, result = pcall(CreateFrame, "Frame", "FelWatchFrame", UIParent, "BackdropTemplate")
  if ok and result then
    created = result
  else
    created = CreateFrame("Frame", "FelWatchFrame", UIParent)
  end
  frame = created

  frame:SetSize(212, 168)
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

  if type(frame.SetBackdrop) == "function" then
    pcall(frame.SetBackdrop, frame, {
      bgFile = "Interface\\Buttons\\WHITE8x8",
      edgeFile = "Interface\\Buttons\\WHITE8x8",
      edgeSize = 1,
      bgColor = { 0, 0, 0, 0.55 },
      edgeColor = { 0.75, 0.55, 0.15, 0.9 },
    })
  end

  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -6)
  title:SetText(strings.title)

  healthBar, healthLabel = createBar(frame, { 0.55, 0.12, 0.12 })
  healthBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -30)

  manaBar, manaLabel = createBar(frame, { 0.15, 0.25, 0.75 })
  manaBar:SetPoint("TOPLEFT", healthBar, "BOTTOMLEFT", 0, -5)

  rows.level = createRow(frame, manaBar, -6)
  rows.zone = createRow(frame, rows.level)
  rows.session = createRow(frame, rows.zone)

  itemsText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  itemsText:SetJustifyH("LEFT")
  itemsText:SetJustifyV("TOP")
  itemsText:SetPoint("TOPLEFT", rows.session, "BOTTOMLEFT", 0, -6)
end

--- Data refresh -------------------------------------------------------------

local function captureMaximums()
  -- Only safe out of combat: a secret value must never reach SavedVariables.
  local healthMax = UnitHealthMax("player")
  if not Core.Secret.isSecret(healthMax) and type(healthMax) == "number" then
    db.healthMax = healthMax
  end
  local manaMax = UnitPowerMax("player", 0)
  if not Core.Secret.isSecret(manaMax) and type(manaMax) == "number" then
    db.manaMax = manaMax
  end
end

local function updateVitals()
  local health = UnitHealth("player")
  healthBar:SetValue(health)
  if not Core.Secret.isSecret(health) and not Core.Secret.isSecret(db.healthMax) then
    healthLabel:SetText(string.format("%d / %d", health, db.healthMax))
  else
    healthLabel:SetText("")
  end

  local power = UnitPower("player", 0)
  manaBar:SetValue(power)
  if not Core.Secret.isSecret(power) and not Core.Secret.isSecret(db.manaMax) then
    manaLabel:SetText(string.format("%d / %d", power, db.manaMax))
  else
    manaLabel:SetText("")
  end
end

local function updateProgress()
  local level = UnitLevel("player")
  local xp = UnitXP("player")
  local xpMax = UnitXPMax("player")
  rows.level:SetText(string.format("%s %d   %s %s", strings.level, level,
    strings.xp, Core.formatPercent(Core.xpPercent(xp, xpMax))))
end

local function updateZone()
  rows.zone:SetText(strings.zone .. ": " .. zoneText())
end

local function updateSession()
  rows.session:SetText(string.format("%s %s   %s %d", strings.session,
    Core.formatDuration(session:elapsed(now())), strings.deaths, session:deaths()))
end

local function updateItems()
  local entries = registry:list()
  if #entries == 0 then
    itemsText:SetText(strings.noItems)
    return
  end
  local lines = {}
  for _, entry in ipairs(entries) do
    lines[#lines + 1] = entry.label .. ": " .. Core.formatNumber(itemCount(entry.id))
  end
  itemsText:SetText(table.concat(lines, "\n"))
end

local function refreshAll()
  updateVitals()
  updateProgress()
  updateZone()
  updateSession()
  updateItems()
end

--- Persistence --------------------------------------------------------------

local function persistTrackedItems()
  local entries = {}
  for _, entry in ipairs(registry:list()) do
    entries[#entries + 1] = { id = entry.id, label = entry.label }
  end
  db.tracked = entries
end

--- Slash commands -----------------------------------------------------------

SLASH_FELWATCH1 = "/fw"
SLASH_FELWATCH2 = "/felwatch"

SlashCmdList["FELWATCH"] = function(message)
  if not db or not frame then
    return
  end

  local command, rest = tostring(message or ""):match("^(%S*)%s*(.*)$")
  command = string.lower(command or "")
  rest = rest or ""

  if command == "" then
    if frame:IsShown() then
      frame:Hide()
      printMessage(strings.hidden)
    else
      frame:Show()
      printMessage(strings.title)
    end
  elseif command == "lock" then
    db.locked = true
    printMessage(strings.locked)
  elseif command == "unlock" then
    db.locked = false
    printMessage(strings.unlocked)
  elseif command == "reset" then
    db.position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = -160 }
    frame:ClearAllPoints()
    frame:SetPoint(db.position.point, UIParent, db.position.relativePoint, db.position.x, db.position.y)
  elseif command == "add" then
    local itemId, label = rest:match("^(%d+)%s*(.*)$")
    if not itemId then
      printMessage(strings.invalidId)
      return
    end
    if label == "" then
      label = "Item " .. itemId
    end
    if registry:add(itemId, label) then
      persistTrackedItems()
      updateItems()
      printMessage(strings.added .. ": " .. registry:list()[#registry:list()].label)
    else
      printMessage(strings.notTracked)
    end
  elseif command == "rm" then
    local itemId = rest:match("^(%d+)")
    if itemId and registry:remove(itemId) then
      persistTrackedItems()
      updateItems()
      printMessage(strings.removed .. ": " .. itemId)
    else
      printMessage(strings.notTracked)
    end
  elseif command == "list" then
    local entries = registry:list()
    if #entries == 0 then
      printMessage(strings.noItems)
      return
    end
    local names = {}
    for _, entry in ipairs(entries) do
      names[#names + 1] = entry.label .. " (" .. entry.id .. ")"
    end
    printMessage(table.concat(names, ", "))
  else
    printMessage(strings.usage .. ": " .. strings.help)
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

    db = _G.FelWatchDB or {}
    _G.FelWatchDB = db

    if type(db.position) ~= "table" then
      db.position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = -160 }
    end
    if type(db.tracked) ~= "table" or #db.tracked == 0 then
      db.tracked = { { id = DEFAULT_ITEM_ID, label = "Healthstone" } }
    end
    if type(db.locked) ~= "boolean" then
      db.locked = false
    end
    if type(db.healthMax) ~= "number" then
      db.healthMax = 100
    end
    if type(db.manaMax) ~= "number" then
      db.manaMax = 100
    end

    for _, entry in ipairs(db.tracked) do
      if type(entry) == "table" and type(entry.id) == "number" then
        registry:add(entry.id, entry.label)
      end
    end
  elseif event == "PLAYER_LOGIN" then
    strings = Core.strings(Core.locale.pick(type(GetLocale) == "function" and GetLocale() or nil))
    session = Core.Session.new(now())
    buildFrame()

    local position = db.position
    frame:ClearAllPoints()
    frame:SetPoint(position.point or "CENTER", UIParent, position.relativePoint or "CENTER",
      position.x or 0, position.y or -160)
    frame:SetShown(db.hidden ~= true)

    owner:RegisterEvent("PLAYER_ENTERING_WORLD")
    owner:RegisterEvent("PLAYER_DEAD")
    owner:RegisterEvent("PLAYER_ALIVE")
    owner:RegisterEvent("PLAYER_LEVEL_UP")
    owner:RegisterEvent("PLAYER_REGEN_ENABLED")
    owner:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    owner:RegisterEvent("BAG_UPDATE")

    captureMaximums()
    refreshAll()

    if C_Timer and type(C_Timer.NewTicker) == "function" then
      if ticker then
        ticker:Cancel()
      end
      ticker = C_Timer.NewTicker(1, updateSession)
    end
  elseif event == "PLAYER_ENTERING_WORLD" then
    captureMaximums()
    refreshAll()
  elseif event == "PLAYER_DEAD" then
    session:recordDeath()
    updateSession()
  elseif event == "PLAYER_ALIVE" then
    updateSession()
  elseif event == "PLAYER_LEVEL_UP" then
    updateProgress()
  elseif event == "PLAYER_REGEN_ENABLED" then
    captureMaximums()
    updateVitals()
  elseif event == "ZONE_CHANGED_NEW_AREA" then
    updateZone()
  elseif event == "BAG_UPDATE" then
    local stamp = now()
    if stamp - lastItemsRefresh >= 0.5 then
      lastItemsRefresh = stamp
      updateItems()
    end
  end
end

eventFrame = CreateFrame("Frame")
eventFrame:SetScript("OnEvent", onEvent)
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
