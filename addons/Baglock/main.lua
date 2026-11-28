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
local SCAN_TICK = 0.1
local OPEN_SCAN_INTERVAL = 0.5
local IDLE_SCAN_INTERVAL = 2
local MAX_BAG_DEPTH = 4
local BAG_MIXIN_NAMES = { "ContainerFrameItemButtonMixin", "ItemButtonMixin" }

local db = nil
local strings = Core.strings("en")
local eventFrame = nil
local lastBagRefresh = nil
local hoveredItem = nil
local lastClickedItem = nil
local pendingAction = nil
local bagFrames = nil
local installBagHooks = nil
local scanAccumulator = 0
local bagsDirty = false
local hookedFrameUpdate = false
local hookedMixinLoad = false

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

--- Calls a method of a frame and returns its first value, or nil when the
--- frame does not have the method or the call raises.
---
--- @param object table|nil
--- @param methodName string
--- @return any
local function callMethod(object, methodName, ...)
  if type(object) ~= "table" or type(object[methodName]) ~= "function" then
    return nil
  end
  local ok, value = pcall(object[methodName], object, ...)
  if not ok then
    return nil
  end
  return value
end

--- @param frame table|nil
--- @return string|nil name of the frame
local function frameName(frame)
  local name = callMethod(frame, "GetName")
  if type(name) == "string" then
    return name
  end
  return nil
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
  local parent = callMethod(button, "GetParent")

  return Core.Slot.pickBag(
    callMethod(button, "GetBagID"),
    button.bagID,
    callMethod(button, "GetAttribute", "bagID"),
    callMethod(parent, "GetID"),
    type(parent) == "table" and parent.ID or nil
  )
end

