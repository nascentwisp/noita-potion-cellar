-- The names in the list. A material's name is the game's, with a capital on every word. Where
-- several materials share a name, each is told apart by what follows the name after a dash.
-- For the game's own materials that is what the Noita wiki calls them (tests/game_names.lua);
-- this test is the rule for the rest, a material another mod adds, made from its id: the
-- id's words (it has "_" between them) that the name hasn't, each with a capital or as the
-- text's list of words has it; a material left with no word is the name alone. Should two
-- still read the same, each gets its whole id.
-- (The materials and the text's list of words are this test's own, and the stand-in leaves
-- the wiki's table empty: the rule, not the wording.)
dofile("tests/support/stubs.lua")
local MATERIALS = {
  -- { id, the game's name }
  { "water", "Water" }, { "water_temp", "Water" }, { "water_fading", "Water" },
  { "plastic_molten", "molten plastic" }, { "plastic_grey_molten", "molten plastic" }, { "plastic_prop_molten", "molten plastic" },
  { "plant_material", "plant material" }, { "plant_material_dark", "plant material" },
  { "radioactive_liquid", "toxic sludge" }, { "radioactive_liquid_fading", "toxic sludge" }, { "radioactive_liquid_yellow", "toxic sludge" },
  { "mushroom_seed", "fungal spore" }, { "mushroom_giant_red", "fungal spore" }, { "mushroom_giant_blue", "fungal spore" },
  { "soil_dark", "barren soil" }, { "soil_dead", "barren soil" },
  { "ice", "ice" }, { "grass_ice", "ice" },
  { "pea_soup", "pea soup" }, { "soup_pea", "pea soup" },
  { "magic_liquid_weakness", "Greed-cursed liquid" }, { "cursed_liquid", "Greed-cursed liquid" },
  { "gunpowder", "gunpowder" }, { "gunpowder_tnt", "gunpowder" }, { "gunpowder_tnt_big", "gunpowder" },
  { "steel_rust_molten", "molten steel" }, { "steelmoss_static_molten", "molten steel" },
  { "plastic_grey", "plastic" }, { "plastic_red", "plastic" },
  { "tnt", "dynamite" }, { "oil", "oil" }, { "blood_cold_vapour", "Hearty Porridge" },
}
function CellFactory_GetAllLiquids() local o = {}; for i, m in ipairs(MATERIALS) do o[i] = m[1] end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) for n, m in ipairs(MATERIALS) do if m[1] == id then return n end end end
function CellFactory_GetUIName(n) return MATERIALS[n][2] end
function GameTextGetTranslatedOrNot(s) return s end
load_mod()
print = function() end
PC.text.substance.word = { tnt = "TNT" }
-- (a list of labels by material, which the text had once, is read by nothing now)
PC.text.substance.label = { steelmoss_static_molten = "Moss Static", plastic_grey = "", oil = "Crude" }
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end

local name_of, lines = {}, {}
for i, s in ipairs(PC.substances()) do name_of[s.id] = s.name; lines[i] = s.name end
local function named(id, name, why) check(name_of[id] == name, id .. " is " .. name .. ": " .. why .. (name_of[id] ~= name and (" (not " .. tostring(name_of[id]) .. ")") or "")) end

named("blood_cold_vapour", "Hearty Porridge", "a name one material has: no label, whatever its id")
named("oil", "Oil", "the same")
named("tnt", "Dynamite", "the text's words are for what follows a name: a name is the game's")
named("water", "Water", "of the materials that share a name, the one whose id is the name is the name alone")
named("water_temp", "Water - Temp", "the id's first word is the name: left out, the rest with a capital")
named("water_fading", "Water - Fading", "the same")
named("plastic_molten", "Molten Plastic", "every word of the id is in the name, in any order: the name alone")
named("plastic_grey_molten", "Molten Plastic - Grey", "the id's words that the name has are left out wherever they are")
named("plastic_prop_molten", "Molten Plastic - Prop", "the same")
named("plant_material", "Plant Material", "a name of two words, both in the id")
named("plant_material_dark", "Plant Material - Dark", "both left out")
named("radioactive_liquid", "Toxic Sludge - Radioactive Liquid", "an id with none of the name's words: all of it, also for the one the others' ids begin with")
named("radioactive_liquid_fading", "Toxic Sludge - Radioactive Liquid Fading", "the words a name's materials share are not left out: each line goes by its own id alone")
named("radioactive_liquid_yellow", "Toxic Sludge - Radioactive Liquid Yellow", "the same")
named("mushroom_seed", "Fungal Spore - Mushroom Seed", "the same")
named("mushroom_giant_red", "Fungal Spore - Mushroom Giant Red", "the same")
named("mushroom_giant_blue", "Fungal Spore - Mushroom Giant Blue", "the same")
named("soil_dark", "Barren Soil - Dark", "one of the name's words in the id: left out, with no line that is the name alone")
named("soil_dead", "Barren Soil - Dead", "the same")
named("ice", "Ice", "the name itself")
named("grass_ice", "Ice - Grass", "the name is the id's last word")
named("pea_soup", "Pea Soup - Pea Soup", "two that would both be the name alone: each has its whole id")
named("soup_pea", "Pea Soup - Soup Pea", "the same")
named("cursed_liquid", "Greed Cursed Liquid", "a name with a hyphen: it is written as a space, its parts as words (a dash is only what comes before a variant)")
named("magic_liquid_weakness", "Greed Cursed Liquid - Magic Weakness", "so the id's word for one of them is left out, and the line has the one dash")
named("gunpowder", "Gunpowder", "the name itself")
named("gunpowder_tnt", "Gunpowder - TNT", "a word the text's list has is written as it says")
named("gunpowder_tnt_big", "Gunpowder - TNT Big", "among other words too")
named("steel_rust_molten", "Molten Steel - Rust", "two of the id's three words are the name's")
named("steelmoss_static_molten", "Molten Steel - Steelmoss Static", "a word of the id is taken as it is, whatever it is made of")
named("plastic_grey", "Plastic - Grey", "a name none of whose materials has its id: no line is the name alone, and none is made so by hand")
named("plastic_red", "Plastic - Red", "the same")
local seen, twice = {}, nil
for _, line in ipairs(lines) do twice = twice or (seen[line] and line); seen[line] = true end
check(twice == nil, "no two lines read the same" .. (twice and (": " .. twice) or ""))
local sorted = true
for i = 2, #lines do sorted = sorted and string.lower(lines[i - 1]) < string.lower(lines[i]) end
check(sorted and lines[#lines] == "Water - Temp" and lines[#lines - 2] == "Water", "in the order of what is read: a name, then the same name with what tells the others apart")
PC.set_filter("grey")
local left = 0
for _, s in ipairs(PC.substances()) do if PC.listed(s) then left = left + 1 end end
check(left == 2, "the filter box's text is looked for in what follows the name too: " .. left)
io.write("\nall checks passed\n")
