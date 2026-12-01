-- Specs for the client glue of Better Bags Forever.
--
-- The bug these specs exist for: the addon wrapped the bag slot buttons only
-- at login, but the client creates the bag frames and their buttons lazily,
-- when the player opens a bag for the first time, and it re-sets the scripts
-- of a button when a bag is repopulated. The addon therefore wrapped nothing
-- that existed yet, and an alt+click in the bags did nothing at all.
--
-- The fake client below reproduces the parts of the client the glue talks to:
-- frames with scripts and children, a lazily created bag frame, item buttons
-- whose GetID is not the bag slot, the item links of the slots, the
-- confirmation dialog and the events the addon listens to.

local Core = dofile("addons/BetterBagsForever/core.lua")

--- Fake client --------------------------------------------------------------

local function newTexture(owner)
  local texture = { owner = owner, shown = true }

  function texture:SetColorTexture(red, green, blue)
    self.color = { red, green, blue }
  end

  function texture:SetTexture(path)
    self.texturePath = path
  end

  function texture:SetSize(width, height)
    self.size = { width, height }
  end

  function texture:ClearAllPoints()
    self.point = nil
  end

  function texture:IsShown()
    return self.shown == true
  end

  function texture:SetHeight(value)
    self.height = value
  end

  function texture:SetWidth(value)
    self.width = value
  end

  function texture:SetPoint(...)
    self.point = { ... }
  end

  function texture:Show()
    self.shown = true
  end

  function texture:Hide()
    self.shown = false
  end

  return texture
end

local function newFrame(kind, name, parent)
  local frame = {
    kind = kind,
    name = name,
    parent = parent,
    scripts = {},
    children = {},
    textures = {},
    shown = false,
    level = 1,
    id = 0,
  }

  function frame:GetName()
    return self.name
  end

  function frame:GetParent()
    return self.parent
  end

  function frame:GetChildren()
    return self.children
  end

  function frame:GetScript(scriptName)
    return self.scripts[scriptName]
  end

  function frame:SetScript(scriptName, handler)
    self.scripts[scriptName] = handler
  end

  function frame:SetAllPoints()
    self.allPoints = true
  end

  function frame:GetFrameLevel()
    return self.level
  end

  function frame:SetFrameLevel(level)
    self.level = level
  end

  function frame:GetID()
    return self.id
  end

  function frame:SetID(id)
    self.id = id
  end

  function frame:Show()
    self.shown = true
  end

  function frame:Hide()
    self.shown = false
  end

  function frame:IsShown()
    return self.shown
  end

  function frame:IsVisible()
    return self.shown
  end

  function frame:EnableMouse(flag)
    self.mouseEnabled = flag
  end

  function frame:RegisterEvent(event)
    self.events = self.events or {}
    self.events[event] = true
  end

  function frame:RegisterForClicks(...)
    self.clicks = { ... }
  end

  function frame:RegisterForDrag(...)
    self.drags = { ... }
  end

  function frame:CreateTexture(_, layer)
    local texture = newTexture(self)
    texture.layer = layer
    table.insert(self.textures, texture)
    return texture
  end

  return frame
end

