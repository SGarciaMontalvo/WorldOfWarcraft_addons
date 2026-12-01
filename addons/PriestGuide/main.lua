-- Priest Guide: the guide, inside the game.
--
-- The window borrows the client's own gold dialog chrome (the same textures
-- the game uses for its dialogs), so the guide looks like part of the
-- interface instead of a panel bolted on top of it:
--
--   Interface\DialogFrame\UI-DialogBox-Gold-Background   the body of the frame
--   Interface\DialogFrame\UI-DialogBox-Gold-Border       the gilded edge
--   Interface\DialogFrame\UI-DialogBox-Gold-Header       the title plate
--   Interface\DialogFrame\UI-DialogBox-Gold-Dragon       the dragons of the header
--   Interface\DialogFrame\UI-DialogBox-Divider           the hairline under it
--
-- Type comes from the client's font objects (GameFontNormalLarge, GameFontNormal,
-- GameFontHighlight, GameFontDisableSmall), never from hardcoded font paths, so
-- the guide follows the player's language and UI scale.
--
-- Every texture above was checked against the file manifest of build
-- 1.60.1.70338 before it was used here; see docs/api-notes.md.

local ADDON = ...
local Core = PriestGuideCore

if type(Core) ~= "table" then
  return
end

local CHROME = {
  background = "Interface\\DialogFrame\\UI-DialogBox-Gold-Background",
  border = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
  header = "Interface\\DialogFrame\\UI-DialogBox-Gold-Header",
  dragon = "Interface\\DialogFrame\\UI-DialogBox-Gold-Dragon",
  divider = "Interface\\DialogFrame\\UI-DialogBox-Divider",
}

local GOLD = { 0.85, 0.70, 0.36 }
local GOLD_BRIGHT = { 0.95, 0.87, 0.65 }
local PARCHMENT = { 0.91, 0.84, 0.70 }
local FAINT = { 0.62, 0.55, 0.42 }

local WIDTH, HEIGHT = 760, 560
local NAV_WIDTH = 214
local PAD = 16

local frame
local navButtons = {}
local navScroll
local bodyScroll
local bodyChild
local bodyLines = {}
local titleText
local subtitleText
local searchBox
local entries = {}
local searchIndex
local showing

local function db()
  if type(PriestGuideDB) ~= "table" then
    PriestGuideDB = {}
  end
  if type(PriestGuideDB.disabled) ~= "table" then
    PriestGuideDB.disabled = {}
  end
  return PriestGuideDB
end

--- Chrome -------------------------------------------------------------------

local function paintChrome(window)
  window:SetBackdrop({
    bgFile = CHROME.background,
    edgeFile = CHROME.border,
    tile = false,
    edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })
  window:SetBackdropColor(1, 1, 1, 1)

  local header = window:CreateTexture(nil, "BACKGROUND")
  header:SetTexture(CHROME.header)
  header:SetSize(256, 64)
  header:SetPoint("TOP", window, "TOP", 0, 10)

  for _, side in ipairs({ -1, 1 }) do
    local dragon = window:CreateTexture(nil, "ARTWORK")
    dragon:SetTexture(CHROME.dragon)
    dragon:SetSize(128, 128)
    dragon:SetPoint("TOP", header, "TOP", side * 96, 26)
    if side < 0 then
      dragon:SetTexCoord(1, 0, 0, 1)
    end
    dragon:SetAlpha(0.9)
  end

  local divider = window:CreateTexture(nil, "ARTWORK")
  divider:SetTexture(CHROME.divider)
  divider:SetSize(WIDTH - 96, 8)
  divider:SetPoint("TOP", window, "TOP", 0, -56)
  divider:SetAlpha(0.85)
end

--- Body ---------------------------------------------------------------------

local function releaseBody()
  for _, line in ipairs(bodyLines) do
    line:Hide()
    line:SetText("")
  end
  bodyLines = {}
end

