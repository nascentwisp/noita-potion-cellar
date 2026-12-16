-- The panel kit here is a copy of the sister mod's (Spellbook Inventory, ../spellbook, where
-- it is kept and changed): its Lua files and the six pictures it draws. With that mod beside
-- this one, every copy is the same as there (line ends aside); `sh dev/sync_kit.sh` brings
-- them over again. Without it there is nothing to compare with, and the test says so.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok  " .. msg) end
local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local text = f:read("*a"); f:close()
  return text
end
local SISTER = "../spellbook/"
local FILES = { "base", "player", "widgets", "mouse", "search", "list_view", "panel" }
local PICTURES = { "hit_area", "panel", "resize_across", "resize_down", "resize_both", "move" }
for _, name in ipairs(FILES) do
  local text = read("files/kit/" .. name .. ".lua")
  check(text ~= nil, "files/kit/" .. name .. ".lua is here")
  check(not text:find("%f[%w_]PC%f[^%w_]") and not text:lower():find("potion", 1, true), "it names nothing of this mod's")
end
for _, name in ipairs(PICTURES) do check(read("files/gfx/" .. name .. ".png") ~= nil, "files/gfx/" .. name .. ".png is here") end
if not read(SISTER .. "files/kit/base.lua") then
  print("the sister mod isn't beside this one: nothing to compare the kit with")
  return
end
for _, name in ipairs(FILES) do
  local path = "files/kit/" .. name .. ".lua"
  check(read(path):gsub("\r\n", "\n") == read(SISTER .. path):gsub("\r\n", "\n"), path .. " is the same as the sister mod's (if not: sh dev/sync_kit.sh)")
end
for _, name in ipairs(PICTURES) do
  local path = "files/gfx/" .. name .. ".png"
  check(read(path) == read(SISTER .. path), path .. " is the same as the sister mod's")
end
print("\nall checks passed")
