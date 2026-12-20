-- Each line's picture, left of its name: a flask for a liquid or a gas, a pouch for a powder,
-- tinted with the substance's colour (asked for in play). A flask's colour is the one the
-- game tints a flask of the material with (the color of its Graphics, else its wang_color; a
-- child's from its parent). The game draws every pouch alike, so a pouch has what the powder
-- looks like in the world: the average colour of its picture where files/texture_colors.lua
-- has it, otherwise its colour in a flask. The material files here are this test's own.
dofile("tests/support/stubs.lua")
-- (each material has a density of its own, so that none is the same stuff as another by
-- accident; sand and the gunpowders have one density: they are alike)
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellDataChild _parent="water" name="water_temp" wang_color="ff112233" />
  <CellDataChild _parent="water" name="water_ice" wang_color="ff112234" density="90" > <Graphics color="ff80C0FF" /> </CellDataChild>
  <CellData name="oil" density="2" wang_color="ff3B3B3C" > <Graphics color="00000000" /> </CellData>
  <CellData name="alcohol" density="3" wang_color="80FFFFFF" />
  <CellData name="magic_gas_hp_regeneration" density="4" wang_color="7fA1F18C" />
  <CellData name="sand" density="5" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
  <CellData name="gunpowder" density="5" wang_color="ff232324" > <Graphics texture_file="mods/other/gunpowder.png" color="ffb89e57" /> </CellData>
  <CellDataChild _parent="sand" name="gunpowder_explosive" wang_color="fff7bb43" />
  <CellData name="magic_liquid_teleportation" density="7" wang_color="not a colour" />
  <Reaction probability="50" input_cell1="alcohol" input_cell2="oil" output_cell1="magic_gas_hp_regeneration" output_cell2="oil" />
</Materials>
]]
-- (Show Misc Items unticked: the empty containers' lines, which it also lists, are
-- tests/flask_lines.lua's)
settings["potion_cellar.show_misc"] = false
load_mod()
print = function() end
-- (the labels made from the ids, whatever the mod's text gives in their place: tests/game_names.lua has those)
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local FLASK, POUCH = "data/ui_gfx/items/potion.png", "mods/potion_cellar/files/gfx/pouch.png"
local FLASK_LINE, POUCH_LINE = "mods/potion_cellar/files/gfx/flask_outline.png", "mods/potion_cellar/files/gfx/pouch_outline.png"
-- The picture on a name's line: the flask or pouch drawn at that line's height (the name's
-- letters, 6 tall, are in the middle of the picture's 16, and a text is drawn 2 above its letters).
local function icon(name)
  local text = drawn("text", name)
  if not text then return nil end
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and (w[2] == FLASK or w[2] == POUCH) and w[4] == text[4] + 2 - 5 then return w, text end
  end
end
local function count(picture) local n = 0; for _, g in ipairs(gui_log) do if g[1] == "image" and g[2] == picture and g[6] >= 3000 then n = n + 1 end end; return n end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end

for _, name in ipairs({ "pouch", "flask_outline", "pouch_outline" }) do
  local f = assert(io.open("files/gfx/" .. name .. ".png", "rb")); local png = f:read("*a"); f:close()
  check(png:sub(2, 4) == "PNG" and png:byte(20) == 16 and png:byte(24) == 16, "the mod's picture " .. name .. ".png is here, 16 x 16 as the game's flask picture is")
end
check(PC.texture_colors["data/materials_gfx/sand.png"] == "bdab75", "the colour of the game's sand picture is in the table")

-- (every material has its own line here, and the potions and the powders are looked at in
-- turn, so that all of either fit in the panel's usual height)
settings["potion_cellar.merge_display"] = false
settings["potion_cellar.show_solids"] = false
-- (a taller screen and panel than the game's, so that every line of this test's list is in view)
screen_ui = { 640, 480 }
PC.panel_parts.usual.h = 435
-- (the first line of boxes' label shorter, so that the panel can be this narrow: what is
-- looked at here is the names cut short, not the boxes)
PC.panel_parts.boxes[1].label = "Options:"
-- (and a panel one column wide, as narrow as its widest box lets it be)
PC.panel_parts.usual.w = 196
tap(KEY_CELLAR)
step(2)

-- which picture
local w, text = icon("Water")
check(w and w[2] == FLASK, "a liquid: the game's flask")
check(icon("Healium") and icon("Healium")[2] == FLASK, "a gas: the flask too")
check(count(FLASK) == 9 and count(POUCH) == 0, "Show Powders unticked: one flask for each liquid and gas, no pouch: " .. count(FLASK))

-- where: the pictures in one column at the list's left, the names beside them
-- (the picture is 16 x 16, its outline at its edge; then 4, then the name)
check(text[3] == w[3] + 16 + 4, "the name begins the padding after the picture: picture " .. w[3] .. ", name " .. text[3])
check(w[3] == 103 + 3, "the picture begins at the list's left: " .. w[3])
check(icon("Healium")[3] == w[3], "every picture in the same column")
local a, b = icon("Water"), icon("Water - Temp")
check(b[4] - a[4] == 16 + 4, "from one line to the next: a picture, 16, and the padding")
check(w[5] == 0.3 and w.sx == 1 and w.sy == 1, "at its own size, and faded: there is none of it")

-- the line around it, so that a dark picture is seen on the panel's black
local line, before
for i, g in ipairs(gui_log) do
  if g[1] == "image" and g[2] == FLASK_LINE and g[3] == w[3] and g[4] == w[4] then line = g end
  if g == w then before = line ~= nil end
end
check(line and before, "a flask has its outline's picture at the same place, drawn before it")
check(hex(line.color) == "948064", "in the tan of the panel's border, whatever the flask's colour: " .. hex(line.color))
check(count(FLASK_LINE) == 9, "one for each flask")
local ids, twice = {}, nil
for _, g in ipairs(gui_log) do
  if g[1] == "image" and (g[2] == FLASK or g[2] == FLASK_LINE) then twice = twice or (ids[g[6]] and g[6]); ids[g[6]] = true end
end
check(twice == nil, "no two of these pictures with one widget ID")

-- the colour
check(hex(icon("Water").color) == "376259", "a flask's colour: the material's Graphics colour, without its first two digits: " .. hex(icon("Water").color))
check(hex(icon("Oil").color) == "3b3b3c", "a Graphics colour of 0 is none: the wang_color: " .. hex(icon("Oil").color))
check(hex(icon("Whiskey").color) == "ffffff", "no Graphics: the wang_color")
check(hex(icon("Healium").color) == "a1f18c", "a gas the same way")
check(hex(icon("Water - Temp").color) == "376259", "a child that gives no Graphics colour: its parent's, whatever its own wang_color")
check(hex(icon("Chilly Water").color) == "80c0ff", "a child that gives one: its own")
check(icon("Greed Cursed Liquid").color == nil, "a material the files say nothing of: its picture with no tint")
check(icon("Teleportatium").color == nil, "a colour that isn't one: no tint")
-- a name too wide for what is left beside the picture is cut there
check(drawn("text", "Exceedingly Unstable Teleport..") and not drawn("text", "Exceedingly Unstable Teleportatium"), "a long name is still cut to the names' width, beside its picture")

-- the powders
PC.set_box("show_solids", true); PC.set_box("show_liquids", false); PC.set_box("show_gases", false); step(2)
check(count(POUCH) == 4 and count(POUCH_LINE) == 4 and count(FLASK) == 0, "Show Liquids unticked: a pouch of the mod's own for each powder, with its outline: " .. count(POUCH))
check(icon("Sand")[3] == w[3], "in the same column as the flasks")
check(hex(icon("Sand").color) == "bdab75", "a pouch: the colour of the picture the powder is drawn with, not its colour in a flask: " .. hex(icon("Sand").color))
check(hex(icon("Gunpowder - Explosive").color) == "bdab75", "a child drawn with its parent's picture: that picture's colour")
check(hex(icon("Gunpowder").color) == "b89e57", "a powder drawn with a picture the table hasn't (another mod's): its colour in a flask")
check(icon("Bone Dust").color == nil, "a powder the files say nothing of: no tint")

-- the filter leaves the lines it names, each with its own picture still
PC.set_filter("sand"); step()
check(icon("Sand") and hex(icon("Sand").color) == "bdab75" and count(POUCH) == 1, "filtered: the line left has its picture and colour")
PC.set_filter(""); step()

-- with the colours merged, a material's line has the material's own picture
PC.set_box("show_liquids", true); PC.set_box("show_gases", true); PC.set_box("show_solids", false); PC.set_box("merge_display", true); step(2)
check(icon("Water") and hex(icon("Water").color) == "376259" and not drawn("text", "Water - Temp") and count(FLASK) == 8, "Merge Visual Variants ticked: one line and one flask for Water and its colour")
PC.set_box("show_liquids", false); PC.set_box("show_gases", false); PC.set_box("show_solids", true); step(2)
check(count(POUCH) == 2 and hex(icon("Sand").color) == "bdab75" and not drawn("text", "Gunpowder") and not drawn("text", "Gunpowder - Explosive"),
  "and one line for the materials of several names that are one stuff (sand and the gunpowders here), with the picture of the one whose line it is")
PC.set_box("show_liquids", true); PC.set_box("show_gases", true)

-- at the list's bottom edge a picture is drawn only once all of it is in view
-- (the game's screen again, and a panel with room for some of the lines: this narrow, the part above the list is tall)
screen_ui = { 640, 360 }
PC.panel_parts.usual.h = 307
PC.set_box("show_solids", true); PC.set_box("merge_display", false); step(2)
local p; for _, g in ipairs(gui_log) do if g[1] == "panel" then p = g end end
local bottom = p[3] + p[5]
local lowest = 0
for _, g in ipairs(gui_log) do
  if g[1] == "image" and (g[2] == FLASK or g[2] == POUCH or g[2] == FLASK_LINE or g[2] == POUCH_LINE) then lowest = math.max(lowest, g[4] + 16) end
end
check(count(FLASK) + count(POUCH) < 13 and count(FLASK) + count(POUCH) >= 6 and lowest <= bottom and lowest > bottom - 20, "more lines than fit: no picture runs past the list's bottom edge (the lowest ends at " .. lowest .. ", the edge is at " .. bottom .. ")")
io.write("\nall checks passed\n")
