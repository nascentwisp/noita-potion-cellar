-- The names in the list. A material's name is the game's, with a capital on every word. Where
-- several materials share a name, each is told apart by its id: in brackets after the name,
-- the id's words (it has "_" between them) that the name doesn't have already, each with a
-- capital; a material whose id has nothing more than its name has no brackets. Should two
-- still read the same, each gets its whole id in the brackets.
dofile("tests/support/stubs.lua")
local MATERIALS = {
  -- { id, the game's name }
  { "water", "Water" }, { "water_temp", "Water" }, { "water_fading", "Water" },
  { "plastic_molten", "molten plastic" }, { "plastic_grey_molten", "molten plastic" }, { "plastic_prop_molten", "molten plastic" },
  { "plant_material", "plant material" }, { "plant_material_dark", "plant material" },
  { "radioactive_liquid", "toxic sludge" }, { "radioactive_liquid_fading", "toxic sludge" },
  { "ice", "ice" }, { "grass_ice", "ice" },
  { "pea_soup", "pea soup" }, { "soup_pea", "pea soup" },
  { "magic_liquid_weakness", "Greed-cursed liquid" }, { "cursed_liquid", "Greed-cursed liquid" },
  { "oil", "oil" }, { "blood_cold_vapour", "Hearty Porridge" },
}
function CellFactory_GetAllLiquids() local o = {}; for i, m in ipairs(MATERIALS) do o[i] = m[1] end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetType(id) for n, m in ipairs(MATERIALS) do if m[1] == id then return n end end end
function CellFactory_GetUIName(n) return MATERIALS[n][2] end
function GameTextGetTranslatedOrNot(s) return s end
dofile(MOD_ROOT .. "init.lua")
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end

local name_of, lines = {}, {}
for i, s in ipairs(PC.substances()) do name_of[s.id] = s.name; lines[i] = s.name end
local function named(id, name, why) check(name_of[id] == name, id .. " is " .. name .. ": " .. why .. (name_of[id] ~= name and (" (not " .. tostring(name_of[id]) .. ")") or "")) end

named("oil", "Oil", "a name one material has: a capital, no brackets")
named("blood_cold_vapour", "Hearty Porridge", "its id says nothing when no other material has the name")
named("water", "Water", "of the materials that share a name, the one whose id is the name has no brackets")
named("water_temp", "Water (Temp)", "the id's first word is the name: left out, the rest with a capital")
named("water_fading", "Water (Fading)", "the same")
named("plastic_molten", "Molten Plastic", "every word of the id is in the name, in any order: no brackets")
named("plastic_grey_molten", "Molten Plastic (Grey)", "the id's words that the name has are left out wherever they are")
named("plastic_prop_molten", "Molten Plastic (Prop)", "the same")
named("plant_material", "Plant Material", "a name of two words, both in the id")
named("plant_material_dark", "Plant Material (Dark)", "both left out")
named("radioactive_liquid", "Toxic Sludge (Radioactive Liquid)", "an id with no word of the name: all of it, spaces for its underscores, a capital on every word")
named("radioactive_liquid_fading", "Toxic Sludge (Radioactive Liquid Fading)", "the same")
named("ice", "Ice", "the name itself")
named("grass_ice", "Ice (Grass)", "the name is the id's last word")
named("pea_soup", "Pea Soup (Pea Soup)", "two that would both be left with no brackets: each has its whole id")
named("soup_pea", "Pea Soup (Soup Pea)", "the same")
named("cursed_liquid", "Greed-Cursed Liquid", "a name with a hyphen: its parts are words too")
named("magic_liquid_weakness", "Greed-Cursed Liquid (Magic Weakness)", "so the id's word for one of them is left out")
local seen, twice = {}, nil
for _, line in ipairs(lines) do twice = twice or (seen[line] and line); seen[line] = true end
check(twice == nil, "no two lines read the same" .. (twice and (": " .. twice) or ""))
local sorted = true
for i = 2, #lines do sorted = sorted and string.lower(lines[i - 1]) < string.lower(lines[i]) end
check(sorted and lines[#lines] == "Water (Temp)" and lines[#lines - 2] == "Water", "in the order of what is read: a name, then the same name with its brackets")
PC.set_filter("grey")
local left = 0
for _, s in ipairs(PC.substances()) do if PC.listed(s) then left = left + 1 end end
check(left == 1, "the filter box's text is looked for in what the brackets hold too")
io.write("\nall checks passed\n")
