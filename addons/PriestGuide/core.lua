-- Priest Guide core.
--
-- Shows the priest guide that lives in `tools/wiki/`, regenerated into
-- `addons/PriestGuide/data.lua` by `tools/build_wiki.py`. Nothing here touches
-- the client: the core searches, resolves and lays out the guide as plain
-- blocks, so it can be checked with a plain Lua 5.1 interpreter.

local Core = {}

--- Text ---------------------------------------------------------------------

local ACCENTS = {
  ["á"] = "a", ["à"] = "a", ["ä"] = "a", ["â"] = "a",
  ["é"] = "e", ["è"] = "e", ["ë"] = "e", ["ê"] = "e",
  ["í"] = "i", ["ì"] = "i", ["ï"] = "i", ["î"] = "i",
  ["ó"] = "o", ["ò"] = "o", ["ö"] = "o", ["ô"] = "o",
  ["ú"] = "u", ["ù"] = "u", ["ü"] = "u", ["û"] = "u",
  ["ñ"] = "n", ["ç"] = "c",
  -- Lua 5.1 lowercases byte by byte, so an accented capital survives it:
  -- these are the letters the guide actually starts a title with.
  ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u",
  ["Ü"] = "u", ["Ñ"] = "n", ["Ç"] = "c",
}

Core.Text = {}

