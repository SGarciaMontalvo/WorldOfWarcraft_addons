-- Baglock: the WoW client side of the addon.
--
-- The core decides what a click or a drag on a bag item means. This file is
-- the glue with the client: it finds the bag slot buttons, wraps the scripts
-- the game put on them, draws the red frame over a locked item and puts a
-- confirmation modal in front of the destructive gestures (the right click,
-- which sells the item at a vendor and opens the item menu where it can be
-- destroyed, and the drag, which throws the item on the ground).
--
-- The client runs the mainline 12.x UI codebase, so the bag buttons are
-- driven by the ContainerFrameItemButtonMixin mixin. The addon never calls or
-- overrides a protected API: it wraps the bag button scripts it can restore,
-- and it degrades to doing nothing when the game does not expose a way to
-- call the original behaviour.

---@diagnostic disable: undefined-global

local Core = BaglockCore

local ADDON_NAME = "Baglock"
local BAG_REFRESH_INTERVAL = 0.5
local LOCK_COLOR = { 0.85, 0.1, 0.1 }
local BORDER_THICKNESS = 2
local POPUP_NAME = "BAGLOCK_CONFIRM"

local db = nil
local strings = Core.strings("en")
local eventFrame = nil
local lastBagRefresh = nil
local hoveredItem = nil
local lastClickedItem = nil
local pendingAction = nil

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
    chat:AddMessage("|cff66ccffBaglock|r: " .. message)
  elseif type(print) == "function" then
    print("Baglock: " .. message)
  end
end

--- Reads the script of a frame without ever raising an error.
--
--- @param button table
--- @param scriptName string
--- @return function|nil
local function getScript(button, scriptName)
  if type(button) ~= "table" or type(button.GetScript) ~= "function" then
    return nil
  end
  local ok, script = pcall(button.GetScript, button, scriptName)
  if not ok then
    return nil
  end
  return script
end

--- Calls the handler the game put on a bag slot button.
--
--- The legacy global handler reads the frame from the "this" global, so it
-- gets it back before the call. The rest of the handlers are called the way
-- the client calls a frame script.
--
--- @param handler function|nil
--- @param style string|nil "script", "mixin" or "legacy"
--- @param button table
--- @param buttonName string|nil
local function callGameHandler(handler, style, button, buttonName)
  if type(handler) ~= "function" then
    return
  end
  if style == "legacy" then
    local previous = rawget(_G, "this")
    rawset(_G, "this", button)
    pcall(handler, button, buttonName)
    rawset(_G, "this", previous)
  else
    pcall(handler, button, buttonName)
  end
end

local function isAltKeyDown()
  if type(IsAltKeyDown) == "function" then
    local ok, down = pcall(IsAltKeyDown)
    if ok then
      return down == true
    end
  end
  return false
end

--- Bag slots ---------------------------------------------------------------

--- @param button table
--- @return number|nil bag id
local function resolveBagId(button)
  if type(button) ~= "table" then
    return nil
  end
  if type(button.GetBagID) == "function" then
    local ok, bagId = pcall(button.GetBagID, button)
    if ok then
      local number = tonumber(bagId)
      if number then
        return number
      end
    end
  end
  local field = tonumber(button.bagID)
  if field then
    return field
  end
  if type(button.GetAttribute) == "function" then
    local ok, bagId = pcall(button.GetAttribute, button, "bagID")
    if ok then
      local number = tonumber(bagId)
      if number then
        return number
      end
    end
  end
  return nil
end

--- @param button table
--- @return number|nil slot id
local function resolveSlotId(button)
  if type(button) ~= "table" then
    return nil
  end
  if type(button.GetID) == "function" then
    local ok, slotId = pcall(button.GetID, button)
    if ok then
      local number = tonumber(slotId)
      if number then
        return number
      end
    end
  end
  local field = tonumber(button.slotID)
  if field then
    return field
  end
  local identifier = tonumber(button.ID)
  if identifier then
    return identifier
  end
  if type(button.GetAttribute) == "function" then
    local ok, slotId = pcall(button.GetAttribute, button, "slotID")
    if ok then
      local number = tonumber(slotId)
      if number then
        return number
      end
    end
  end
  return nil
end

--- @param frame table|nil
--- @return table|nil children of the frame
local function childrenOf(frame)
  if type(frame) ~= "table" or type(frame.GetChildren) ~= "function" then
    return nil
  end
  local ok, children = pcall(frame.GetChildren, frame)
  if not ok or type(children) ~= "table" then
    return nil
  end
  return children
end