local function nextLine()
  local line = bodyChild.lines and bodyChild.lines[#bodyLines + 1]
  if line then
    return line
  end
  line = bodyChild:CreateFontString(nil, "ARTWORK")
  line:SetJustifyH("LEFT")
  line:SetJustifyV("TOP")
  line:SetWidth(bodyChild:GetWidth() - 8)
  bodyChild.lines = bodyChild.lines or {}
  bodyChild.lines[#bodyChild.lines + 1] = line
  return line
end

local function paintBlocks(blocks)
  releaseBody()
  local previous
  for _, block in ipairs(blocks) do
    local line = nextLine()
    line:SetFontObject(block.kind == "h2" and GameFontNormalLarge or GameFontNormal)
    line:SetWidth(bodyChild:GetWidth() - 8)

    if block.kind == "h2" then
      line:SetText(block.text)
      line:SetTextColor(GOLD_BRIGHT[1], GOLD_BRIGHT[2], GOLD_BRIGHT[3])
      line:SetSpacing(8)
    elseif block.kind == "h3" then
      line:SetText(block.text)
      line:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
      line:SetSpacing(6)
    elseif block.kind == "li" then
      line:SetText("|cff9a7c38◆|r " .. (block.text or ""))
      line:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
      line:SetSpacing(2)
    elseif block.kind == "note" then
      local tag = block.tag or ""
      local text = block.text or ""
      -- The emitter removes the tag from the body, but a fragment whose note
      -- starts with something else can still leave it in place. Never paint it
      -- twice.
      if tag ~= "" and text:sub(1, #tag) == tag then
        text = text:sub(#tag + 1):gsub("^%s+", "")
      end
      line:SetText(tag ~= "" and ("|cff9a7c38" .. tag .. "|r  " .. text) or text)
      line:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
      line:SetSpacing(4)
    else
      line:SetText(block.text or "")
      line:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
      line:SetSpacing(4)
    end

    line:ClearAllPoints()
    if previous then
      line:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -4)
    else
      line:SetPoint("TOPLEFT", bodyChild, "TOPLEFT", 0, 0)
    end
    line.gap = 4
    line:Show()
    previous = line
    bodyLines[#bodyLines + 1] = line
  end

  -- The scroll child grows with the painted text. String heights are read
  -- after Show(), which is the only point where the client has laid them out.
  local total = 0
  for _, line in ipairs(bodyLines) do
    total = total + (line:GetStringHeight() or 0) + (line.gap or 4)
  end
  bodyChild:SetHeight(math.max(1, total + PAD))
  bodyScroll:SetVerticalScroll(0)
end

--- Navigation ---------------------------------------------------------------

local function navLabel(entry)
  if entry.kind == "page" then
    return entry.title
  end
  if entry.detail and entry.detail ~= "" then
    return entry.title .. "|cff6b5a3a · " .. entry.detail .. "|r"
  end
  return entry.title
end

local function selectEntry(entry)
  if not entry then
    return
  end
  showing = entry
  local data = PriestGuideData or {}

  if entry.kind == "page" then
    local page
    for _, candidate in ipairs(data.pages or {}) do
      if candidate.key == entry.key then
        page = candidate
        break
      end
    end
    if page then
      titleText:SetText(page.title)
      subtitleText:SetText("Guía del Sacerdote")
      paintBlocks(page.blocks or {})
    end
  else
    local place = Core.Place.get(data, entry.key)
    if place then
      titleText:SetText(place.name or entry.title)
      subtitleText:SetText(Core.Place.subtitle(place))
      paintBlocks(Core.Place.blocks(place))
    end
  end

  for _, button in ipairs(navButtons) do
    if button.entry == entry then
      button:LockHighlight()
      button.label:SetTextColor(GOLD_BRIGHT[1], GOLD_BRIGHT[2], GOLD_BRIGHT[3])
    else
      button:UnlockHighlight()
      button.label:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
    end
  end
end

local function applyFilter(query)
  local wanted = Core.Text.normalize(query or "")
  local previous
  local shown = 0
  for _, button in ipairs(navButtons) do
    local entry = button.entry
    local visible = wanted == ""
    if not visible and entry then
      visible = Core.Text.contains(entry.title, wanted)
        or Core.Text.contains(entry.detail, wanted)
    end
    if visible then
      shown = shown + 1
      button:ClearAllPoints()
      if previous then
        button:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -2)
      else
        button:SetPoint("TOPLEFT", navScroll:GetScrollChild(), "TOPLEFT", 0, 0)
      end
      button:Show()
      previous = button
    else
      button:Hide()
    end
  end
  navScroll:GetScrollChild():SetHeight(math.max(1, shown * 22))
end

local function buildNav(window)
  navScroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
  navScroll:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -74)
  navScroll:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 18, 22)
  navScroll:SetWidth(NAV_WIDTH)

  local navChild = CreateFrame("Frame", nil, navScroll)
  navChild:SetWidth(NAV_WIDTH)
  navChild:SetHeight(1)
  navScroll:SetScrollChild(navChild)

  local index = Core.Index.build(PriestGuideData or {})
  searchIndex = index
  entries = index.entries

  local previous
  for _, entry in ipairs(entries) do
    local button = CreateFrame("Button", nil, navChild)
    button:SetSize(NAV_WIDTH, 20)
    button.entry = entry

    local label = button:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetPoint("LEFT", button, "LEFT", 6, 0)
    label:SetPoint("RIGHT", button, "RIGHT", -6, 0)
    label:SetJustifyH("LEFT")
    label:SetText(navLabel(entry))
    button.label = label

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetTexture(1, 1, 1, 0.06)

    button:SetScript("OnClick", function(self)
      selectEntry(self.entry)
    end)

    if previous then
      button:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -2)
    else
      button:SetPoint("TOPLEFT", navChild, "TOPLEFT", 0, 0)
    end
    previous = button
    navButtons[#navButtons + 1] = button
  end
end

--- Window -------------------------------------------------------------------

local function buildWindow()
  local window = CreateFrame("Frame", "PriestGuideFrame", UIParent, "BackdropTemplate")
  window:SetSize(WIDTH, HEIGHT)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetMovable(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", window.StopMovingOrSizing)
  window:SetClampedToScreen(true)
  window:Hide()

  paintChrome(window)

  titleText = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  titleText:SetPoint("TOP", window, "TOP", 0, -20)
  titleText:SetTextColor(GOLD_BRIGHT[1], GOLD_BRIGHT[2], GOLD_BRIGHT[3])
  titleText:SetText("Guía del Sacerdote")

  subtitleText = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  subtitleText:SetPoint("TOP", titleText, "BOTTOM", 0, -2)
  subtitleText:SetTextColor(FAINT[1], FAINT[2], FAINT[3])
  subtitleText:SetText("")

  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -6, -6)

  buildNav(window)

  searchBox = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
  searchBox:SetSize(NAV_WIDTH - 10, 20)
  searchBox:SetPoint("TOPLEFT", window, "TOPLEFT", 22, -62)
  searchBox:SetAutoFocus(false)
  searchBox:SetTextInsets(6, 6, 0, 0)
  searchBox:SetScript("OnTextChanged", function(self)
    applyFilter(self:GetText())
  end)
  searchBox:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
  end)
  local placeholder = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  placeholder:SetPoint("LEFT", searchBox, "LEFT", 6, 0)
  placeholder:SetTextColor(FAINT[1], FAINT[2], FAINT[3])
  placeholder:SetText("Buscar jefe, mazmorra o página")

  bodyScroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
  bodyScroll:SetPoint("TOPLEFT", window, "TOPLEFT", NAV_WIDTH + 34, -74)
  bodyScroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -30, 24)

  bodyChild = CreateFrame("Frame", nil, bodyScroll)
  bodyChild:SetWidth(WIDTH - NAV_WIDTH - 74)
  bodyChild:SetHeight(1)
  bodyScroll:SetScrollChild(bodyChild)

  window:SetScript("OnSizeChanged", function(self)
    local width = self:GetWidth()
    if bodyChild then
      bodyChild:SetWidth(math.max(120, width - NAV_WIDTH - 74))
    end
    for _, line in ipairs(bodyLines) do
      line:SetWidth(bodyChild:GetWidth() - 8)
    end
  end)

  local resize = CreateFrame("Button", nil, window)
  resize:SetSize(16, 16)
  resize:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -4, 4)
  resize:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  resize:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  resize:SetScript("OnMouseDown", function()
    window:StartSizing("BOTTOMRIGHT")
  end)
  resize:SetScript("OnMouseUp", function()
    window:StopMovingOrSizing()
    db().width = window:GetWidth()
    db().height = window:GetHeight()
  end)

  return window
