-- The names in the list for the game's own materials that share a name with another (as read
-- from the game: tests/support/game_materials.txt), with the mod's own text: every line reads
-- differently, and every one goes by its material's id alone: what follows the name is words
-- of the id, and the id's other words are the name's. Nothing is set by hand for any material
-- (chosen in play). The lines are printed, for a look.
dofile("tests/support/stubs.lua")
local MATERIALS, is_id = {}, {}
for line in io.lines("tests/support/game_materials.txt") do
  local name, id = line:match("^([^#=][^=]*)=([^=]+)=%a%s*$")
  if name then MATERIALS[#MATERIALS + 1] = { id, name }; is_id[id] = true end
end
function CellFactory_GetAllLiquids() local o = {}; for i, m in ipairs(MATERIALS) do o[i] = m[1] end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) for n, m in ipairs(MATERIALS) do if m[1] == id then return n end end end
function CellFactory_GetUIName(n) return MATERIALS[n][2] end
function GameTextGetTranslatedOrNot(s) return s end
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end

check(#MATERIALS == 87, "the game's materials with a shared name: " .. #MATERIALS)
local list = PC.substances()
local seen, twice, longest, name_of = {}, nil, "", {}
for _, s in ipairs(list) do
  io.write("    ", s.name, string.rep(" ", 34 - #s.name), s.id, "\n")
  twice = twice or (seen[s.name] and s.name)
  seen[s.name] = true
  name_of[s.id] = s.name
  if #s.name > #longest then longest = s.name end
end
check(#list == 87 and twice == nil, "each has a line, and no two lines read the same" .. (twice and (": " .. twice) or ""))
check(PC.text.substance.label == nil, "the text gives no material a label of its own")
check(name_of["gunpowder_tnt"] == "Gunpowder - TNT", "TNT is written in capitals")
-- Every line goes by its id: each word after the name is a word of the id, and each word of
-- the id is in the line.
local off = {}
for _, s in ipairs(list) do
  local in_id, in_line = {}, {}
  for word in s.id:gmatch("[^_]+") do in_id[word:lower()] = true end
  for word in s.name:lower():gmatch("[^ %-()]+") do in_line[word] = true end
  local rest = s.name:sub(#s.material + 1)
  for word in rest:lower():gmatch("[^ %-()]+") do if not in_id[word] then off[#off + 1] = s.name .. " (" .. word .. " isn't in " .. s.id .. ")" end end
  for word in pairs(in_id) do if not in_line[word] then off[#off + 1] = s.name .. " (" .. s.id .. "'s " .. word .. " isn't in it)" end end
end
check(#off == 0, "what follows a name is words of the material's id, and all of the id's words are in the line" .. (#off > 0 and (": " .. table.concat(off, "; ")) or ""))
check(name_of["water"] == "Water" and name_of["water_temp"] == "Water - Temp", "an id that is the name: the name alone; one with a word more: that word")
check(name_of["plasma_fading"] == "Magical Liquid - Plasma Fading" and name_of["plasma_fading_bright"] == "Magical Liquid - Plasma Fading Bright",
  "an id with none of the name's words: all of it, with nothing left out for being shared by the name's materials")
check(name_of["metal_sand_molten"] == "Molten Metal - Sand" and name_of["gunpowder_unstable_boss_limbs"] == "Slimy Meat - Gunpowder Unstable Boss Limbs" and name_of["fungisoil"] == "Fungal Soil - Fungisoil",
  "the ones that had words of their own once go by their ids as the rest do")
io.write("    the longest: ", longest, " (", #longest, " letters)\n")
io.write("\nall checks passed\n")