--- Lower case, unaccented and single spaced: what the search compares.
--- @param text string|nil
--- @return string
function Core.Text.normalize(text)
  if type(text) ~= "string" then
    return ""
  end
  local lowered = text:lower()
  -- One plain replacement per accented letter: a Lua pattern class works on
  -- bytes, so a class of accented characters would match half of each one.
  for accented, plain in pairs(ACCENTS) do
    lowered = lowered:gsub(accented, plain)
  end
  return (lowered:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

--- @param text string|nil
--- @param needle string|nil already normalized
--- @return boolean
function Core.Text.contains(text, needle)
  if needle == nil or needle == "" then
    return true
  end
  return Core.Text.normalize(text):find(needle, 1, true) ~= nil
end

--- Index --------------------------------------------------------------------

Core.Index = {}

--- The searchable surface of the guide: pages, dungeons and battlegrounds.
--- @param data table the emitted PriestGuideData
--- @return table { entries = { ... } }
function Core.Index.build(data)
  local index = { entries = {} }
  if type(data) ~= "table" then
    return index
  end

  for _, page in ipairs(data.pages or {}) do
    local terms = { page.title or page.key }
    for _, block in ipairs(page.blocks or {}) do
      if block.text then
        terms[#terms + 1] = block.text
      end
    end
    index.entries[#index.entries + 1] = {
      key = page.key,
      kind = "page",
      title = page.title or page.key,
      detail = "Guía",
      terms = terms,
    }
  end

  for _, kind in ipairs({ "dungeons", "battlegrounds" }) do
    local places = data[kind] or {}
    for key, place in pairs(places) do
      local terms = { place.name or key, place.zone or "", place.intro or "" }
      for _, boss in ipairs(place.bosses or {}) do
        terms[#terms + 1] = boss.name or ""
        terms[#terms + 1] = boss.advice or ""
      end
      for _, tip in ipairs(place.tips or {}) do
        terms[#terms + 1] = tip
      end
      index.entries[#index.entries + 1] = {
        key = key,
        kind = kind == "dungeons" and "dungeon" or "battleground",
        title = place.name or key,
        detail = place.zone or place.level or "",
        terms = terms,
      }
    end
  end

  table.sort(index.entries, function(left, right)
    return Core.Text.normalize(left.title) < Core.Text.normalize(right.title)
  end)
  return index
end

--- Entries whose title matches first, then the rest, capped.
--- @param index table
--- @param query string|nil
--- @param limit number|nil
--- @return table ordered list of entries
function Core.Index.search(index, query, limit)
  local wanted = Core.Text.normalize(query)
  local hits = {}
  if type(index) ~= "table" or type(index.entries) ~= "table" then
    return hits
  end

  local byTitle = {}
  local byBody = {}
  for _, entry in ipairs(index.entries) do
    if wanted == "" then
      byTitle[#byTitle + 1] = entry
    elseif Core.Text.contains(entry.title, wanted) then
      byTitle[#byTitle + 1] = entry
    else
      for _, term in ipairs(entry.terms or {}) do
        if Core.Text.contains(term, wanted) then
          byBody[#byBody + 1] = entry
          break
        end
      end
    end
  end

  for _, entry in ipairs(byTitle) do
    hits[#hits + 1] = entry
  end
  for _, entry in ipairs(byBody) do
    hits[#hits + 1] = entry
  end

  if limit and #hits > limit then
    local capped = {}
    for position = 1, limit do
      capped[position] = hits[position]
    end
    return capped
  end
  return hits
end

--- Routing ------------------------------------------------------------------

Core.Route = {}

--- The entry a chat message points at, or nil when the guide has nothing for it.
--- A page and a place are routed the same way: the message is the query.
--- @param index table|nil
--- @param message string|nil
--- @return table|nil
function Core.Route.resolve(index, message)
  if Core.Text.normalize(message) == "" then
    return nil
  end
  local hits = Core.Index.search(index, message, 1)
  return hits[1]
end

--- Zones --------------------------------------------------------------------

Core.Zone = {}

--- The key of the place the client is asking about, if the guide covers it.
--- @param byZone table|nil the emitted index
--- @param candidates table|nil names, most specific first
--- @return string|nil
function Core.Zone.resolve(byZone, candidates)
  if type(byZone) ~= "table" or type(candidates) ~= "table" then
    return nil
  end

  local normalized = {}
  for zone, key in pairs(byZone) do
    normalized[Core.Text.normalize(zone)] = key
  end

  for _, candidate in ipairs(candidates) do
    if type(candidate) == "string" and candidate ~= "" then
      local direct = byZone[candidate]
      if direct then
        return direct
      end
      local match = normalized[Core.Text.normalize(candidate)]
      if match then
        return match
      end
    end
  end
  return nil
end

--- Places -------------------------------------------------------------------

Core.Place = {}

--- @param data table
--- @param key string
--- @return table|nil
function Core.Place.get(data, key)
  if type(data) ~= "table" or type(key) ~= "string" then
    return nil
  end
  return (data.dungeons or {})[key] or (data.battlegrounds or {})[key]
end

--- The subtitle of a place: level, zone and faction, the parts that exist.
--- @param place table|nil
--- @return string
function Core.Place.subtitle(place)
  if type(place) ~= "table" then
    return ""
  end
  local parts = {}
  for _, field in ipairs({ "level", "zone", "faction" }) do
    local value = place[field]
    if type(value) == "string" and value ~= "" then
      parts[#parts + 1] = value
    end
  end
  return table.concat(parts, " · ")
end

--- A place as the blocks the view paints, so pages and places share one path.
--- @param place table|nil
--- @return table blocks
function Core.Place.blocks(place)
  local blocks = {}
  if type(place) ~= "table" then
    return blocks
  end
  if place.intro then
    blocks[#blocks + 1] = { kind = "p", text = place.intro }
  end
  if #(place.bosses or {}) > 0 then
    blocks[#blocks + 1] = { kind = "h3", text = "Jefes" }
    for _, boss in ipairs(place.bosses) do
      local text = boss.name or ""
      if boss.advice and boss.advice ~= "" then
        text = text .. ": " .. boss.advice
      end
      blocks[#blocks + 1] = { kind = "li", text = text }
    end
  end
  if #(place.tips or {}) > 0 then
    blocks[#blocks + 1] = { kind = "h3", text = "Consejo" }
    for _, tip in ipairs(place.tips) do
      blocks[#blocks + 1] = { kind = "li", text = tip }
    end
  end
  return blocks
end

-- The client throws away the value an addon file returns, so main.lua reads the
-- core from here. The return keeps the plain Lua specs working.
PriestGuideCore = Core

return Core
