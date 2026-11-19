-- Specs for the pure core of the InnerReminder addon.
--
-- Inner Fire in WoW: Forever is a self buff with no cooldown: 6 ranks learned
-- from level 12, it adds armor, carries 20 charges that every hit consumes and
-- lasts 10 minutes. There is no timer to watch, so the only question the addon
-- has to answer is "is the buff on me right now?".

local Core = dofile("addons/InnerReminder/core.lua")

describe("Core.Reminder.decide", function()
  it("stays hidden when the player does not know the spell", function()
    local decision = Core.Reminder.decide({ known = false, buffActive = false })
    assert_equal("hidden", decision.mode)
    assert_false(decision.visible)
    assert_false(decision.nag)
  end)

  it("shows the active state when the buff is up", function()
    local decision = Core.Reminder.decide({ known = true, buffActive = true })
    assert_equal("active", decision.mode)
    assert_true(decision.visible)
    assert_false(decision.nag)
  end)

  it("nags when the buff is missing", function()
    local decision = Core.Reminder.decide({ known = true, buffActive = false })
    assert_equal("missing", decision.mode)
    assert_true(decision.visible)
    assert_true(decision.nag)
  end)

  it("does not nag when the state cannot be read", function()
    local decision = Core.Reminder.decide({ known = true, buffActive = nil })
    assert_equal("unknown", decision.mode)
    assert_true(decision.visible)
    assert_false(decision.nag)
  end)

  it("keeps the missing state when the charges are unknown", function()
    local decision = Core.Reminder.decide({ known = true, buffActive = false, charges = nil })
    assert_equal("missing", decision.mode)
    assert_true(decision.nag)
  end)

  it("does not nag a player who does not know the spell even without state", function()
    local decision = Core.Reminder.decide({ known = false, buffActive = nil })
    assert_equal("hidden", decision.mode)
    assert_false(decision.nag)
  end)
end)

describe("Core.Reminder.formatCharges", function()
  it("renders charges over the maximum", function()
    assert_equal("12/20", Core.Reminder.formatCharges(12, 20))
  end)

  it("renders zero charges", function()
    assert_equal("0/20", Core.Reminder.formatCharges(0, 20))
  end)

  it("returns nothing when the charges are unknown", function()
    assert_nil(Core.Reminder.formatCharges(nil, 20))
  end)

  it("returns nothing when there is no maximum", function()
    assert_nil(Core.Reminder.formatCharges(12, nil))
  end)
end)

describe("Core.Reminder.formatRemaining", function()
  it("renders whole minutes", function()
    assert_equal("10m", Core.Reminder.formatRemaining(600))
  end)

  it("renders minutes and seconds", function()
    assert_equal("9m 30s", Core.Reminder.formatRemaining(570))
  end)

  it("renders seconds under a minute", function()
    assert_equal("45s", Core.Reminder.formatRemaining(45))
  end)

  it("returns nothing for an unknown remaining time", function()
    assert_nil(Core.Reminder.formatRemaining(nil))
  end)
end)

describe("Core.Reminder.shouldNotify", function()
  it("notifies when the buff just went missing", function()
    assert_true(Core.Reminder.shouldNotify("active", "missing", 100, nil, 5))
  end)

  it("does not notify twice while it keeps missing", function()
    assert_false(Core.Reminder.shouldNotify("missing", "missing", 100, nil, 5))
  end)

  it("does not notify when the buff came back", function()
    assert_false(Core.Reminder.shouldNotify("missing", "active", 100, nil, 5))
  end)

  it("does not notify again inside the minimum interval", function()
    assert_false(Core.Reminder.shouldNotify("active", "missing", 103, 100, 5))
  end)

  it("notifies again once the interval has passed", function()
    assert_true(Core.Reminder.shouldNotify("active", "missing", 120, 100, 5))
  end)

  it("notifies when an unknown state becomes a missing one", function()
    assert_true(Core.Reminder.shouldNotify("unknown", "missing", 100, nil, 5))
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

  it("has a label for every reminder mode", function()
    local strings = Core.strings("es")
    assert_not_nil(strings.missing)
    assert_not_nil(strings.active)
    assert_not_nil(strings.unknown)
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