--- @param button table
--- @return number|nil slot id
local function resolveSlotId(button)
  if type(button) ~= "table" then
    return nil
  end

  -- The client of Forever exposes the slot through GetSlotID and keeps the
  -- frame id in GetID, so the accessor comes first and the frame id is only a
  -- last resort for the older bag frames, where the id of the button was the
  -- slot.
  return Core.Slot.pickSlot(
    callMethod(button, "GetSlotID"),
    button.slotID,
    callMethod(button, "GetID"),
    button.ID,
    callMethod(button, "GetAttribute", "slotID")
  )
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
--- The bag frames are created by the client the first time the player opens
--- each bag, so this list is empty at login and grows as the bags are used.
--- The global container frame and the children of UIParent whose name starts
--- with ContainerFrame are the frames the client has created so far.
--
--- @return table frames
local function collectBagFrames()
  local frames = {}
  local seen = {}

  local function add(frame)
    if type(frame) == "table" and not seen[frame] then
      seen[frame] = true
      frames[#frames + 1] = frame
    end
  end

  add(rawget(_G, "ContainerFrame"))
  add(rawget(_G, "ContainerFrameCombinedBags"))

  local children = childrenOf(UIParent)
  if children then
    for _, child in ipairs(children) do
      local name = frameName(child)
      if name and name:match("^ContainerFrame") then
        add(child)
      end
    end
  end

  return frames
end

--- Collects the bag slot buttons that hang from one frame.
--
--- The buttons are not always direct children of the bag frame: the client
--- nests them in a scroll box, so the walk goes down a bounded number of
--- levels and stops at the first button it recognizes.
--
--- @param frame table
--- @param buttons table
--- @param seen table
--- @param depth number
local function walkSlotButtons(frame, buttons, seen, depth)
  if depth > MAX_BAG_DEPTH then
    return
  end
  local children = childrenOf(frame)
  if not children then
    return
  end
  for _, child in ipairs(children) do
    if type(child) == "table" and not seen[child] then
      seen[child] = true
      if isSlotButton(child) then
        buttons[#buttons + 1] = child
      else
        walkSlotButtons(child, buttons, seen, depth + 1)
      end
    end
  end
end

--- Collects the bag slot buttons of the client.
--
--- A button is only kept when it resolves both a bag id and a slot id: a
--- button without them is not a bag slot, and the addon leaves it alone.
--
--- @param frames table|nil bag frames, collected when not given
--- @return table buttons
local function collectBagButtons(frames)
  local buttons = {}
  local seen = {}

  for _, frame in ipairs(frames or collectBagFrames()) do
    walkSlotButtons(frame, buttons, seen, 1)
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
    if itemId then
      toggleLock(itemId, itemName)
      return
    end
    -- The slot holds nothing the addon can read: the click keeps doing what
    -- the game always did with it.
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

--- Puts one of the wrappers of the addon on the button, unless it is already
--- the script the client would call.
--
--- @param button table
--- @param scriptName string
--- @param wrapperField string name of the field that keeps the wrapper
--- @param handler function the wrapper, called with the button first
--- @return boolean installed
local function installScript(button, scriptName, wrapperField, handler)
  if type(button[wrapperField]) ~= "function" then
    button[wrapperField] = handler
  end
  if getScript(button, scriptName) == button[wrapperField] then
    return true
  end
  local ok = pcall(button.SetScript, button, scriptName, button[wrapperField])
  return ok == true
end

--- Installs the wrappers on a bag slot button.
--
--- A button without a resolvable handler is left alone: the addon never
--- breaks the bag UI. The client rewrites the scripts of a button when it
--- repopulates a bag, so this runs again on every refresh and checks the
--- script it reads back before replacing it.
--
--- @param button table
--- @return boolean wrapped
local function installWrappers(button)
  if type(button.SetScript) ~= "function" then
    return false
  end

  local clickHandler = resolveClickHandler(button)
  if not clickHandler then
    return false
  end

  button.__baglockGameClick = clickHandler.fn
  button.__baglockGameClickStyle = clickHandler.style

  installScript(button, "OnClick", "__baglockClickWrapper", function(self, buttonName)
    handleBagClick(self, buttonName)
  end)

  local dragHandler = resolveDragHandler(button)
  if dragHandler then
    button.__baglockGameDrag = dragHandler.fn
    button.__baglockGameDragStyle = dragHandler.style

    installScript(button, "OnDragStart", "__baglockDragWrapper", function(self)
      handleBagDragStart(self)
    end)
  end

  -- The hover tracking is only safe when the script of the button can be
  -- read back, so the tooltip of the game keeps working.
  local enterScript = getScript(button, "OnEnter")
  if type(enterScript) == "function" and enterScript ~= button.__baglockEnterWrapper then
    button.__baglockGameEnter = enterScript
    button.__baglockGameEnterStyle = "script"
  end
  if type(button.__baglockGameEnter) == "function" then
    installScript(button, "OnEnter", "__baglockEnterWrapper", function(self)
      handleBagEnter(self)
    end)
  end

  button.__baglockWrapped = true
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

--- Looks at the bags again: wraps the buttons, repaints the red frames and
--- refreshes the cached list of bag frames.
---
--- @return number how many slot buttons the bags hold
local function refreshBags()
  if not db then
    return 0
  end

  bagFrames = collectBagFrames()

  local buttons = collectBagButtons(bagFrames)
  for _, button in ipairs(buttons) do
    installWrappers(button)
  end
  for _, button in ipairs(buttons) do
    updateBorder(button)
  end

  return #buttons
end

--- @return boolean true when at least one bag frame is on screen
local function anyBagFrameShown()
  for _, frame in ipairs(bagFrames or {}) do
    local shown = callMethod(frame, "IsShown")
    if shown == nil then
      shown = callMethod(frame, "IsVisible")
    end
    if shown == true then
      return true
    end
  end
  return false
end

--- Keeps the addon in step with the client.
---
--- The bag frames and their buttons do not exist at login: the client creates
--- them the first time the player opens each bag, and it rewrites the scripts
--- of a button when it repopulates one. The hooks catch the moments the client
--- announces; this scan is the safety net for the rest, and it repaints the
--- slots of a bag that is on screen.
---
--- @param _ table the event frame, unused
--- @param elapsed number seconds since the previous frame
local function onUpdate(_, elapsed)
  if not db then
    return
  end

  scanAccumulator = scanAccumulator + (tonumber(elapsed) or 0)
  if scanAccumulator < SCAN_TICK then
    return
  end

  if not (hookedFrameUpdate and hookedMixinLoad) and installBagHooks then
    installBagHooks()
  end

  if bagsDirty then
    scanAccumulator = 0
    bagsDirty = false
    refreshBags()
    return
  end

  -- A bag that is on screen is repainted twice a second; the rescan of a
  -- client that says nothing about its bags is the slower net.
  local interval = OPEN_SCAN_INTERVAL
  if not anyBagFrameShown() then
    interval = IDLE_SCAN_INTERVAL
  end
  if scanAccumulator < interval then
    return
  end
  scanAccumulator = 0

  refreshBags()
end

--- Watches the moments in which the client builds or repopulates a bag.
---
--- The bag frames and their buttons are created lazily, so the addon has to
--- observe the client instead of assuming that a button it did not see at
--- login will never exist.
installBagHooks = function()
  if type(hooksecurefunc) ~= "function" then
    return
  end
  if hookedFrameUpdate and hookedMixinLoad then
    return
  end

  if not hookedFrameUpdate and type(rawget(_G, "ContainerFrame_Update")) == "function" then
    hooksecurefunc("ContainerFrame_Update", function()
      if db then
        pcall(refreshBags)
      end
    end)
    hookedFrameUpdate = true
  end

  if not hookedMixinLoad then
    for _, name in ipairs(BAG_MIXIN_NAMES) do
      local mixin = rawget(_G, name)
      if type(mixin) == "table" and type(mixin.OnLoad) == "function" then
        hooksecurefunc(mixin, "OnLoad", function()
          bagsDirty = true
        end)
        hookedMixinLoad = true
        break
      end
    end
  end
end

--- Prints what the addon sees, so a failure in the game can be reported with
--- numbers instead of with a description.
local function debugReport()
  local frames = collectBagFrames()
  local buttons = collectBagButtons(frames)
  local wrapped = 0
  for _, button in ipairs(buttons) do
    if type(button.__baglockClickWrapper) == "function"
      and getScript(button, "OnClick") == button.__baglockClickWrapper then
      wrapped = wrapped + 1
    end
  end

  printMessage(string.format(
    "debug: loaded=%s locks=%d frames=%d buttons=%d wrapped=%d",
    tostring(db ~= nil), Core.Lock.count(db and db.locks), #frames, #buttons, wrapped))

  local names = {}
  for _, frame in ipairs(frames) do
    names[#names + 1] = frameName(frame) or "?"
  end
  printMessage("debug: frames: " .. (#names > 0 and table.concat(names, ", ") or "none"))

  local button = buttons[1]
  if button then
    local bagId = resolveBagId(button)
    local slotId = resolveSlotId(button)
    local itemId, itemName = getSlotItem(bagId, slotId)
    local handler = resolveClickHandler(button)
    printMessage(string.format(
      "debug: sample name=%s bag=%s slot=%s item=%s label=%s handler=%s",
      tostring(frameName(button)), tostring(bagId), tostring(slotId),
      tostring(itemId), tostring(itemName), handler and handler.style or "none"))
  else
    printMessage("debug: no bag buttons found, open a bag and run /bl scan")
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
    elseif command == "scan" then
      local total = refreshBags()
      printMessage(strings.scanned .. " " .. total)
    elseif command == "debug" then
      debugReport()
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
    installBagHooks()

    owner:RegisterEvent("BAG_UPDATE")
    owner:RegisterEvent("BAG_UPDATE_DELAYED")
    owner:RegisterEvent("PLAYER_ENTERING_WORLD")

    refreshBags()

    if db and not db.hintShown then
      db.hintShown = true
      printMessage(strings.hint)
    end
  elseif event == "BAG_UPDATE" or event == "BAG_UPDATE_DELAYED" then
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
    eventFrame:SetScript("OnUpdate", onUpdate)
    eventFrame:RegisterEvent("ADDON_LOADED")
    eventFrame:RegisterEvent("PLAYER_LOGIN")

    -- The bag frames and the buttons of the client do not exist yet at this
    -- point: they are created the first time each bag is opened. Watching the
    -- client is what lets the addon wrap them when they appear.
    installBagHooks()
  end
end
