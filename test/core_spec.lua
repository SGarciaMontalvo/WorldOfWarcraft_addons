-- Specs for the pure core of the FelWatch addon.
-- The core holds every piece of logic that does not need the WoW client, so it
-- can be exercised with a plain Lua 5.1 interpreter (the same dialect the game
-- embeds). Run with: tools/test/run.sh

local Core = dofile("addons/FelWatch/core.lua")

describe("Core.formatDuration", function()
  it("renders zero as seconds", function()
    assert_equal("0s", Core.formatDuration(0))
  end)

  it("renders sub-minute durations in seconds", function()
    assert_equal("59s", Core.formatDuration(59))
  end)

  it("renders whole minutes without seconds", function()
    assert_equal("1m", Core.formatDuration(60))
  end)

  it("renders minutes with padded seconds", function()
    assert_equal("1m 01s", Core.formatDuration(61))
  end)

  it("renders hours with padded minutes", function()
    assert_equal("1h 00m", Core.formatDuration(3600))
  end)

  it("renders hours, minutes and seconds together", function()
    assert_equal("1h 01m 01s", Core.formatDuration(3661))
  end)

  it("clamps negative durations to zero", function()
    assert_equal("0s", Core.formatDuration(-5))
  end)

  it("treats a nil duration as zero", function()
    assert_equal("0s", Core.formatDuration(nil))
  end)
end)

describe("Core.formatNumber", function()
  it("groups thousands with the given separator", function()
    assert_equal("1.234.567", Core.formatNumber(1234567, "."))
  end)

  it("uses a comma separator when asked", function()
    assert_equal("1,234,567", Core.formatNumber(1234567, ","))
  end)

  it("leaves small numbers untouched", function()
    assert_equal("42", Core.formatNumber(42, "."))
  end)

  it("rounds gold to whole units", function()
    assert_equal("1.235", Core.formatNumber(1234.6, "."))
  end)
end)

describe("Core.formatPercent", function()
  it("renders one decimal", function()
    assert_equal("12.3%", Core.formatPercent(12.34))
  end)

  it("renders zero", function()
    assert_equal("0.0%", Core.formatPercent(0))
  end)

  it("caps at one hundred", function()
    assert_equal("100.0%", Core.formatPercent(140))
  end)
end)

describe("Core.xpPercent", function()
  it("computes the percentage of a level", function()
    assert_equal(50.0, Core.xpPercent(500, 1000))
  end)

  it("returns zero when there is no maximum xp", function()
    assert_equal(0, Core.xpPercent(500, 0))
  end)

  it("never returns a negative percentage", function()
    assert_equal(0, Core.xpPercent(-10, 1000))
  end)
end)

describe("Core.Secret", function()
  it("keeps a plain value untouched", function()
    assert_equal("Shadow Bolt", Core.Secret.text("Shadow Bolt", "fallback"))
  end)

  it("replaces a secret value with the fallback", function()
    local previous = _G.issecretvalue
    _G.issecretvalue = function(value)
      return value == "secret-value"
    end
    assert_equal("fallback", Core.Secret.text("secret-value", "fallback"))
    _G.issecretvalue = previous
  end)

  it("is safe when the client has no issecretvalue function", function()
    local previous = _G.issecretvalue
    _G.issecretvalue = nil
    assert_equal("plain", Core.Secret.text("plain", "fallback"))
    _G.issecretvalue = previous
  end)
end)

describe("Core.ItemRegistry", function()
  it("adds a tracked item", function()
    local registry = Core.ItemRegistry.new()
    assert_true(registry:add(5512, "Healthstone"))
    assert_equal(1, #registry:list())
  end)

  it("rejects a non positive item id", function()
    local registry = Core.ItemRegistry.new()
    assert_false(registry:add(0, "Nope"))
    assert_false(registry:add(-3, "Nope"))
  end)

  it("rejects a duplicated item id", function()
    local registry = Core.ItemRegistry.new()
    registry:add(5512, "Healthstone")
    assert_false(registry:add(5512, "Healthstone again"))
    assert_equal(1, #registry:list())
  end)

  it("sanitizes the label", function()
    local registry = Core.ItemRegistry.new()
    registry:add(5512, "  Health\nstone  ")
    assert_equal("Health stone", registry:list()[1].label)
  end)

  it("removes an item", function()
    local registry = Core.ItemRegistry.new()
    registry:add(5512, "Healthstone")
    assert_true(registry:remove(5512))
    assert_equal(0, #registry:list())
  end)

  it("reports a missing item on remove", function()
    local registry = Core.ItemRegistry.new()
    assert_false(registry:remove(9999))
  end)

  it("lists items sorted by id", function()
    local registry = Core.ItemRegistry.new()
    registry:add(5512, "Healthstone")
    registry:add(11730, "Major Healthstone")
    registry:add(5510, "Greater Healthstone")
    local ids = {}
    for index, entry in ipairs(registry:list()) do
      ids[index] = entry.id
    end
    assert_table_equal({ 5510, 5512, 11730 }, ids)
  end)
end)

describe("Core.Session", function()
  it("reports the elapsed time", function()
    local session = Core.Session.new(100)
    assert_equal(0, session:elapsed(100))
    assert_equal(65, session:elapsed(165))
  end)

  it("counts deaths", function()
    local session = Core.Session.new(100)
    session:recordDeath(150)
    assert_equal(1, session:deaths())
  end)

  it("never reports negative elapsed time when the clock goes backwards", function()
    local session = Core.Session.new(100)
    assert_equal(0, session:elapsed(50))
  end)

  it("resets the clock and the deaths", function()
    local session = Core.Session.new(100)
    session:recordDeath(150)
    session:reset(200)
    assert_equal(0, session:deaths())
    assert_equal(0, session:elapsed(200))
  end)
end)

describe("Core.locale", function()
  it("picks spanish for spanish locales", function()
    assert_equal("es", Core.locale.pick("esES"))
    assert_equal("es", Core.locale.pick("esMX"))
  end)

  it("picks english for english locales", function()
    assert_equal("en", Core.locale.pick("enUS"))
  end)

  it("falls back to english for unknown locales", function()
    assert_equal("en", Core.locale.pick("frFR"))
  end)

  it("falls back to english for a missing locale", function()
    assert_equal("en", Core.locale.pick(nil))
  end)
end)

describe("Core.strings", function()
  it("returns english strings by default", function()
    local strings = Core.strings("en")
    assert_not_nil(strings.session)
  end)

  it("returns spanish strings for the es locale", function()
    local strings = Core.strings("es")
    assert_not_nil(strings.session)
  end)

  it("keeps the same keys in every language", function()
    local english = Core.strings("en")
    local spanish = Core.strings("es")
    local englishKeys = {}
    for key in pairs(english) do
      englishKeys[key] = true
    end
    for key in pairs(spanish) do
      assert_true(englishKeys[key] ~= nil, "missing english key: " .. key)
    end
    for key in pairs(englishKeys) do
      assert_not_nil(spanish[key], "missing spanish key: " .. key)
    end
  end)
end)
