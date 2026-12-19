-- The names in the list for the game's own materials that share a name with another (as read
-- from the game: tests/support/game_materials.txt; the solids and fires a flask's reactions
-- make are among them), with the mod's own text and its table of
-- what the Noita wiki calls each (files/wiki_labels.lua, chosen in play as the reference):
-- a line is the game's name, alone or with the wiki's label after a dash; every line reads
-- differently; none has brackets (nothing in a line says which materials are the same stuff:
-- chosen in play). The table has the game's materials and no other, so a material of another
-- mod's goes by its id (tests/names.lua). The lines are printed, for a look.
dofile("tests/support/stubs.lua")
WIKI_LABELS = true   -- (the mod's own table: the stand-in empties it for the other tests)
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

check(#MATERIALS == 110, "the game's materials with a shared name: " .. #MATERIALS)
local list = PC.substances()
local seen, twice, longest, name_of = {}, nil, "", {}
for _, s in ipairs(list) do
  io.write("    ", s.name, string.rep(" ", 34 - #s.name), s.id, "\n")
  twice = twice or (seen[s.name] and s.name)
  seen[s.name] = true
  name_of[s.id] = s.name
  if #s.name > #longest then longest = s.name end
end
check(#list == 109 and twice == nil and name_of.steam_trailer == nil, "each has a line but Steam - Trailer, which no run can give (tests/never_in_run.lua), and no two lines read the same" .. (twice and (": " .. twice) or ""))
check(PC.text.substance.label == nil, "the text gives no material a label of its own")
-- the table: the game's 110 and no other
local in_table, not_in_game, not_in_table = 0, {}, {}
for id in pairs(PC.wiki_labels) do
  in_table = in_table + 1
  if not is_id[id] then not_in_game[#not_in_game + 1] = id end
end
for _, m in ipairs(MATERIALS) do if PC.wiki_labels[m[1]] == nil then not_in_table[#not_in_table + 1] = m[1] end end
check(in_table == 110 and #not_in_game == 0 and #not_in_table == 0,
  "the wiki's table has each of them and nothing else" .. table.concat(not_in_game, " ") .. table.concat(not_in_table, " "))
-- every line is the name, with the table's label after a dash where it has one
local off, plain = {}, 0
for _, s in ipairs(list) do
  local label = PC.wiki_labels[s.id]
  local expected = label == "" and s.material or (s.material .. " - " .. label)
  if label == "" then plain = plain + 1 end
  if s.name ~= expected then off[#off + 1] = s.name .. " for " .. expected end
  if s.name:find("[()]") then off[#off + 1] = s.name .. " has brackets" end
end
check(#off == 0, "a line is the game's name with the wiki's label after a dash, the name alone where the label is empty; no brackets" .. (#off > 0 and (": " .. table.concat(off, "; ")) or ""))
check(plain == 29, "29 of the 32 names have a line that is the name alone: " .. plain)
check(name_of["steel_static_molten"] == "Molten Steel" and name_of["steel_rust_molten"] == "Molten Steel - Prop" and name_of["ceiling_plant_material"] == "Seed" and name_of["spore"] == "Seed - Spore",
  "the wiki's Static and Ceiling are the name alone (chosen in play): Molten Steel, Seed")
check(name_of["mushroom"] == "Fungal Spore" and name_of["ice"] == "Ice" and name_of["grass_ice"] == "Ice - Frozen" and name_of["mushroom_seed"] == "Fungal Spore - Seed",
  "two the wiki labels (Normal, Powder) are the name alone (chosen in play): Fungal Spore, Ice")
check(name_of["water"] == "Water" and name_of["water_temp"] == "Water - Temp" and name_of["gunpowder_tnt"] == "Gunpowder - TNT", "Water, Water - Temp, Gunpowder - TNT")
check(name_of["gunpowder_unstable_boss_limbs"] == "Slimy Meat - Unstable" and name_of["meat_slime_sand"] == "Slimy Meat",
  "the wiki's label where the id's words were long: Slimy Meat - Unstable; the wiki's Sand is the name alone (chosen in play): Slimy Meat")
check(name_of["plasma_fading"] == "Magical Liquid" and name_of["plasma_fading_pink"] == "Magical Liquid - Pink" and name_of["radioactive_liquid_fading"] == "Toxic Sludge - Fading",
  "and where the id has none of the name's words: Magical Liquid, Magical Liquid - Pink, Toxic Sludge - Fading")
check(name_of["plastic_red_molten"] == "Molten Plastic - Red" and name_of["glass_molten"] == "Molten Glass" and name_of["glass_broken_molten"] == "Molten Glass - Powder",
  "a label of the wiki's without the words the name has: Molten Plastic - Red (its tab reads Molten Red), Molten Glass (Molten)")
check(name_of["steelsmoke_static_molten"] == "Molten Steel - Smoking" and name_of["steelmoss_slanted_molten"] == "Molten Steel - Mossy" and name_of["steel_molten"] == "Molten Metal - Steel Prop" and name_of["metal_prop_molten"] == "Molten Metal - Prop",
  "two of a name with one label on different pages of the wiki: the page's word before it")
check(name_of["sandstone_surface"] == "Sandstone - Surface", "one with no tab on the wiki: its name there")
check(name_of["shock_powder"] == "Fungal Soil - Shock", "the wiki's Shock Powder is Shock here (chosen in play: every soil is a powder)")
-- a name a liquid or a powder shares with a solid or a fire
check(name_of["ice_static"] == "Ice - Solid" and name_of["concrete_sand"] == "Concrete" and name_of["concrete_static"] == "Concrete - Solid" and name_of["endslime_blood"] == "Hell Slime" and name_of["endslime"] == "Hell Slime - Solid",
  "a powder's name that a solid has too: the powder is the name alone, the solid Solid where the wiki says Static (chosen in play): Ice, Concrete, Hell Slime")
check(name_of["fire"] == "Fire" and name_of["liquid_fire"] == "Fire - Potion" and name_of["fire_blue"] == "Fire - Blue" and name_of["flame"] == "Fire - Flame",
  "the game's name for the fires and for a liquid: Fire is the fire, the liquid Fire - Potion (chosen in play: the wiki's tab reads Generic (Potion), and Liquid Fire is another material's name)")
check(name_of["spark"] == "Spark" and name_of["spark_blue_dark"] == "Spark - Dark Blue" and name_of["spark_player"] == "Spark - Player", "the sparks: the wiki's tabs")
io.write("    the longest: ", longest, " (", #longest, " letters)\n")
io.write("\nall checks passed\n")
