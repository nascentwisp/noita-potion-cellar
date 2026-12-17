-- Which materials behave exactly alike, worked out from the game's material files, and how
-- the list writes those of one name: in brackets as colours of one material, the others after a
-- dash, each a substance of its own. With "Merge '(Display)' variants" ticked the ones that are
-- alike are one line, whatever their names (chosen in play). The files here are this test's own, written as the game's
-- are: a CellData is a material by itself (a _parent on it is not read), a CellDataChild takes
-- its parent's properties and, with _inherit_reactions="1", its reactions.
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <!-- <CellData name="in_a_comment" density="1" /> is not a material -->
  <CellData name="metal_molten" ui_name="$m" tags="[liquid],[molten]" density="5" wang_color="ff000001" >
    <Graphics texture_file="steel.png" color="ff404040" > </Graphics>
    <StatusEffects> <Ingestion> <StatusEffect type="ON_FIRE" amount="1" /> </Ingestion> </StatusEffects>
  </CellData>
  <CellDataChild _parent="metal_molten" name="metal_rust_molten" wang_color="ff000002" >
    <Graphics texture_file="steel.png" color="ff404040" > </Graphics>
  </CellDataChild>
  <CellDataChild _parent="metal_molten" name="metal_prop_molten" wang_color="ff000003" gfx_glow="200" >
    <Graphics texture_file="prop.png" color="ff505050" />
  </CellDataChild>
  <CellDataChild _parent="metal_molten" name="steel_molten" density="2" />

  <CellData name="plastic_red" tags="[meltable]" density="6" hp="100" liquid_sand="1" />
  <CellData _parent="plastic_red" name="plastic_grey" tags="[meltable]" color="ff707271" liquid_sand="1" />

  <CellData name="sand" tags="[sand_ground]" density="5" hp="800" />
  <CellDataChild _parent="sand" _inherit_reactions="1" name="sand_surface" > <Graphics color="ffb89e57" /> </CellDataChild>
  <CellDataChild _parent="sand" _inherit_reactions="0" name="sand_quiet" > <Graphics color="ffb89e58" /> </CellDataChild>
  <CellDataChild _parent="sand" _inherit_reactions="1" name="sand_petrify" hp="400" />
  <CellDataChild _parent="sand" _inherit_reactions="1" name="lavasand" > <Graphics color="ff332211" /> </CellDataChild>
  <CellDataChild _parent="sand" _inherit_reactions="1" name="sand_blue" > <Graphics color="ff0000ff" /> </CellDataChild>

  <CellData name="rock" density="9" />
  <CellDataChild _parent="rock" name="steel_rust_molten" > <Graphics color="ff000001" /> </CellDataChild>
  <CellDataChild _parent="rock" name="steel_static_molten" > <Graphics color="ff000002" /> </CellDataChild>
  <CellDataChild _parent="rock" name="steel_moss_molten" > <Graphics color="ff000003" /> </CellDataChild>

  <CellData name="plasma_fading" density="3" />
  <CellDataChild _parent="plasma_fading" name="plasma_fading_bright" > <Graphics color="ff000001" /> </CellDataChild>
  <CellDataChild _parent="plasma_fading" name="plasma_fading_green" liquid_sand="1" > <Graphics color="ff000002" /> </CellDataChild>
  <CellDataChild _parent="plasma_fading" name="plasma_fading_pink" liquid_sand="1" > <Graphics color="ff000003" /> </CellDataChild>

  <CellData name="boom" density="1" > <ExplosionConfig damage="5" /> </CellData>
  <CellDataChild _parent="boom" name="boom_big" > <ExplosionConfig damage="50" /> </CellDataChild>

  <CellData name="ash" density="2" />
  <CellDataChild _parent="ash" name="ash_grey" > <Graphics color="ff000001" /> </CellDataChild>
  <CellDataChild _parent="ash" name="ash_white" > <Graphics color="ff000002" /> </CellDataChild>
  <CellDataChild _parent="ash" name="ash_hot" on_fire="1" > <Graphics color="ff000003" /> </CellDataChild>

  <CellData name="wax" density="1" hp="100" liquid_gravity="0.50" tags="[a],[b]" />
  <CellData name="wax_pale" tags="[b],[a]" />
  <CellData name="wax_heavy" density="2" tags="[a],[b]" />
  <CellData name="wax_loud" tags="[a],[b]" audio_physics_material_wall="wood" />

  <CellData name="water" density="4" />
  <CellData name="water_temp" density="4" />
  <CellData name="water_cold" density="4" />

  <Reaction probability="50" input_cell1="sand" input_cell2="[water]" output_cell1="mud" output_cell2="mud" > </Reaction>
  <Reaction probability="10" input_cell1="rock" input_cell2="[acid]" output_cell1="air" output_cell2="[acid]" />
  <Reaction probability="10" input_cell1="water" input_cell2="[lava]" output_cell1="steam" output_cell2="rock" />
  <Reaction probability="10" input_cell1="water_temp" input_cell2="[lava]" output_cell1="steam" output_cell2="rock" />
  <ReqReaction probability="10" input_cell1="[lava]" input_cell2="air" output_cell1="[lava]" output_cell2="water_cold" />