--- @param button table
--- @return boolean
local function isSlotButton(button)
  return resolveBagId(button) ~= nil and resolveSlotId(button) ~= nil
end

--- Collects the frames that may hold the bag slot buttons.
--
--- The main container frame is the global one; when the client does not
--- expose it, the bag frames are the children of UIParent whose name starts
--- with ContainerFrame.
--
--- @return table frames
local function collectBagFrames()
  local frames = {}

  local container = rawget(_G, "ContainerFrame")
  if type(container) == "table" then
    frames[#frames + 1] = container
  end

  local children = childrenOf(UIParent)
  if children then
    for _, child in ipairs(children) do
      local name = nil
      if type(child) == "table" and type(child.GetName) == "function" then
        local ok, childName = pcall(child.GetName, child)
        if ok and type(childName) == "string" then
          name = childName
        end
      end
      if name and name:match("^ContainerFrame") then
        frames[#frames + 1] = child
      end
    end
  end

  return frames
end

--- Collects the bag slot buttons of the client.
--
--- The children of the bag frame are the bag frames themselves, so the slot
-- buttons are one level deeper. A button is only kept when it resolves both
--- a bag id and a slot id.
--
--- @return table buttons
local function collectBagButtons()
  local buttons = {}
  local seen = {}

  for _, frame in ipairs(collectBagFrames()) do
    local children = childrenOf(frame)
    if children then
      for _, child in ipairs(children) do
        if isSlotButton(child) then
          if not seen[child] then
            seen[child] = true
            buttons[#buttons + 1] = child
          end
        else
          local grandchildren = childrenOf(child)
          if grandchildren then
            for _, grandchild in ipairs(grandchildren) do
              if isSlotButton(grandchild) and not seen[grandchild] then
                seen[grandchild] = true
                buttons[#buttons + 1] = grandchild
              end
            end
          end
        end
      end
    end
  end

  return buttons
end

--- Item links --------------------------------------------------------------

--- @param bagId number
--- @param slotId number
--- @return string|nil link of the item in the slot
local function getItemLink(bagId, slotId)
  if C_Container and type(C_Container.GetContainerItemLink) == "function" then
    local ok, link = pcall(C_Container.GetContainerItemLink, bagId, slotId)
    if ok and type(link) == "string" then
      return link
    end
  end
  if type(GetContainerItemLink) == "function" then
    local ok, link = pcall(GetContainerItemLink, bagId, slotId)
    if ok and type(link) == "string" then
      return link
    end
  end
  return nil
end

--- @param bagId number|nil
--- @param slotId number|nil
--- @return number|nil itemId
--- @return string|nil itemName
local function getSlotItem(bagId, slotId)
  if bagId == nil or slotId == nil then
    return nil, nil
  end
  local link = getItemLink(bagId, slotId)
  if not link then
    return nil, nil
  end
  return Core.Link.parseItemId(link), Core.Link.parseItemName(link)
end

--- The red frame -----------------------------------------------------------

--- Creates the red outline that marks a locked item.
--
--- The outline is four thin textures around the slot, never a filled
--- rectangle over the icon.
--
--- @param button table
--- @return table|nil border
local function createBorder(button)
  if button.__baglockBorder then
    return button.__baglockBorder
  end
  if type(CreateFrame) ~= "function" then
    return nil
  end

  local ok, border = pcall(function()
    local frame = CreateFrame("Frame", nil, button)
    frame:SetAllPoints(button)
    if type(button.GetFrameLevel) == "function" then
      local okLevel, level = pcall(button.GetFrameLevel, button)
      if okLevel and type(level) == "number" then
        frame:SetFrameLevel(level + 1)
      end
    end
    if type(frame.EnableMouse) == "function" then
      frame:EnableMouse(false)
    end

    local top = frame:CreateTexture(nil, "OVERLAY")
    top:SetColorTexture(LOCK_COLOR[1], LOCK_COLOR[2], LOCK_COLOR[3])
    top:SetHeight(BORDER_THICKNESS)
    top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)

    local bottom = frame:CreateTexture(nil, "OVERLAY")
    bottom:SetColorTexture(LOCK_COLOR[1], LOCK_COLOR[2], LOCK_COLOR[3])
    bottom:SetHeight(BORDER_THICKNESS)
    bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)

    local left = frame:CreateTexture(nil, "OVERLAY")
    left:SetColorTexture(LOCK_COLOR[1], LOCK_COLOR[2], LOCK_COLOR[3])
    left:SetWidth(BORDER_THICKNESS)
    left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)

    local right = frame:CreateTexture(nil, "OVERLAY")
    right:SetColorTexture(LOCK_COLOR[1], LOCK_COLOR[2], LOCK_COLOR[3])
    right:SetWidth(BORDER_THICKNESS)
    right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)

    frame:Hide()
    return frame
  end)

  if not ok or type(border) ~= "table" then
    return nil
  end

  button.__baglockBorder = border
  return border
