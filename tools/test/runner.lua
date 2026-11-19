-- Minimal test runner for the Lua 5.1 dialect that the WoW client embeds.
-- Usage: lua5.1 tools/test/runner.lua test/<spec>.lua [...]
--
-- Deliberately dependency-free: no luarocks, no busted. The WoW client ships
-- Lua 5.1, so specs must only use syntax that a 5.1 interpreter accepts.

local passed = 0
local failures = {}
local suite = "(root)"

local function fail(msg)
  error(msg, 3)
end

local function render(value)
  if type(value) == "string" then
    return string.format("%q", value)
  end
  if type(value) == "table" then
    local parts = {}
    for k, v in pairs(value) do
      parts[#parts + 1] = tostring(k) .. "=" .. render(v)
    end
    table.sort(parts)
    return "{" .. table.concat(parts, ", ") .. "}"
  end
  return tostring(value)
end

local function deep_equal(a, b)
  if a == b then
    return true
  end
  if type(a) ~= "table" or type(b) ~= "table" then
    return false
  end
  for k, v in pairs(a) do
    if not deep_equal(v, b[k]) then
      return false
    end
  end
  for k in pairs(b) do
    if a[k] == nil then
      return false
    end
  end
  return true
end

function describe(name, fn)
  local previous = suite
  suite = name
  fn()
  suite = previous
end

function it(name, fn)
  local label = suite .. " :: " .. name
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    print("ok   - " .. label)
  else
    failures[#failures + 1] = { label = label, err = tostring(err) }
    print("FAIL - " .. label)
  end
end

function assert_equal(expected, actual, note)
  if expected ~= actual then
    fail(string.format("expected %s, got %s%s", render(expected), render(actual),
      note and (" (" .. note .. ")") or ""))
  end
end

function assert_true(value, note)
  if not value then
    fail("expected a truthy value, got " .. render(value) .. (note and (" (" .. note .. ")") or ""))
  end
end

function assert_false(value, note)
  if value then
    fail("expected a falsy value, got " .. render(value) .. (note and (" (" .. note .. ")") or ""))
  end
end

function assert_nil(value, note)
  if value ~= nil then
    fail("expected nil, got " .. render(value) .. (note and (" (" .. note .. ")") or ""))
  end
end

function assert_not_nil(value, note)
  if value == nil then
    fail("expected a value, got nil" .. (note and (" (" .. note .. ")") or ""))
  end
end

function assert_table_equal(expected, actual, note)
  if not deep_equal(expected, actual) then
    fail(string.format("expected %s, got %s%s", render(expected), render(actual),
      note and (" (" .. note .. ")") or ""))
  end
end

function assert_error(fn, note)
  local ok = pcall(fn)
  if ok then
    fail("expected the call to raise an error" .. (note and (" (" .. note .. ")") or ""))
  end
end

for _, path in ipairs(arg) do
  local chunk, err = loadfile(path)
  if not chunk then
    io.stderr:write("could not load " .. path .. ": " .. tostring(err) .. "\n")
    os.exit(2)
  end
  chunk()
end

print("")
for _, failure in ipairs(failures) do
  print("FAILED: " .. failure.label)
  print("    " .. failure.err)
end
print(string.format("%d passed, %d failed", passed, #failures))

os.exit(#failures > 0 and 1 or 0)