</Materials>
]]
-- a file another mod adds: a material of its own, and one of the game's written again
MATERIAL_FILES["mods/other/materials.xml"] = [[
<Materials>
  <CellDataChild _parent="boom" name="boom_small" > <ExplosionConfig damage="5" /> <ParticleEffect vel="3" /> </CellDataChild>
</Materials>
]]
local NAMES = {
  { "metal_molten", "molten metal" }, { "metal_rust_molten", "molten metal" }, { "metal_prop_molten", "molten metal" }, { "steel_molten", "molten metal" },
  { "plastic_red", "plastic" }, { "plastic_grey", "plastic" },
  { "sand", "sand" }, { "sand_surface", "sand" }, { "sand_quiet", "sand" }, { "sand_petrify", "sand" },
  { "lavasand", "volcanic sand" }, { "sand_blue", "blue sand" },
  { "steel_rust_molten", "molten steel" }, { "steel_static_molten", "molten steel" }, { "steel_moss_molten", "molten steel" },
  { "plasma_fading", "magical liquid" }, { "plasma_fading_bright", "magical liquid" }, { "plasma_fading_green", "magical liquid" }, { "plasma_fading_pink", "magical liquid" },
  { "boom", "boom" }, { "boom_big", "boom" }, { "boom_small", "boom" },
  { "water", "water" }, { "water_temp", "water" }, { "water_cold", "water" },
  { "ash_grey", "cinder" }, { "ash_white", "cinder" }, { "ash_hot", "cinder" },
  { "wax", "wax" }, { "wax_pale", "wax" }, { "wax_heavy", "wax" }, { "wax_loud", "wax" },
  { "ghost", "ghost" }, { "ghost_pale", "ghost" },
}
function CellFactory_GetAllLiquids() local o = {}; for i, m in ipairs(NAMES) do o[i] = m[1] end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) for n, m in ipairs(NAMES) do if m[1] == id then return n end end end
function CellFactory_GetUIName(n) return NAMES[n][2] end
function GameTextGetTranslatedOrNot(s) return s end
load_mod()
print = function() end
PC.text.substance.word = {}
PC.text.substance.form = { variant = "{name} - {variant}", color = "{name} ({color})", variant_color = "{name} - {variant} ({color})" }
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end

check(PC.material_facts("in_a_comment") == nil and PC.material_facts("metal_molten") ~= nil, "what is in a comment is not a material")
local name_of = {}
for _, s in ipairs(PC.substances()) do name_of[s.id] = s.name end
local function named(id, name, why) check(name_of[id] == name, id .. " is " .. name .. ": " .. why .. (name_of[id] ~= name and (" (not " .. tostring(name_of[id]) .. ")") or "")) end

named("metal_molten", "Molten Metal", "the plain one: the name alone")
named("metal_rust_molten", "Molten Metal (Rust)", "a child that gives nothing of its own: a colour of the plain one, in brackets (also when it is drawn the same)")
named("metal_prop_molten", "Molten Metal (Prop)", "a child that only looks different (its picture, its colour, its glow): the same")
named("steel_molten", "Molten Metal - Steel", "a child with a property of its own is another material: after a dash")
named("plastic_red", "Plastic - Red", "(a name with no material whose id is the name: none is the name alone)")
named("plastic_grey", "Plastic - Grey", "a _parent on a CellData is not read: what it doesn't give is the game's own value (a density of 1), not the other's (6)")
named("sand", "Sand", "the name itself")
named("sand_surface", "Sand (Surface)", "a child with its parent's reactions that only looks different: a colour")
named("sand_quiet", "Sand - Quiet", "a child without its parent's reactions is another material")
named("sand_petrify", "Sand - Petrify", "and so is one with a property of its own")
named("lavasand", "Volcanic Sand", "a material with a name of its own has that name, though it is sand with another colour")
named("sand_blue", "Blue Sand", "the same")
named("steel_moss_molten", "Molten Steel - Moss", "all of a name's materials alike and none the name alone: the first by what tells it apart is written after a dash")
named("steel_rust_molten", "Molten Steel - Moss (Rust)", "and the others as colours of that one (children of one parent that don't say whether they have its reactions are alike)")
named("steel_static_molten", "Molten Steel - Moss (Static)", "the same")
named("plasma_fading", "Magical Liquid - Plasma Fading", "an id with none of the name's words: all of it after the dash")
named("plasma_fading_bright", "Magical Liquid - Plasma Fading (Bright)", "a colour of it: in brackets, the words of its id that the line before them hasn't")
named("plasma_fading_green", "Magical Liquid - Plasma Fading Green", "another material, with one alike: the first of the two is written as the material")
named("plasma_fading_pink", "Magical Liquid - Plasma Fading Green (Pink)", "and the other as a colour of that one")
named("boom", "Boom", "the plain one")
named("boom_big", "Boom - Big", "what is inside it, other than its looks, is compared too")
named("boom_small", "Boom (Small)", "a material from a file another mod added: the same inside but for its particles")
named("water", "Water", "the plain one")
named("water_temp", "Water (Temp)", "the same properties, and named by the same reactions as something that goes in")
named("water_cold", "Water - Cold", "one the reactions that name the other don't name is another material; coming out of a reaction doesn't count")
named("ash_grey", "Cinder - Ash Grey", "none is the name alone: the first of two alike after a dash")
named("ash_white", "Cinder - Ash Grey (White)", "the other as its colour")
named("ash_hot", "Cinder - Ash Hot", "and the one beside them as another material")
named("wax", "Wax", "the plain one, which gives three properties the game's own values")
named("wax_pale", "Wax (Pale)", "one that leaves them out is alike: the game's own values are known (1.0 is 1, 0.50 is 0.5), and the tags' order doesn't matter")
named("wax_heavy", "Wax - Heavy", "one that gives another value than the game's own is another material")
named("wax_loud", "Wax - Loud", "a property whose own value isn't known: giving it and leaving it out are different")
named("ghost", "Ghost", "a material the files don't have: the plain one by its id")
named("ghost_pale", "Ghost - Pale", "and another that is not known to be alike")

