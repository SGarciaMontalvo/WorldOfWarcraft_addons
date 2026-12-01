-- Specs for the pure core of the Priest Guide addon.
--
-- The guide itself lives in `tools/wiki/` and is regenerated into
-- `addons/PriestGuide/data.lua`. These specs cover what the addon does with
-- that data: searching it, resolving the zone the player enters and turning a
-- place into the blocks the window paints.

local Core = dofile("addons/PriestGuide/core.lua")

describe("Core.Text.normalize", function()
  it("lowercases and strips the accents the guide is written with", function()
    assert_equal("paramos del oeste", Core.Text.normalize("Páramos del Oeste"))
    assert_equal("sima ignea", Core.Text.normalize("Sima Ígnea"))
    assert_equal("arathi", Core.Text.normalize("ARATHI"))
    assert_equal("nino", Core.Text.normalize("Niño"))
  end)

  it("collapses the whitespace of a title", function()
    assert_equal("las minas", Core.Text.normalize("  Las   Minas  "))
  end)

  it("reads a missing value as empty", function()
    assert_equal("", Core.Text.normalize(nil))
    assert_equal("", Core.Text.normalize(42))
  end)
end)

describe("Core.Text.contains", function()
  it("finds an unaccented fragment inside accented text", function()
    assert_true(Core.Text.contains("Páramos del Oeste", "paramos"))
  end)

  it("treats an empty needle as a match", function()
    assert_true(Core.Text.contains("lo que sea", ""))
    assert_true(Core.Text.contains("lo que sea", nil))
  end)

  it("does not match what is not there", function()
    assert_false(Core.Text.contains("Sima Ígnea", "arathi"))
  end)
end)

