-- Which materials of one name behave exactly alike, worked out from the game's material files,
-- and how the list writes those. The files here are this test's own, written as the game's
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
  { "steel_rust_molten", "molten steel" }, { "steel_static_molten", "molten steel" }, { "steel_moss_molten", "molten steel" },
  { "plasma_fading", "magical liquid" }, { "plasma_fading_bright", "magical liquid" }, { "plasma_fading_green", "magical liquid" }, { "plasma_fading_pink", "magical liquid" },
  { "boom", "boom" }, { "boom_big", "boom" }, { "boom_small", "boom" },
  { "water", "water" }, { "water_temp", "water" }, { "water_cold", "water" },
  { "ghost", "ghost" }, { "ghost_pale", "ghost" },
}
function CellFactory_GetAllLiquids() local o = {}; for i, m in ipairs(NAMES) do o[i] = m[1] end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetType(id) for n, m in ipairs(NAMES) do if m[1] == id then return n end end end
function CellFactory_GetUIName(n) return NAMES[n][2] end
function GameTextGetTranslatedOrNot(s) return s end
dofile(MOD_ROOT .. "init.lua")
print = function() end
PC.text.substance.word = {}
PC.text.substance.variant = { plastic_red = "" }
PC.text.substance.line, PC.text.substance.line_color, PC.text.substance.line_same = "{name} ({variant})", "{name} - {variant} (Color)", "{name} - {variant} (Copy)"
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end

check(PC.material_facts("in_a_comment") == nil and PC.material_facts("metal_molten") ~= nil, "what is in a comment is not a material")
local name_of = {}
for _, s in ipairs(PC.substances()) do name_of[s.id] = s.name end
local function named(id, name, why) check(name_of[id] == name, id .. " is " .. name .. ": " .. why .. (name_of[id] ~= name and (" (not " .. tostring(name_of[id]) .. ")") or "")) end

named("metal_molten", "Molten Metal", "the one with no brackets: the others are held against it")
named("metal_rust_molten", "Molten Metal - Rust (Copy)", "a child that gives nothing of its own, drawn the same: behaves and looks as its parent")
named("metal_prop_molten", "Molten Metal - Prop (Color)", "a child that only looks different (its picture, its colour, its glow)")
named("steel_molten", "Molten Metal (Steel)", "a child with a property of its own is another material: the usual brackets")
named("plastic_red", "Plastic", "(the text gives it no brackets)")
named("plastic_grey", "Plastic (Grey)", "a _parent on a CellData is not read: what it doesn't give is the game's own value, not the other's, so it is not known to be alike")
named("sand", "Sand", "the name itself")
named("sand_surface", "Sand - Surface (Color)", "a child with its parent's reactions that only looks different")
named("sand_quiet", "Sand (Quiet)", "a child without its parent's reactions is another material")
named("sand_petrify", "Sand (Petrify)", "and so is one with a property of its own")
named("steel_rust_molten", "Molten Steel - Rust (Color)", "all of a name's materials alike, none without brackets: each is written so")
named("steel_static_molten", "Molten Steel - Static (Color)", "the same (children of one parent that don't say whether they have its reactions are alike)")
named("steel_moss_molten", "Molten Steel - Moss (Color)", "the same")
named("plasma_fading", "Magical Liquid", "the name's own")
named("plasma_fading_bright", "Magical Liquid - Bright (Color)", "alike with the one without brackets")
named("plasma_fading_green", "Magical Liquid (Green)", "alike with another that has brackets, beside others of the name: not marked, as the line couldn't say which it is like")
named("plasma_fading_pink", "Magical Liquid (Pink)", "the same")
named("boom", "Boom", "the name's own")
named("boom_big", "Boom (Big)", "what is inside it, other than its looks, is compared too")
named("boom_small", "Boom - Small (Color)", "a material from a file another mod added: the same inside but for its particles")
named("water", "Water", "the name's own")
named("water_temp", "Water - Temp (Copy)", "the same properties, and named by the same reactions as something that goes in")
named("water_cold", "Water (Cold)", "one the reactions that name the other don't name is another material; coming out of a reaction doesn't count")
named("ghost", "Ghost", "a material the files don't have: the usual lines")
named("ghost_pale", "Ghost (Pale)", "the same")
PC.flush_log()
local log = globals["potion_cellar_debug_log"] or ""
check(log:find("the game's material files read: 2 files, 24 materials, 5 reactions", 1, true), "the log says what was read")
io.write("\nall checks passed\n")