end

--- Shows the red frame when the slot holds a locked item.
--
--- @param button table
local function updateBorder(button)
  local bagId = resolveBagId(button)
  local slotId = resolveSlotId(button)
  local itemId = getSlotItem(bagId, slotId)

  local locked = false
  if itemId and db then
    locked = Core.Lock.isLocked(db.locks, itemId)
  end

  if locked then
    local border = createBorder(button)
    if border then
      border:Show()
    end
  elseif button.__baglockBorder then
    button.__baglockBorder:Hide()
  end
end

--- Repaints the red frames of every bag slot.
local function updateBorders()
  for _, button in ipairs(collectBagButtons()) do
    updateBorder(button)
  end
end

--- The modal ----------------------------------------------------------------

--- @param itemName string|nil
--- @return string text of the modal
local function buildPromptText(itemName)
  if type(itemName) == "string" and itemName ~= "" then
    return itemName .. "\n" .. strings.prompt
  end
  return strings.prompt
end

--- Registers the confirmation modal of the addon.
local function registerDialog()
  if type(StaticPopupDialogs) ~= "table" then
    return
  end

  StaticPopupDialogs[POPUP_NAME] = {
    text = strings.prompt,
    button1 = rawget(_G, "YES") or "Yes",
    button2 = rawget(_G, "NO") or "No",
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnAccept = function()
      local action = pendingAction
      pendingAction = nil
      if action then
        action()
      end
    end,
    OnCancel = function()
      pendingAction = nil
    end,
  }
end

--- Asks before a destructive gesture on a locked item.
--
--- @param itemName string|nil
--- @param action function|nil deferred gesture
local function showConfirm(itemName, action)
  if type(StaticPopupDialogs) ~= "table" then
    printMessage(strings.noConfirm)
    return
  end

  local dialog = StaticPopupDialogs[POPUP_NAME]
  if type(dialog) ~= "table" then
    registerDialog()
    dialog = StaticPopupDialogs[POPUP_NAME]
  end
  if type(dialog) ~= "table" then
    printMessage(strings.noConfirm)
    return
  end

  pendingAction = action
  dialog.text = buildPromptText(itemName)

  if type(StaticPopup_Show) ~= "function" then
    pendingAction = nil
    printMessage(strings.noConfirm)
    return
  end
  if not pcall(StaticPopup_Show, POPUP_NAME) then
    pendingAction = nil
    printMessage(strings.noConfirm)
  end
end

--- Locks -------------------------------------------------------------------

--- Toggles the lock of an item and tells the player about it.
--
--- @param itemId number|nil
--- @param itemName string|nil
local function toggleLock(itemId, itemName)
  if not db or not itemId then
    return
  end
  if type(db.locks) ~= "table" then
    db.locks = {}
  end

  local nowLocked = Core.Lock.toggle(db.locks, itemId)

  local name = itemName or (db.names and db.names[itemId])
  if name then
    db.names[itemId] = name
  end

  updateBorders()

  local label = name or strings.unknown
  if nowLocked then
    printMessage(label .. " (" .. itemId .. "): " .. strings.locked)
  else
    printMessage(label .. " (" .. itemId .. "): " .. strings.unlocked)
  end
end

--- Handlers ----------------------------------------------------------------

--- Handles a click on a bag slot button.
--
--- @param button table
--- @param buttonName string|nil mouse button of the click
local function handleBagClick(button, buttonName)
  if not db then
    return
  end

  local bagId = resolveBagId(button)
  local slotId = resolveSlotId(button)
  local itemId, itemName = getSlotItem(bagId, slotId)

  if itemId then
    lastClickedItem = { id = itemId, name = itemName }
  end

  local locked = false
  if itemId then
    locked = Core.Lock.isLocked(db.locks, itemId)
  end

  local decision = Core.Action.decide({
    gesture = Core.Action.GESTURES.CLICK,
    locked = locked,
    modifier = isAltKeyDown(),
    button = buttonName,
  })

  local handler = button.__baglockGameClick
  local style = button.__baglockGameClickStyle

  if decision.action == Core.Action.ACTIONS.TOGGLE then
    toggleLock(itemId, itemName)
    return
  end

  if decision.action == Core.Action.ACTIONS.PROMPT then
    showConfirm(itemName, function()
      callGameHandler(handler, style, button, buttonName)
    end)
    return
  end

  callGameHandler(handler, style, button, buttonName)