describe("Core.Index", function()
  local data = {
    pages = {
      { key = "portada", title = "Portada", blocks = { { kind = "p", text = "Bienvenido a la guía" } } },
    },
    dungeons = {
      ["sima-ignea"] = {
        key = "sima-ignea", name = "Sima Ígnea", level = "13–18", zone = "Orgrimmar",
        intro = "Cavernas trogloditas bajo Orgrimmar.",
        bosses = { { name = "Bazzalan", advice = "Veneno y golpes rápidos" } },
        tips = { "Practica aquí las barras de magia" },
      },
    },
    battlegrounds = {
      ["cuenca-arathi"] = { key = "cuenca-arathi", name = "Cuenca de Arathi", zone = "Tierras Altas de Arathi" },
    },
    byZone = { Orgrimmar = "sima-ignea", ["Tierras Altas de Arathi"] = "cuenca-arathi" },
  }

  it("indexes the pages, the dungeons and the battlegrounds", function()
    local index = Core.Index.build(data)
    assert_equal(3, #index.entries)
  end)

  it("finds a dungeon by its name without accents", function()
    local index = Core.Index.build(data)
    local hits = Core.Index.search(index, "sima ignea")
    assert_equal(1, #hits)
    assert_equal("sima-ignea", hits[1].key)
    assert_equal("dungeon", hits[1].kind)
  end)

  it("finds a place by the name of one of its bosses", function()
    local index = Core.Index.build(data)
    local hits = Core.Index.search(index, "bazzalan")
    assert_equal(1, #hits)
    assert_equal("sima-ignea", hits[1].key)
  end)

  it("puts a title match before a body match", function()
    local index = Core.Index.build(data)
    local hits = Core.Index.search(index, "arathi")
    assert_equal("cuenca-arathi", hits[1].key)
  end)

  it("returns everything, ordered by title, for an empty query", function()
    local index = Core.Index.build(data)
    local hits = Core.Index.search(index, "")
    assert_equal(3, #hits)
    assert_equal("Cuenca de Arathi", hits[1].title)
  end)

  it("caps the results when a limit is given", function()
    local index = Core.Index.build(data)
    assert_equal(2, #Core.Index.search(index, "", 2))
  end)

  it("survives a client without data", function()
    local index = Core.Index.build(nil)
    assert_equal(0, #index.entries)
    assert_equal(0, #Core.Index.search(index, "sima"))
    assert_equal(0, #Core.Index.search(nil, "sima"))
  end)
end)

describe("Core.Zone.resolve", function()
  local byZone = { Orgrimmar = "sima-ignea", ["Páramos del Oeste"] = "minas-muerte" }

  it("resolves the zone the client reports", function()
    assert_equal("sima-ignea", Core.Zone.resolve(byZone, { "Orgrimmar" }))
  end)

  it("resolves an accented zone whatever the accents of the client", function()
    assert_equal("minas-muerte", Core.Zone.resolve(byZone, { "Paramos del Oeste" }))
    assert_equal("minas-muerte", Core.Zone.resolve(byZone, { "Páramos del Oeste" }))
  end)

  it("takes the first candidate the guide knows", function()
    assert_equal("minas-muerte", Core.Zone.resolve(byZone, { "Partida", "Páramos del Oeste" }))
  end)

  it("has no answer for a zone the guide does not cover", function()
    assert_nil(Core.Zone.resolve(byZone, { "Tanaris" }))
    assert_nil(Core.Zone.resolve(nil, { "Orgrimmar" }))
    assert_nil(Core.Zone.resolve(byZone, nil))
  end)
end)

describe("Core.Place", function()
  local place = {
    key = "sima-ignea", name = "Sima Ígnea", level = "13–18", zone = "Orgrimmar", faction = "Horda",
    intro = "Cavernas trogloditas bajo Orgrimmar.",
    bosses = { { name = "Bazzalan", advice = "Veneno y golpes rápidos" }, { name = "Jergosh" } },
    tips = { "Practica aquí las barras de magia" },
  }

  it("builds the subtitle from the fields the place has", function()
    assert_equal("13–18 · Orgrimmar · Horda", Core.Place.subtitle(place))
    assert_equal("13–18", Core.Place.subtitle({ level = "13–18" }))
    assert_equal("", Core.Place.subtitle(nil))
  end)

  it("turns a place into the blocks the window paints", function()
    local blocks = Core.Place.blocks(place)
    assert_equal("p", blocks[1].kind)
    assert_equal("Jefes", blocks[2].text)
    assert_equal("li", blocks[3].kind)
    assert_equal("Bazzalan: Veneno y golpes rápidos", blocks[3].text)
    assert_equal("Jergosh", blocks[4].text)
    assert_equal("Consejo", blocks[5].text)
    assert_equal("Practica aquí las barras de magia", blocks[6].text)
  end)

  it("has no blocks for no place", function()
    assert_equal(0, #Core.Place.blocks(nil))
  end)

  it("finds a place in either collection", function()
    local data = { dungeons = { ["a"] = { name = "A" } }, battlegrounds = { ["b"] = { name = "B" } } }
    assert_equal("A", Core.Place.get(data, "a").name)
    assert_equal("B", Core.Place.get(data, "b").name)
    assert_nil(Core.Place.get(data, "c"))
    assert_nil(Core.Place.get(nil, "a"))
  end)
end)

describe("Core.Route", function()
  local data = {
    pages = {
      { key = "portada", title = "Portada", nav = "Portada", blocks = { { kind = "p", text = "Bienvenido" } } },
      { key = "duelos", title = "Duelos", nav = "Duelos", blocks = { { kind = "p", text = "Cómo ganar un duelo" } } },
    },
    dungeons = {
      ["sima-ignea"] = { key = "sima-ignea", name = "Sima Ígnea", level = "13–18", zone = "Orgrimmar", intro = "Cavernas." },
    },
  }
  local index = Core.Index.build(data)

  it("routes a message to the page whose title it matches", function()
    local hit = Core.Route.resolve(index, "duelos")
    assert_not_nil(hit)
    assert_equal("duelos", hit["key"])
    assert_equal("page", hit["kind"])
  end)

  it("routes a message to the place whose name it matches", function()
    local hit = Core.Route.resolve(index, "sima")
    assert_equal("sima-ignea", hit["key"])
    assert_equal("dungeon", hit["kind"])
  end)

  it("keeps the page a place would otherwise shadow", function()
    assert_equal("portada", Core.Route.resolve(index, "bienvenido")["key"])
  end)

  it("has no route for what the guide does not carry", function()
    assert_nil(Core.Route.resolve(index, "tanaris"))
    assert_nil(Core.Route.resolve(nil, "sima"))
  end)
end)
