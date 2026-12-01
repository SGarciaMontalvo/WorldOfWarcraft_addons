-- Specs for the data the build emits for the Priest Guide addon.
--
-- `addons/PriestGuide/data.lua` is generated from `tools/wiki/` by
-- `tools/build_wiki.py`, so these specs are the contract between the two: if
-- the emitter changes shape, the suite says so before the client does.

local Core = dofile("addons/PriestGuide/core.lua")

local function loadData()
  local chunk = assert(loadfile("addons/PriestGuide/data.lua"),
    "addons/PriestGuide/data.lua is missing: run python3 tools/build_wiki.py")
  chunk()
  return PriestGuideData
end

describe("PriestGuideData", function()
  local data = loadData()

  it("targets the client line the guide was written for", function()
    assert_equal("1.60.1", data.version)
    assert_not_nil(data.generated)
  end)

  it("carries every page of the guide, in order, with blocks", function()
    assert_equal(11, #data.pages)
    for _, page in ipairs(data.pages) do
      assert_not_nil(page.key)
      assert_not_nil(page.title)
      assert_not_nil(page.nav)
      assert_true(#page.blocks > 0, page.key .. " has no blocks")
    end
  end)

  it("carries the 28 dungeons and the 4 battlegrounds", function()
    local dungeons, battlegrounds = 0, 0
    for _ in pairs(data.dungeons) do dungeons = dungeons + 1 end
    for _ in pairs(data.battlegrounds) do battlegrounds = battlegrounds + 1 end
    assert_equal(28, dungeons)
    assert_equal(4, battlegrounds)
  end)

  it("gives every dungeon the fields the window paints", function()
    for key, place in pairs(data.dungeons) do
      assert_equal(key, place.key)
      assert_not_nil(place.name, key .. " has no name")
      assert_not_nil(place.level, key .. " has no level")
      assert_not_nil(place.intro, key .. " has no intro")
    end
  end)

  it("resolves the zone and the name of a dungeon to its key", function()
    assert_equal("sima-ignea", data.byZone["Orgrimmar"])
    assert_equal("minas-muerte", data.byZone["Páramos del Oeste"])
    assert_equal("minas-muerte", data.byZone["Las Minas de la Muerte"])
  end)

  it("points every zone at a place the guide has", function()
    for zone, key in pairs(data.byZone) do
      assert_not_nil(Core.Place.get(data, key), zone .. " points at " .. key)
    end
  end)

  it("searches the real guide by a boss name", function()
    local hits = Core.Index.search(Core.Index.build(data), "bazzalan")
    assert_equal(1, #hits)
    assert_equal("sima-ignea", hits[1].key)
  end)

  it("has no leftover markup in the blocks", function()
    for _, page in ipairs(data.pages) do
      for _, block in ipairs(page.blocks) do
        assert_nil(block.text:find("<", 1, true), page.key .. " still carries markup")
      end
    end
  end)
end)
