-- The names in the list for the game's own materials that share a name with another (as read
-- from the game: tests/support/game_materials.txt), with the mod's own text: every line reads
-- differently, every material the text names is one of them, and what the text's two lists
-- are for is so. The lines are printed, for a look.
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
dofile(MOD_ROOT .. "init.lua")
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
local unknown = {}
for id in pairs(PC.text.substance.label) do if not is_id[id] then unknown[#unknown + 1] = id end end
check(#unknown == 0, "every material the text gives a label is one of these" .. (#unknown > 0 and (": not " .. table.concat(unknown, ", ")) or ""))
for id, inside in pairs(PC.text.substance.label) do
  local s
  for _, other in ipairs(list) do if other.id == id then s = other end end
  local want = inside == "" and s.material or (s.material .. " - " .. inside)
  check(s.name == want, id .. " reads as the text says: " .. want)
end
check(name_of["gunpowder_tnt"] == "Gunpowder - TNT", "TNT is written in capitals")
-- A shared name has a plain line (the name alone) wherever one of its materials is plainly
-- the usual one: all but one of the game's 28 (looked through by hand; the text's list has why).
local has_plain, names = {}, 0
for _, s in ipairs(list) do
  if has_plain[s.material] == nil then has_plain[s.material] = false; names = names + 1 end
  if s.name == s.material then has_plain[s.material] = true end
end
local none = {}
for material, has in pairs(has_plain) do if not has then none[#none + 1] = material end end
table.sort(none)
check(names == 28 and table.concat(none, ", ") == "Barren Soil", "of the 28 shared names, the ones with no plain line: " .. table.concat(none, ", "))
check(name_of["fungi_green"] == "Fungus" and name_of["fungi_yellow"] == "Fungus - Yellow", "the green fungus is the plain Fungus (chosen in play)")
check(name_of["steel_static_molten"] == "Molten Steel" and name_of["steel_rust_molten"] == "Molten Steel - Rust", "the molten form of the game's plain steel is the plain Molten Steel")
check(name_of["plasma_fading"] == "Magical Liquid" and name_of["plasma_fading_bright"] == "Magical Liquid - Bright",
  "the magical liquids without the two words all four begin with")
check(name_of["mushroom"] == "Fungal Spore" and name_of["mushroom_giant_blue"] == "Fungal Spore - Giant Blue", "the fungal spores without the word all four begin with")
-- (the panel's usual width has room for about 22 letters: a longer line is cut)
check(#longest <= 28, "no line is much longer than the panel's usual width shows: the longest is " .. longest .. ", " .. #longest .. " letters")
io.write("\nall checks passed\n")
