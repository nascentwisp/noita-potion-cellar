-- A powder the game itself fills flasks with has a flask for its picture, tinted as the game
-- tints a flask of it, and is listed by "Show potions" as well as by "Show powders" (asked
-- for in play: there is a gold potion in the game). Which powders those are is read from the
-- game's own flask scripts: the ones they name in double quotes, outside a comment. The
-- scripts and the material files here are this test's own.
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellData name="sand" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
  <CellData name="gunpowder" wang_color="ff232324" > <Graphics texture_file="data/materials_gfx/sand.png" color="ff445566" /> </CellData>
  <CellDataChild _parent="sand" name="gunpowder_explosive" wang_color="fff7bb43" />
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
dofile(MOD_ROOT .. "init.lua")
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local FLASK, POUCH = "data/ui_gfx/items/potion.png", "mods/potion_cellar/files/gfx/pouch.png"
local FLASK_LINE, POUCH_LINE = "mods/potion_cellar/files/gfx/flask_outline.png", "mods/potion_cellar/files/gfx/pouch_outline.png"
local function icon(name)
  local text = drawn("text", name)
  if not text then return nil end
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and (w[2] == FLASK or w[2] == POUCH) and w[4] == text[4] + 2 - 5 and w[3] == text[3] - 20 then return w, text end
  end
end
local function count(picture) local n = 0; for _, g in ipairs(gui_log) do if g[1] == "image" and g[2] == picture then n = n + 1 end end; return n end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end

check(PC.flask_fill("bone") and PC.flask_fill("gunpowder_explosive") and PC.flask_fill("water"), "the materials the scripts name are ones the game fills a flask with")
check(not PC.flask_fill("sand") and not PC.flask_fill("gunpowder"), "not one named only in a comment, on a line or in a block")
check(not PC.flask_fill("alcohol") and not PC.flask_fill("magic_gas_hp_regeneration"), "nor a material they don't name")

-- every material its own line; the powders alone
settings["potion_cellar.merge_variants"] = false
settings["potion_cellar.merge_colors"] = false
settings["potion_cellar.show_potions"] = false
inventory_open = true
step(2)
check(count(POUCH) == 2 and count(FLASK) == 2 and count(POUCH_LINE) == 2 and count(FLASK_LINE) == 2, "Show powders alone: all four powders, two with a pouch and two with a flask, each with its outline")
check(icon("Sand")[2] == POUCH and icon("Gunpowder")[2] == POUCH, "the powders the scripts don't name: a pouch")
check(icon("Bone Dust")[2] == FLASK and icon("Gunpowder (Explosive)")[2] == FLASK, "the ones they name: the game's flask")
check(hex(icon("Gunpowder (Explosive)").color) == "b89e57" and hex(icon("Gunpowder").color) == "bdab75",
  "the flask has the powder's colour in a flask (its parent's here), where a pouch has the colour of its picture in the world: " .. hex(icon("Gunpowder (Explosive)").color))
check(icon("Bone Dust").color == nil, "a powder the material files say nothing of: the flask with no tint")

-- "Show potions" alone lists them too, with the liquids and the gases; not the other powders
PC.set_box("show_potions", true); PC.set_box("show_powders", false)
PC.set_filter("gunpowder"); step(2)
check(icon("Gunpowder (Explosive)") and icon("Gunpowder (Explosive)")[2] == FLASK and not drawn("text", "Gunpowder") and count(POUCH) == 0,
  "Show potions alone: the powder with a flask is listed, the one with a pouch isn't")
PC.set_filter("bone"); step(2)
check(icon("Bone Dust") and count(FLASK) == 1, "and the other one")
PC.set_filter("sand"); step(2)
check(not drawn("text", "Sand") and count(FLASK) + count(POUCH) == 0, "a powder with a pouch isn't")
PC.set_box("show_potions", false); PC.set_filter(""); step(2)
check(count(FLASK) + count(POUCH) == 0 and drawn("text", "All substances hidden"), "both boxes unticked: nothing is listed")

-- all the materials of a name as one line: the picture of the first of them, whichever of them has a flask
PC.set_box("show_powders", true); PC.set_box("merge_variants", true); step(2)
check(icon("Gunpowder")[2] == POUCH and not drawn("text", "Gunpowder (Explosive)") and count(POUCH) == 2 and count(FLASK) == 1,
  "Merge functional variants ticked: Gunpowder is one line, a powder's, with its plain one's pouch")
PC.set_box("show_potions", true); PC.set_box("show_powders", false); PC.set_filter("gunpowder"); step(2)
check(not drawn("text", "Gunpowder"), "which Show potions alone doesn't list")
io.write("\nall checks passed\n")
