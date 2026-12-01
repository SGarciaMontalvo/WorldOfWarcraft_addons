-- Specs for the pure core of the Better Bags Forever addon.
--
-- Better Bags Forever protects items in the bags: the player marks an item as
-- locked and the addon puts a confirmation modal in front of the destructive
-- actions on it (selling it at a vendor, throwing it away). The core holds the
-- lock registry, the item link parsing and the decision about what a click or a
-- drag means, so all of it can be checked without the game.

local Core = dofile("addons/BetterBagsForever/core.lua")

describe("Core.Lock", function()
  it("reports an item as unlocked when the registry is empty", function()
    assert_false(Core.Lock.isLocked({}, 5512))
  end)

  it("reports an item as locked once it is registered", function()
    local locks = {}
    Core.Lock.setLocked(locks, 5512, true)
    assert_true(Core.Lock.isLocked(locks, 5512))
  end)

  it("locks and unlocks an item", function()
    local locks = {}
    assert_true(Core.Lock.setLocked(locks, 5512, true))
    assert_false(Core.Lock.setLocked(locks, 5512, false))
    assert_false(Core.Lock.isLocked(locks, 5512))
  end)

  it("toggles an item between locked and unlocked", function()
    local locks = {}
    assert_true(Core.Lock.toggle(locks, 5512))
    assert_true(Core.Lock.isLocked(locks, 5512))
    assert_false(Core.Lock.toggle(locks, 5512))
    assert_false(Core.Lock.isLocked(locks, 5512))
  end)

  it("keeps the locks of different items apart", function()
    local locks = {}
    Core.Lock.setLocked(locks, 5512, true)
    assert_false(Core.Lock.isLocked(locks, 168185))
  end)

  it("ignores an item id that is not a number", function()
    local locks = {}
    assert_false(Core.Lock.setLocked(locks, "not an id", true))
    assert_false(Core.Lock.isLocked(locks, nil))
    assert_equal(0, Core.Lock.count(locks))
  end)

  it("counts the locked items", function()
    local locks = {}
    Core.Lock.setLocked(locks, 5512, true)
    Core.Lock.setLocked(locks, 168185, true)
    assert_equal(2, Core.Lock.count(locks))
  end)

  it("lists the locked item ids in ascending order", function()
    local locks = {}
    Core.Lock.setLocked(locks, 168185, true)
    Core.Lock.setLocked(locks, 5512, true)
    assert_table_equal({ 5512, 168185 }, Core.Lock.list(locks))
  end)

  it("survives a missing registry", function()
    assert_false(Core.Lock.isLocked(nil, 5512))
    assert_equal(0, Core.Lock.count(nil))
    assert_table_equal({}, Core.Lock.list(nil))
  end)
end)

describe("Core.Link", function()
  it("reads the item id out of a container item link", function()
    local link = "|Hitem:5512:0:1234:5678:0|h[Piedra de Salud]|h"
    assert_equal(5512, Core.Link.parseItemId(link))
  end)

  it("reads the item name out of a container item link", function()
    local link = "|Hitem:5512:0:1234:5678:0|h[Piedra de Salud]|h"
    assert_equal("Piedra de Salud", Core.Link.parseItemName(link))
  end)

  it("returns nothing for a link it cannot read", function()
    assert_nil(Core.Link.parseItemId(nil))
    assert_nil(Core.Link.parseItemId("not a link"))
    assert_nil(Core.Link.parseItemName(nil))
    assert_nil(Core.Link.parseItemName("|Hitem:5512:0|h"))
  end)

  it("reads the id of an item without a name", function()
    local link = "|Hitem:5512:0|h"
    assert_equal(5512, Core.Link.parseItemId(link))
    assert_nil(Core.Link.parseItemName(link))
  end)
end)

describe("Core.Action.decide", function()
  it("toggles the lock when the shortcut modifier is held", function()
    local decision = Core.Action.decide({
      gesture = "click",
      button = "LeftButton",
      modifier = true,
      locked = false,
    })
    assert_equal("toggle", decision.action)
  end)

  it("toggles the lock of a locked item as well", function()
    local decision = Core.Action.decide({
      gesture = "click",
      button = "LeftButton",
      modifier = true,
      locked = true,
    })
    assert_equal("toggle", decision.action)
  end)

  it("asks before a right click on a locked item", function()
    local decision = Core.Action.decide({
      gesture = "click",
      button = "RightButton",
      locked = true,
    })
    assert_equal("prompt", decision.action)
  end)

  it("lets a right click on an unlocked item through", function()
    local decision = Core.Action.decide({
      gesture = "click",
      button = "RightButton",
      locked = false,
    })
    assert_equal("allow", decision.action)
  end)

  it("lets a left click on a locked item through", function()
    local decision = Core.Action.decide({
      gesture = "click",
      button = "LeftButton",
      locked = true,
    })
    assert_equal("allow", decision.action)
  end)

  it("asks before dragging a locked item", function()
    local decision = Core.Action.decide({
      gesture = "drag",
      locked = true,
    })
    assert_equal("prompt", decision.action)
  end)

  it("lets dragging an unlocked item through", function()
    local decision = Core.Action.decide({
      gesture = "drag",
      locked = false,
    })
    assert_equal("allow", decision.action)
  end)

  it("always allows an action without a context", function()
    local decision = Core.Action.decide(nil)
    assert_equal("allow", decision.action)
  end)
end)