end

--- Handles the start of a drag on a bag slot button.
--
--- @param button table
local function handleBagDragStart(button)
  if not db then
    return
  end

  local bagId = resolveBagId(button)
  local slotId = resolveSlotId(button)
  local itemId, itemName = getSlotItem(bagId, slotId)

  local locked = false
  if itemId then
    locked = Core.Lock.isLocked(db.locks, itemId)
  end

  local decision = Core.Action.decide({
    gesture = Core.Action.GESTURES.DRAG,
    locked = locked,
  })

  local handler = button.__baglockGameDrag
  local style = button.__baglockGameDragStyle

  if decision.action == Core.Action.ACTIONS.PROMPT then
    showConfirm(itemName, function()
      callGameHandler(handler, style, button, nil)
    end)
    return
  end

  callGameHandler(handler, style, button, nil)
end

--- Handles the mouse entering a bag slot button.
--
--- @param button table
local function handleBagEnter(button)
  local handler = button.__baglockGameEnter
  if type(handler) == "function" then
    callGameHandler(handler, button.__baglockGameEnterStyle, button, nil)
  end

  local bagId = resolveBagId(button)
  local slotId = resolveSlotId(button)
  local itemId, itemName = getSlotItem(bagId, slotId)

  if itemId then
    hoveredItem = { id = itemId, name = itemName }
  else
    hoveredItem = nil
  end
end

--- Script resolution -------------------------------------------------------

--- Resolves the click handler the game put on a bag slot button.
--
--- The script of the button comes first, then the mixin the client drives
--- the bag buttons with, then the legacy global. The handler the addon
--- already cached is reused, so the wrapper is never captured as the original.
--
--- @param button table
--- @return table|nil handler with the fields fn and style
local function resolveClickHandler(button)
  local script = getScript(button, "OnClick")
  if type(script) == "function" and script ~= button.__baglockClickWrapper then
    return { fn = script, style = "script" }
  end
  if type(button.__baglockGameClick) == "function" then
    return { fn = button.__baglockGameClick, style = button.__baglockGameClickStyle }
  end
  local mixin = rawget(_G, "ContainerFrameItemButtonMixin")
  if type(mixin) == "table" and type(mixin.OnClick) == "function" then
    return { fn = mixin.OnClick, style = "mixin" }
  end
  local legacy = rawget(_G, "ContainerFrameItemButton_OnClick")
  if type(legacy) == "function" then
    return { fn = legacy, style = "legacy" }
  end
  return nil
end

--- Resolves the drag handler the game put on a bag slot button.
--
--- @param button table
--- @return table|nil handler with the fields fn and style
local function resolveDragHandler(button)
  local script = getScript(button, "OnDragStart")
  if type(script) == "function" and script ~= button.__baglockDragWrapper then
    return { fn = script, style = "script" }
  end
  if type(button.__baglockGameDrag) == "function" then
    return { fn = button.__baglockGameDrag, style = button.__baglockGameDragStyle }
  end
  local mixin = rawget(_G, "ContainerFrameItemButtonMixin")
  if type(mixin) == "table" and type(mixin.OnDragStart) == "function" then
    return { fn = mixin.OnDragStart, style = "mixin" }
  end
  return nil
end

--- Installs the wrappers on a bag slot button.
--
--- A button without a resolvable handler is left alone: the addon never
--- breaks the bag UI.
--
--- @param button table
--- @return boolean wrapped
local function installWrappers(button)
  local clickHandler = resolveClickHandler(button)
  if not clickHandler then
    return false
  end

  button.__baglockGameClick = clickHandler.fn
  button.__baglockGameClickStyle = clickHandler.style

  if type(button.SetScript) ~= "function" then
    return false
  end

  if type(button.__baglockClickWrapper) ~= "function" then
    button.__baglockClickWrapper = function(self, buttonName)
      handleBagClick(self, buttonName)
    end
  end
  pcall(button.SetScript, button, "OnClick", button.__baglockClickWrapper)

  local dragHandler = resolveDragHandler(button)
  if dragHandler then
    button.__baglockGameDrag = dragHandler.fn
    button.__baglockGameDragStyle = dragHandler.style

    if type(button.__baglockDragWrapper) ~= "function" then
      button.__baglockDragWrapper = function(self)
        handleBagDragStart(self)
      end
    end
    pcall(button.SetScript, button, "OnDragStart", button.__baglockDragWrapper)
  end

  -- The hover tracking is only safe when the script of the button can be
  -- read back, so the tooltip of the game keeps working.
  if type(button.GetScript) == "function" then
    local enterScript = getScript(button, "OnEnter")
    if type(enterScript) == "function" and enterScript ~= button.__baglockEnterWrapper then
      button.__baglockGameEnter = enterScript
      button.__baglockGameEnterStyle = "script"
    end
    if type(button.__baglockGameEnter) == "function" then
      if type(button.__baglockEnterWrapper) ~= "function" then
        button.__baglockEnterWrapper = function(self)
          handleBagEnter(self)
        end
      end
      pcall(button.SetScript, button, "OnEnter", button.__baglockEnterWrapper)
    end
  end

  return true