--- Loads the addon against a fake client and returns the handles the specs
--- use to drive it.
local function loadClient(options)
  options = options or {}

  local client = {
    messages = {},
    popups = {},
    items = {},
    bags = {},
    hooks = {},
    alt = false,
    time = 100,
  }

  local env = setmetatable({}, { __index = _G })
  env._G = env
  env.BetterBagsForeverCore = Core
  env.UIParent = newFrame("Frame", "UIParent", nil)
  env.UIParent:Show()
  env.DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, text)
      table.insert(client.messages, text)
    end,
  }
  env.print = function(...)
    local parts = {}
    for index = 1, select("#", ...) do
      parts[#parts + 1] = tostring((select(index, ...)))
    end
    table.insert(client.messages, table.concat(parts, " "))
  end
  env.GetTime = function()
    return client.time
  end
  env.GetLocale = function()
    return options.locale or "esES"
  end
  env.IsAltKeyDown = function()
    return client.alt == true
  end
  env.SlashCmdList = {}
  env.StaticPopupDialogs = {}
  env.StaticPopup_Show = function(name)
    table.insert(client.popups, name)
  end
  if options.sets then
    env.C_EquipmentSet = {
      GetEquipmentSetIDs = function()
        local ids = {}
        for index = 1, #options.sets do
          ids[#ids + 1] = index
        end
        return ids
      end,
      GetItemIDs = function(setID)
        return options.sets[setID]
      end,
    }
  end

  if options.equipmentSet then
    env.C_EquipmentSet = options.equipmentSet
  end

  env.C_Container = {
    GetContainerItemLink = function(bagId, slotId)
      local bag = client.items[bagId]
      return bag and bag[slotId] or nil
    end,
  }

  -- The client exposes a global update function for the bag frames, and the
  -- addon is allowed to observe it without replacing it.
  env.ContainerFrame_Update = function() end

  env.CreateFrame = function(kind, name, parent)
    local frame = newFrame(kind or "Frame", name, parent)
    if kind == "Frame" and name == nil and parent == nil then
      client.eventFrame = frame
    end
    return frame
  end

  env.hooksecurefunc = function(target, method, handler)
    if type(target) == "string" then
      handler = method
      local original = env[target]
      client.hooks[target] = true
      env[target] = function(...)
        if type(original) == "function" then
          original(...)
        end
        return handler(...)
      end
      return
    end
    local original = target[method]
    target[method] = function(...)
      if type(original) == "function" then
        original(...)
      end
      return handler(...)
    end
  end

  client.env = env

  local chunk = assert(loadfile("addons/BetterBagsForever/main.lua"))
  setfenv(chunk, env)
  chunk()

  local function db()
    return env.BetterBagsForeverDB or {}
  end

  function client.db()
    return db()
  end

  function client.fire(event, ...)
    local frame = client.eventFrame
    assert(frame, "the addon did not create an event frame")
    local handler = frame.scripts.OnEvent
    assert(handler, "the addon did not register an OnEvent script")
    handler(frame, event, ...)
  end

  function client.login()
    client.fire("ADDON_LOADED", "BetterBagsForever")
    client.fire("PLAYER_LOGIN")
  end

  --- Advances the frame clock, so the throttle of the addon lets a scan run.
  function client.tick(seconds)
    local frame = client.eventFrame
    local handler = frame and frame.scripts.OnUpdate
    if handler then
      client.time = client.time + (seconds or 0.6)
      handler(frame, seconds or 0.6)
    end
  end

  --- The client opens a bag: the bag frame and its buttons did not exist
  --- before this point.
  function client.openBag(bagId)
    local frame = newFrame("Frame", "ContainerFrame" .. bagId, env.UIParent)
    frame:SetID(bagId)
    frame:Show()
    table.insert(env.UIParent.children, frame)
    client.bags[bagId] = frame
    return frame
  end

  --- Adds one item to a slot of an open bag and returns its button.
  function client.addItem(bagId, slotId, itemId, itemName)
    local bag = client.bags[bagId]
    assert(bag, "open the bag before adding items to it")

    local button = newFrame("Button", bag.name .. "Item" .. slotId, bag)
    table.insert(bag.children, button)
    button.GetBagID = function()
      return bagId
    end
    button.GetSlotID = function()
      return slotId
    end
    -- The client of Forever hands the bag and the slot through the accessors,
    -- so the frame id of a slot button is not the slot.
    button.id = 0
    button.gameCalls = {}
    button.setScriptCalls = {}

    local setScript = button.SetScript
    button.SetScript = function(self, scriptName, handler)
      self.setScriptCalls[scriptName] = (self.setScriptCalls[scriptName] or 0) + 1
      setScript(self, scriptName, handler)
    end

    -- The scripts the client had already put on the button.
    button:SetScript("OnClick", function(self, mouseButton)
      table.insert(self.gameCalls, mouseButton or "LeftButton")
    end)
    button:SetScript("OnDragStart", function(self)
      table.insert(self.gameCalls, "drag")
    end)
    button:SetScript("OnEnter", function(self)
      table.insert(self.gameCalls, "enter")
    end)

    client.items[bagId] = client.items[bagId] or {}
    client.items[bagId][slotId] = string.format(
      "|cffffffff|Hitem:%d::::::::12:::::|h[%s]|h|r", itemId, itemName or "Item")

    return button
  end

  --- The client repopulates a bag, which is when it refreshes the scripts of
  --- the buttons it already had.
  function client.updateBag(bagId)
    local bag = client.bags[bagId]
    assert(bag, "the bag is not open")
    env.ContainerFrame_Update(bag)
  end

  function client.click(button, mouseButton)
    local handler = button.scripts.OnClick
    assert(handler, "the button has no click handler")
    handler(button, mouseButton or "LeftButton")
  end

  function client.lastMessage()
    return client.messages[#client.messages]
  end

  function client.slash(message)
    local handler = env.SlashCmdList.BETTERBAGS
    assert(handler, "the addon did not register its slash command")
    handler(message)
  end

  return client
end

local function markerShown(button, field)
  local marker = button[field]
  return marker ~= nil and marker:IsShown() == true
end

local ARMOR = "Interface\\Icons\\INV_Chest_Plate01"
local CROSS = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"

--- Specs --------------------------------------------------------------------

describe("Better Bags Forever client: wrapping the bag buttons", function()
  it("wraps the buttons of a bag the player opens after logging in", function()
    local client = loadClient()
    client.login()

    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    assert_equal(2, button.setScriptCalls.OnClick,
      "the addon must replace the click script of the button once")
    assert_true(button.scripts.OnClick ~= nil)
  end)

  it("wraps the buttons of a bag the client opens without announcing it", function()
    local client = loadClient()
    client.login()

    client.openBag(2)
    local button = client.addItem(2, 1, 5512, "Healthstone")
    client.tick(2.1)

    assert_equal(2, button.setScriptCalls.OnClick,
      "the periodic rescan must find the buttons of an open bag")
  end)

  it("wraps every button once, however often the bag is refreshed", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 1, 5512, "Healthstone")

    client.updateBag(1)
    client.updateBag(1)
    client.updateBag(1)
    client.tick(0.6)
    client.tick(0.6)

    assert_equal(2, button.setScriptCalls.OnClick,
      "the addon must not keep re-installing its wrapper")
  end)
end)

describe("Better Bags Forever client: alt+click", function()
  it("locks the item in the slot the click lands on", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")

    assert_true(client.db().locks[5512] == true,
      "alt+click must lock the item of the clicked slot")
    assert_equal(0, #button.gameCalls,
      "the game handler must not run when the click only toggles the lock")
  end)

  it("marks the locked slot with the red cross and no red frame", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")

    assert_true(markerShown(button, "__bbfLockIcon"),
      "a locked item must carry the red cross")
    assert_equal(CROSS, button.__bbfLockIcon.texturePath)
    assert_equal("TOPRIGHT", button.__bbfLockIcon.point[1])
    assert_nil(button.__bbfBorder, "the cross replaces the four red borders")
  end)

  it("unlocks the item and removes the red cross", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")
    client.click(button, "LeftButton")

    assert_false(client.db().locks[5512] == true)
    assert_false(markerShown(button, "__bbfLockIcon"))
  end)

  it("tells the player what happened", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")

    assert_true(client.lastMessage():find("bloqueado", 1, true) ~= nil,
      "the player must read the new state of the item")
  end)

  it("lets the click through when the slot holds nothing readable", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)
    client.items[1][3] = nil

    client.alt = true
    client.click(button, "LeftButton")

    assert_table_equal({ "LeftButton" }, button.gameCalls)
  end)
end)

describe("Better Bags Forever client: the protected gestures", function()
  it("lets a plain click use the item", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = false
    client.click(button, "LeftButton")

    assert_table_equal({ "LeftButton" }, button.gameCalls)
  end)

  it("asks before the right click of a locked item", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")
    button.gameCalls = {}

    client.alt = false
    client.click(button, "RightButton")

    assert_equal("BETTER_BAGS_FOREVER_CONFIRM", client.popups[1])
    assert_equal(0, #button.gameCalls, "the game gesture waits for the answer")

    client.env.StaticPopupDialogs.BETTER_BAGS_FOREVER_CONFIRM.OnAccept()

    assert_table_equal({ "RightButton" }, button.gameCalls)
  end)

  it("asks with the wording Sergio asked for", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")
    client.alt = false
    client.click(button, "RightButton")

    local text = client.env.StaticPopupDialogs.BETTER_BAGS_FOREVER_CONFIRM.text
    assert_true(text:find("El objeto está bloqueado, seguro que quieres seguir con esta acción?",
      1, true) ~= nil, "the modal must keep the exact wording")
  end)

  it("drops the deferred gesture when the player says no", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")
    button.gameCalls = {}
    client.alt = false
    client.click(button, "RightButton")

    client.env.StaticPopupDialogs.BETTER_BAGS_FOREVER_CONFIRM.OnCancel()

    assert_equal(0, #button.gameCalls, "nothing happens when the answer is no")
  end)

  it("asks before throwing a locked item on the ground", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")
    button.gameCalls = {}

    button.scripts.OnDragStart(button)

    assert_equal("BETTER_BAGS_FOREVER_CONFIRM", client.popups[1])
    assert_equal(0, #button.gameCalls)
  end)
end)

describe("Better Bags Forever client: loading", function()
  it("tells the player once how to lock an item", function()
    local client = loadClient()
    client.login()

    local hint = client.messages[#client.messages]
    assert_true(hint:find("Alt", 1, true) ~= nil, "the login hint must mention alt+click")

    client.fire("PLAYER_LOGIN")
    assert_equal(hint, client.messages[#client.messages])
  end)

  it("answers the slash command with the state of the addon", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    client.slash("debug")

    local report = table.concat(client.messages, "\n")
    assert_true(report:find("buttons", 1, true) ~= nil,
      "the debug report must count the bag buttons it found")
  end)

  it("rescans the bags on demand", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")

    client.slash("scan")

    assert_true(button.scripts.OnClick ~= nil)
    assert_equal(2, button.setScriptCalls.OnClick)
  end)

  it("locks the item under the cursor when the command has no argument", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 3, 5512, "Healthstone")
    client.updateBag(1)

    button.scripts.OnEnter(button)
    button.gameCalls = {}
    client.slash("")

    assert_true(client.db().locks[5512] == true)
  end)
end)

describe("Better Bags Forever client: the equipment sets", function()
  it("puts the armor on an item of a saved set", function()
    local client = loadClient({ sets = { { 168185, 168187 } } })
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 1, 168185, "Devout Mantle")
    client.updateBag(1)

    assert_true(markerShown(button, "__bbfSetIcon"),
      "an item of a saved set must carry the armor")
    assert_equal(ARMOR, button.__bbfSetIcon.texturePath)
    assert_equal("TOPRIGHT", button.__bbfSetIcon.point[1])
    assert_false(markerShown(button, "__bbfLockIcon"))
  end)

  it("leaves an item that is in no saved set unmarked", function()
    local client = loadClient({ sets = { { 168187 } } })
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 1, 168185, "Devout Mantle")
    client.updateBag(1)

    assert_false(markerShown(button, "__bbfSetIcon"))
  end)

  it("moves the armor to the top left when the item is locked as well", function()
    local client = loadClient({ sets = { { 168185 } } })
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 1, 168185, "Devout Mantle")
    client.updateBag(1)

    client.alt = true
    client.click(button, "LeftButton")

    assert_true(markerShown(button, "__bbfSetIcon"))
    assert_true(markerShown(button, "__bbfLockIcon"))
    assert_equal("TOPLEFT", button.__bbfSetIcon.point[1],
      "the armor must step aside so the cross keeps the top right corner")
    assert_equal("TOPRIGHT", button.__bbfLockIcon.point[1])
  end)

  it("leaves the bags untouched when the client has no equipment manager", function()
    local client = loadClient()
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 1, 168185, "Devout Mantle")
    client.updateBag(1)

    assert_false(markerShown(button, "__bbfSetIcon"))
  end)

  it("reads the sets again when the player saves one", function()
    local options = { sets = {} }
    local client = loadClient(options)
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 1, 168185, "Devout Mantle")
    client.updateBag(1)

    assert_false(markerShown(button, "__bbfSetIcon"))

    options.sets = { { 168185 } }
    client.fire("EQUIPMENT_SETS_CHANGED")

    assert_true(markerShown(button, "__bbfSetIcon"),
      "the marker must follow a set the player saved after logging in")
  end)

  it("keeps working when the equipment manager raises", function()
    local client = loadClient({
      equipmentSet = {
        GetEquipmentSetIDs = function()
          error("the client refused to list the sets")
        end,
        GetItemIDs = function()
          error("the client refused to list the items")
        end,
      },
    })
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 1, 168185, "Devout Mantle")
    client.updateBag(1)

    assert_false(markerShown(button, "__bbfSetIcon"),
      "a raising equipment manager must not paint an armor the addon cannot trust")
  end)

  it("ignores an equipment manager that answers with something else", function()
    local client = loadClient({
      equipmentSet = {
        GetEquipmentSetIDs = function()
          return "not a table"
        end,
        GetItemIDs = function()
          return 42
        end,
      },
    })
    client.login()
    client.openBag(1)
    local button = client.addItem(1, 1, 168185, "Devout Mantle")
    client.updateBag(1)

    assert_false(markerShown(button, "__bbfSetIcon"),
      "an answer that is not a list of ids must not become a set")
  end)
end)

describe("Better Bags Forever client: the rename", function()
  it("adopts the locks saved under the old name", function()
    local client = loadClient()
    client.env.BaglockDB = { locks = { [5512] = true } }
    client.login()

    assert_true(client.db().locks[5512] == true,
      "a lock made before the rename must survive it")
    assert_true(client.env.BetterBagsForeverDB == client.env.BaglockDB)
  end)
end)