describe("Core.strings", function()
  it("keeps the same keys in every language", function()
    local english = Core.strings("en")
    local spanish = Core.strings("es")
    for key in pairs(spanish) do
      assert_not_nil(english[key], "missing english key: " .. key)
    end
    for key in pairs(english) do
      assert_not_nil(spanish[key], "missing spanish key: " .. key)
    end
  end)

  it("asks with the exact wording Sergio asked for", function()
    assert_equal("El objeto está bloqueado, seguro que quieres seguir con esta acción?",
      Core.strings("es").prompt)
  end)

  it("has a label for every locked state", function()
    local strings = Core.strings("es")
    assert_not_nil(strings.locked)
    assert_not_nil(strings.unlocked)
    assert_not_nil(strings.help)
  end)
end)

describe("Core.locale", function()
  it("picks spanish for spanish locales", function()
    assert_equal("es", Core.locale.pick("esES"))
  end)

  it("falls back to english", function()
    assert_equal("en", Core.locale.pick("frFR"))
  end)
end)

describe("Core.Slot", function()
  it("takes the first bag id it is given", function()
    assert_equal(1, Core.Slot.pickBag(1, 3))
  end)

  it("accepts the backpack and the bank bags as bag ids", function()
    assert_equal(0, Core.Slot.pickBag(0))
    assert_equal(-1, Core.Slot.pickBag(-1))
  end)

  it("skips a bag id that is not a number", function()
    assert_equal(4, Core.Slot.pickBag(nil, "4"))
  end)

  it("has no bag id when no candidate is one", function()
    assert_nil(Core.Slot.pickBag(nil, "bag"))
  end)

  it("takes the slot before the frame id of the button", function()
    assert_equal(3, Core.Slot.pickSlot(3, 0))
  end)

  it("never reads a frame id as a bag slot", function()
    assert_equal(3, Core.Slot.pickSlot(nil, nil, 3))
    assert_equal(3, Core.Slot.pickSlot(0, -1, 3))
  end)

  it("has no slot id when the only candidate is a frame id", function()
    assert_nil(Core.Slot.pickSlot(0, nil))
  end)
end)

describe("Core.Sets", function()
  it("records the item ids of a saved equipment set", function()
    local sets = Core.Sets.build({ { 168185, 168187 } })
    assert_true(Core.Sets.isIn(sets, 168185))
    assert_true(Core.Sets.isIn(sets, 168187))
  end)

  it("keeps an item that belongs to no set out of the registry", function()
    local sets = Core.Sets.build({ { 168185 } })
    assert_false(Core.Sets.isIn(sets, 5512))
  end)

  it("merges several sets into one lookup", function()
    local sets = Core.Sets.build({ { 168185 }, { 168187, 168189 } })
    assert_equal(3, Core.Sets.count(sets))
  end)

  it("ignores an entry that is not an item id", function()
    local sets = Core.Sets.build({ { 168185, "not an id", 0 } })
    assert_equal(1, Core.Sets.count(sets))
    assert_true(Core.Sets.isIn(sets, 168185))
  end)

  it("survives a client that returns nothing", function()
    assert_equal(0, Core.Sets.count(Core.Sets.build(nil)))
    assert_false(Core.Sets.isIn(nil, 168185))
    assert_false(Core.Sets.isIn({}, nil))
  end)
end)

describe("Core.Marker.plan", function()
  it("marks nothing on a plain item", function()
    local plan = Core.Marker.plan(false, false)
    assert_false(plan.set)
    assert_false(plan.locked)
  end)

  it("puts the armor of a set item on the top right corner", function()
    local plan = Core.Marker.plan(true, false)
    assert_true(plan.set)
    assert_equal("TOPRIGHT", plan.setCorner)
  end)

  it("puts the cross of a locked item on the top right corner", function()
    local plan = Core.Marker.plan(false, true)
    assert_true(plan.locked)
  end)

  it("moves the armor to the top left when the item is locked as well", function()
    local plan = Core.Marker.plan(true, true)
    assert_true(plan.set)
    assert_true(plan.locked)
    assert_equal("TOPLEFT", plan.setCorner)
  end)

  it("reads a missing flag as false", function()
    local plan = Core.Marker.plan(nil, nil)
    assert_false(plan.set)
    assert_false(plan.locked)
    assert_equal("TOPRIGHT", Core.Marker.plan(true, nil).setCorner)
  end)
end)
