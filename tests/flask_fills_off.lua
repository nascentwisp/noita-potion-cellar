-- The second lines for the powders the game fills flasks with (tests/flask_fills.lua) are
-- switched off for now: as the mod is, each powder is in the list once, with its pouch, also
-- the ones the game's flask scripts name, and those scripts aren't read.
dofile("tests/support/stubs.lua")
-- (each material has a density of its own, so that none is the same stuff as another by
-- accident; sand and the gunpowders have one density: they are alike)
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellData name="sand" density="2" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
  <CellData name="gunpowder" density="2" wang_color="ff232324" > <Graphics texture_file="data/materials_gfx/sand.png" color="ff445566" /> </CellData>
  <CellDataChild _parent="sand" name="gunpowder_explosive" wang_color="fff7bb43" />
  <CellData name="magic_gas_hp_regeneration" cell_type="gas" density="3" />
  <Reaction probability="50" input_cell1="water" input_cell2="water" output_cell1="magic_gas_hp_regeneration" output_cell2="water" />
</Materials>
]]
-- (the stand-in's powders are sand, bone, gunpowder and gunpowder_explosive: these scripts
-- name the second and the fourth, and the other two only in comments)
GAME_FILES["data/scripts/items/potion.lua"] = [==[
dofile_once("data/scripts/lib/utilities.lua")
-- NOTE: "sand" was here once
materials_standard =
{
	{
		material="water",
		cost=200,
	},
	--[[
	{
		material="gunpowder",
		cost=200,
	},
	]]--
	{
		material="gunpowder_explosive",
		cost=200,
	},
}
function init( entity_id )
	local potion_material = "water"
	if( var_name == "potion_material") then potion_material = "oil" end
end
]==]
GAME_FILES["data/scripts/items/potion_secret.lua"] = [[
potions = { { material="bone", cost=300, }, }
]]
local asked = {}
local read_file = ModTextFileGetContent
function ModTextFileGetContent(path) asked[#asked + 1] = path; return read_file(path) end
-- (Show Misc Items unticked: the empty containers' lines, which it also lists, are
-- tests/flask_lines.lua's)
settings["potion_cellar.show_misc"] = false
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local FLASK, POUCH = "data/ui_gfx/items/potion.png", "mods/potion_cellar/files/gfx/pouch.png"
local function count(picture) local n = 0; for _, g in ipairs(gui_log) do if g[1] == "image" and g[2] == picture and g[6] >= 3000 then n = n + 1 end end; return n end

check(PC.POTION_LINES == false, "the switch is off")
settings["potion_cellar.merge_display"] = false
settings["potion_cellar.show_liquids"] = false
settings["potion_cellar.show_gases"] = false
-- (a taller screen and panel than the game's, so that every line of this test's list is in view)
screen_ui = { 640, 480 }
PC.panel_parts.usual.h = 435
tap(KEY_CELLAR)
step(2)
check(count(POUCH) == 4 and count(FLASK) == 0, "Show Powders alone: the four powders, each with a pouch")
PC.set_box("show_liquids", true); PC.set_box("show_gases", true); PC.set_box("show_solids", false); step(2)
check(count(FLASK) == 9 and count(POUCH) == 0, "Show Liquids alone: the eight liquids and the gas, and no powder's line with a flask: " .. count(FLASK))
local potion_lines, n = 0, 0
for _, s in ipairs(PC.substances()) do n = n + 1; if s.potion then potion_lines = potion_lines + 1 end end
check(n == 13 and potion_lines == 0, "each of the game's thirteen substances is in the list once")
local scripts = 0
for _, path in ipairs(asked) do if path:find("data/scripts/", 1, true) then scripts = scripts + 1 end end
check(scripts == 0, "and the game's flask scripts aren't read")
io.write("\nall checks passed\n")