-- "Merge '(Display)' variants" (ticked unless unticked): the materials that behave alike are
-- one line, with all of their materials: a material and its colours, and with them the
-- materials of another name that are the same stuff. The line is the one whose name is the
-- game's alone, the shortest of several such.
local shown = {}
for _, s in ipairs(PC.substances_shown()) do shown[s.name] = table.concat(s.ids, " ") end
local function merged(name, ids, why) check(shown[name] == ids, name .. " is " .. ids .. ": " .. why .. (shown[name] ~= ids and (" (not " .. tostring(shown[name]) .. ")") or "")) end
check(#PC.substances_shown() == 21 and #PC.substances() == 34, "Merge '(Display)' variants ticked: 21 lines for the 34 materials: " .. #PC.substances_shown())
merged("Molten Metal", "metal_molten metal_prop_molten metal_rust_molten", "the plain one with its colours")
check(shown["Molten Metal (Rust)"] == nil and shown["Molten Metal (Prop)"] == nil, "and no line for a colour")
merged("Molten Metal - Steel", "steel_molten", "another material keeps its line")
merged("Sand", "sand sand_blue lavasand sand_surface", "the plain one with its colour and the two of other names that are the same stuff: its own material first")
check(shown["Volcanic Sand"] == nil and shown["Blue Sand"] == nil, "and no line for those two, though their names are their own")
merged("Sand - Quiet", "sand_quiet", "the same")
merged("Molten Steel - Moss", "steel_moss_molten steel_rust_molten steel_static_molten", "a material and its colours, none the name alone: that material's line")
merged("Magical Liquid - Plasma Fading", "plasma_fading plasma_fading_bright", "the same")
merged("Magical Liquid - Plasma Fading Green", "plasma_fading_green plasma_fading_pink", "another material of the name and its colour: that material's line")
merged("Cinder - Ash Grey", "ash_grey ash_white", "the same")
merged("Cinder - Ash Hot", "ash_hot", "beside the material that isn't one of them")
merged("Boom", "boom boom_small", "one from another mod's file with the game's")
merged("Ghost", "ghost", "a material the files don't have is merged with nothing")
merged("Ghost - Pale", "ghost_pale", "the same")
PC.set_box("merge_display", false)
check(#PC.substances_shown() == 34 and PC.substances_shown() == PC.substances(), "unticked: every material has its line")
check(name_of.lavasand == "Volcanic Sand" and name_of.steel_molten == "Molten Metal - Steel", "(no box makes one line of a name's materials that aren't the same stuff)")
PC.set_filter("rust")
local left = 0
for _, s in ipairs(PC.substances_shown()) do if PC.listed(s) then left = left + 1 end end
check(left == 2, "unticked, the filter box finds a colour by its own word: " .. left)
PC.set_box("merge_display", true)
left = 0
for _, s in ipairs(PC.substances_shown()) do if PC.listed(s) then left = left + 1 end end
check(left == 0, "ticked, a colour's word names no line: it isn't shown")
PC.set_filter("")

PC.flush_log()
local log = globals["potion_cellar_debug_log"] or ""
check(log:find("the game's material files read: 2 files, 34 materials, 5 reactions", 1, true), "the log says what was read")
check(log:find("the game has 34 substances (liquids, powders and gases), 21 with the ones that behave alike as one", 1, true),
  "and how many lines there are with the ones that are alike merged")
io.write("\nall checks passed\n")
