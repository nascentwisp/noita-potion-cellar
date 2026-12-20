-- A powder the game itself fills flasks with is in the list twice: its own line, with the
-- pouch, listed by "Show Powders", and a second line ("Gold Potion": no dash, so that the
-- merged list has none), with the flask,
-- tinted as the game tints a flask of it and listed by "Show Liquids" (asked for in play:
-- there is a gold potion in the game, and one put away has to come out as a potion again).
-- The two lines are one material. Which powders those are is read from the game's own flask
-- scripts: the ones they name in double quotes, outside a comment. The scripts and the
-- material files here are this test's own.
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
-- (Show Misc Items unticked: the empty containers' lines, which it also lists, are
-- tests/flask_lines.lua's)
settings["potion_cellar.show_misc"] = false
load_mod()
print = function() end
-- (the second lines are switched off for now: this test switches them on. Off: tests/flask_fills_off.lua)
PC.POTION_LINES = true
PC.text.substance.word = {}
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
local function count(picture) local n = 0; for _, g in ipairs(gui_log) do if g[1] == "image" and g[2] == picture and g[6] >= 3000 then n = n + 1 end end; return n end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end

check(PC.flask_fill("bone") and PC.flask_fill("gunpowder_explosive") and PC.flask_fill("water"), "the materials the scripts name are ones the game fills a flask with")
check(not PC.flask_fill("sand") and not PC.flask_fill("gunpowder"), "not one named only in a comment, on a line or in a block")
check(not PC.flask_fill("alcohol") and not PC.flask_fill("magic_gas_hp_regeneration"), "nor a material they don't name")

-- every material its own line; the powders alone
settings["potion_cellar.merge_display"] = false
settings["potion_cellar.show_liquids"] = false
settings["potion_cellar.show_gases"] = false
-- (a panel wide enough for the longest line here, 30 of the stand-in's letters, and still one column)
PC.panel_parts.usual.w = 240
tap(KEY_CELLAR)
step(2)
check(count(POUCH) == 4 and count(POUCH_LINE) == 4 and count(FLASK) == 0, "Show Powders alone: all four powders, each with a pouch, and no flask")
check(icon("Bone Dust")[2] == POUCH and icon("Gunpowder - Explosive")[2] == POUCH, "the ones the scripts name among them, as any powder")
check(not drawn("text", "Bone Dust Potion") and not drawn("text", "Gunpowder - Explosive Potion"), "their lines with a flask aren't there")

-- "Show Liquids" alone: the liquids and the gases, and the two powders' lines with a flask
PC.set_box("show_liquids", true); PC.set_box("show_gases", true); PC.set_box("show_solids", false)
PC.set_filter("gunpowder"); step(2)
local w = icon("Gunpowder - Explosive Potion")
check(w and w[2] == FLASK and count(FLASK) == 1 and count(FLASK_LINE) == 1 and count(POUCH) == 0 and not drawn("text", "Gunpowder") and not drawn("text", "Gunpowder - Explosive"),
  "Show Liquids alone: the named powder's second line, its own line and Potion after it, with the game's flask")
check(hex(w.color) == "b89e57", "the flask has the powder's colour in a flask (its parent's here): " .. hex(w.color))
PC.set_filter("bone"); step(2)
check(icon("Bone Dust Potion") and icon("Bone Dust Potion")[2] == FLASK and icon("Bone Dust Potion").color == nil and count(FLASK) == 1,
  "and the other one's: a powder the material files say nothing of has the flask with no tint")
PC.set_filter("sand"); step(2)
check(not drawn("text", "Sand") and not drawn("text", "Sand Potion") and count(FLASK) + count(POUCH) == 0, "a powder the scripts don't name has no such line")

-- both boxes: the two lines of one powder, one under the other, of one material
PC.set_box("show_solids", true); PC.set_filter("gunpowder"); step(2)
local own, flask = icon("Gunpowder - Explosive"), icon("Gunpowder - Explosive Potion")
check(own[2] == POUCH and flask[2] == FLASK and flask[4] == own[4] + 20 and hex(own.color) == "bdab75",
  "both boxes ticked: the powder's own line with its pouch (the colour of its picture in the world), and its flask's line right under it")
local a, b
for _, s in ipairs(PC.substances()) do
  if s.name == "Gunpowder - Explosive" then a = s elseif s.name == "Gunpowder - Explosive Potion" then b = s end
end
check(a and b and a.id == "gunpowder_explosive" and b.id == a.id and b.potion == true and not a.potion and a.n ~= b.n,
  "the two lines are one material, with the one id: what is kept by a material's id is kept once for both")
PC.set_box("show_liquids", false); PC.set_box("show_gases", false); PC.set_box("show_solids", false); PC.set_filter(""); step(2)
check(count(FLASK) + count(POUCH) == 0 and drawn("text", "All Items Hidden"), "both boxes unticked: nothing is listed")

-- merged: the powders' lines are merged as any are (sand and the gunpowders are one stuff
-- here: one line, Sand's), and the flask's lines among themselves
PC.set_box("show_solids", true); PC.set_box("show_liquids", true); PC.set_box("show_gases", true); PC.set_box("merge_display", true); PC.set_filter("gunpowder"); step(2)
check(icon("Gunpowder - Explosive Potion") and icon("Gunpowder - Explosive Potion")[2] == FLASK and count(FLASK) == 1 and count(POUCH) == 0 and not drawn("text", "Gunpowder Potion"),
  "Merge Visual Variants ticked: the flask's line reads as its own material's line does (no name is made for a merged line); the pouches' line isn't a Gunpowder's")
local merged
for _, s in ipairs(PC.substances_shown()) do if s.name == "Gunpowder - Explosive Potion" then merged = s end end
check(#merged.ids == 1 and merged.ids[1] == "gunpowder_explosive", "the flask's line stands for the one material that the game fills flasks with")
PC.set_filter("sand"); step(2)
check(icon("Sand") and icon("Sand")[2] == POUCH and count(POUCH) == 1 and count(FLASK) == 0, "and the three powders that are one stuff are one line with a pouch")
local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(log:find("the game has 13 substances", 1, true) and log:find("2 powders the game fills flasks with have a line with a flask too", 1, true),
  "the log counts the game's substances as before, and says how many have a second line")
io.write("\nall checks passed\n")