end

--- Events and commands ------------------------------------------------------

local function ensureWindow()
  if frame then
    return frame
  end
  if type(PriestGuideData) ~= "table" then
    print("|cffffd200Priest Guide|r: falta data.lua. Ejecuta python3 tools/build_wiki.py.")
    return nil
  end
  frame = buildWindow()
  if type(db().width) == "number" then
    frame:SetWidth(db().width)
  end
  if type(db().height) == "number" then
    frame:SetHeight(db().height)
  end
  return frame
end

local function toggle()
  local window = ensureWindow()
  if not window then
    return
  end
  if window:IsShown() then
    window:Hide()
  else
    window:Show()
    if not showing and entries[1] then
      selectEntry(entries[1])
    end
  end
end

local function openPlace(key)
  local window = ensureWindow()
  if not window then
    return false
  end
  local entry
  for _, button in ipairs(navButtons) do
    if button.entry and button.entry.key == key and button.entry.kind ~= "page" then
      entry = button.entry
      break
    end
  end
  if not entry then
    return false
  end
  window:Show()
  selectEntry(entry)
  return true
end

local function zoneCandidates()
  local candidates = {}
  if type(GetRealZoneText) == "function" then
    local real = GetRealZoneText()
    if real then
      candidates[#candidates + 1] = real
    end
  end
  if type(GetZoneText) == "function" then
    local zone = GetZoneText()
    if zone then
      candidates[#candidates + 1] = zone
    end
  end
  if type(GetSubZoneText) == "function" then
    local sub = GetSubZoneText()
    if sub then
      candidates[#candidates + 1] = sub
    end
  end
  return candidates
end

local function onZoneChanged()
  if db().autoOpen == false then
    return
  end
  local data = PriestGuideData
  if type(data) ~= "table" then
    return
  end
  local key = Core.Zone.resolve(data.byZone, zoneCandidates())
  if not key then
    -- Leaving a covered area clears the memo, so coming back opens it again.
    db().lastOpened = nil
    return
  end
  if key == db().lastOpened then
    return
  end
  -- Only remember a zone the window really opened: a key that never resolved
  -- to a button must not silence the next entry.
  if openPlace(key) then
    db().lastOpened = key
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:SetScript("OnEvent", function(self, event, name)
  if event == "ADDON_LOADED" then
    if name == ADDON then
      db()
    end
    return
  end
  onZoneChanged()
end)

SLASH_PRIESTGUIDE1 = "/guia"
SLASH_PRIESTGUIDE2 = "/pg"
SlashCmdList["PRIESTGUIDE"] = function(message)
  local command = Core.Text.normalize(message)
  if command == "auto" then
    db().autoOpen = not (db().autoOpen == false)
    print("|cffffd200Priest Guide|r: apertura por zona " .. (db().autoOpen == false and "desactivada" or "activada") .. ".")
    return
  end
  if command ~= "" then
    local hit = Core.Route.resolve(searchIndex, message)
    local window = hit and ensureWindow()
    if window then
      window:Show()
      selectEntry(hit)
      return
    end
  end
  toggle()
end