end

--- Bag refresh -------------------------------------------------------------

--- @return boolean true when the refresh is allowed to run
local function shouldRefreshBags()
  local stamp = now()
  if lastBagRefresh == nil or stamp - lastBagRefresh >= BAG_REFRESH_INTERVAL then
    lastBagRefresh = stamp
    return true
  end
  return false
end

--- Reinstalls the wrappers and repaints the red frames.
local function refreshBags()
  if not db then
    return
  end

  local buttons = collectBagButtons()
  for _, button in ipairs(buttons) do
    installWrappers(button)
  end
  for _, button in ipairs(buttons) do
    updateBorder(button)
  end
end

--- Slash commands -----------------------------------------------------------

SLASH_BAGLOCK1 = "/bl"
SLASH_BAGLOCK2 = "/baglock"

if type(SlashCmdList) == "table" then
  SlashCmdList["BAGLOCK"] = function(message)
    if not db then
      return
    end

    local command = string.lower(tostring(message or ""):match("^(%S*)") or "")

    if command == "" then
      local item = hoveredItem or lastClickedItem
      if not item or not item.id then
        printMessage(strings.unknown)
        return
      end
      toggleLock(item.id, item.name)
    elseif command == "list" then
      local ids = Core.Lock.list(db.locks)
      if #ids == 0 then
        printMessage(strings.none)
        return
      end
      local lines = {}
      for _, id in ipairs(ids) do
        local name = (db.names and db.names[id]) or strings.unknown
        lines[#lines + 1] = name .. " (" .. id .. ")"
      end
      printMessage(strings.list .. " " .. table.concat(lines, ", "))
    elseif command == "clear" then
      for key in pairs(db.locks) do
        db.locks[key] = nil
      end
      refreshBags()
      printMessage(strings.cleared)
    elseif command == "help" then
      printMessage(strings.help)
    else
      printMessage(strings.help)
    end
  end
end

--- Lifecycle ----------------------------------------------------------------

--- Handles the events of the addon.
--
--- The client calls a frame script with the frame as the first argument and
--- the name of the event as the second one. The handler also accepts the
-- event name as the first argument, so the addon does not depend on that
-- detail of the call.
--
--- @param frame table|string frame of the event frame or the name of the event
--- @param event string|nil name of the event
local function onEvent(frame, event, ...)
  local payload = { ... }
  local owner = frame
  if type(frame) == "string" then
    if event ~= nil then
      table.insert(payload, 1, event)
    end
    event = frame
    owner = eventFrame
  end

  if event == "ADDON_LOADED" then
    local name = payload[1]
    if name ~= ADDON_NAME then
      return
    end

    db = _G.BaglockDB or {}
    _G.BaglockDB = db

    if type(db.locks) ~= "table" then
      db.locks = {}
    end
    if type(db.names) ~= "table" then
      db.names = {}
    end
  elseif event == "PLAYER_LOGIN" then
    strings = Core.strings(Core.locale.pick(type(GetLocale) == "function" and GetLocale() or nil))
    registerDialog()

    owner:RegisterEvent("BAG_UPDATE")
    owner:RegisterEvent("PLAYER_ENTERING_WORLD")

    refreshBags()
  elseif event == "BAG_UPDATE" then
    if shouldRefreshBags() then
      refreshBags()
    end
  elseif event == "PLAYER_ENTERING_WORLD" then
    if shouldRefreshBags() then
      refreshBags()
    end
  end
end

if type(CreateFrame) == "function" then
  local ok, created = pcall(CreateFrame, "Frame")
  if ok and type(created) == "table" then
    eventFrame = created
    eventFrame:SetScript("OnEvent", onEvent)
    eventFrame:RegisterEvent("ADDON_LOADED")
    eventFrame:RegisterEvent("PLAYER_LOGIN")
  end
end
