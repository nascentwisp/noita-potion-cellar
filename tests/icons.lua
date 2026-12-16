-- Each line's picture, left of its name: a flask for a liquid or a gas, a pouch for a powder,
-- tinted with the substance's colour (asked for in play). A flask's colour is the one the
-- game tints a flask of the material with (the color of its Graphics, else its wang_color; a
-- child's from its parent). The game draws every pouch alike, so a pouch has what the powder
-- looks like in the world: the average colour of its picture where files/texture_colors.lua
-- has it, otherwise its colour in a flask. The material files here are this test's own.
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellDataChild _parent="water" name="water_temp" wang_color="ff112233" />
  <CellDataChild _parent="water" name="water_ice" wang_color="ff112234" > <Graphics color="ff80C0FF" /> </CellDataChild>
  <CellData name="oil" wang_color="ff3B3B3C" > <Graphics color="00000000" /> </CellData>
  <CellData name="alcohol" wang_color="80FFFFFF" />
  <CellData name="magic_gas_hp_regeneration" wang_color="7fA1F18C" />
  <CellData name="sand" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
  <CellData name="gunpowder" wang_color="ff232324" > <Graphics texture_file="mods/other/gunpowder.png" color="ffb89e57" /> </CellData>
  <CellDataChild _parent="sand" name="gunpowder_explosive" wang_color="fff7bb43" />
  <CellData name="magic_liquid_teleportation" wang_color="not a colour" />
</Materials>
]]
dofile(MOD_ROOT .. "init.lua")
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local FLASK, POUCH = "data/ui_gfx/items/potion.png", "mods/potion_cellar/files/gfx/pouch.png"
-- The picture on a name's line: the flask or pouch drawn at that line's height.
local function icon(name)
  local text = drawn("text", name)
  if not text then return nil end
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and (w[2] == FLASK or w[2] == POUCH) and w[4] == text[4] + 2 - 4 - 1 then return w, text end
  end
end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end

local f = assert(io.open("files/gfx/pouch.png", "rb")); local png = f:read("*a"); f:close()
check(png:sub(2, 4) == "PNG" and png:byte(20) == 16 and png:byte(24) == 16, "the mod's pouch picture is here, 16 x 16 as the game's flask picture is")
check(PC.texture_colors["data/materials_gfx/sand.png"] == "bdab75", "the colour of the game's sand picture is in the table")

settings["potion_cellar.panel_height"] = "300"   -- (tall enough for all thirteen lines)
inventory_open = true
step(2)

-- which picture
local w, text = icon("Water")
check(w and w[2] == FLASK, "a liquid: the game's flask")
check(icon("Healium") and icon("Healium")[2] == FLASK, "a gas: the flask too")
check(icon("Sand") and icon("Sand")[2] == POUCH and icon("Bone Dust")[2] == POUCH, "a powder: the mod's pouch")
local flasks, pouches = 0, 0
for _, g in ipairs(gui_log) do
  if g[1] == "image" and g[2] == FLASK then flasks = flasks + 1 elseif g[1] == "image" and g[2] == POUCH then pouches = pouches + 1 end
end
check(flasks == 9 and pouches == 4, "one picture for each line: " .. flasks .. " flasks, " .. pouches .. " pouches")

-- where: the pictures in one column at the list's left, the names beside them
-- (the picture is 16 x 16 with 1 clear at each edge: what is seen of it is 14, then 4, then the name)
check(text[3] == w[3] + 1 + 14 + 4, "the name begins the padding after what is seen of the picture: picture " .. w[3] .. ", name " .. text[3])
check(w[3] + 1 == 239 + 3, "what is seen of the picture begins where the names began without pictures, at the list's left: " .. w[3])
check(icon("Sand")[3] == w[3] and icon("Healium")[3] == w[3], "every picture in the same column")
local a, b = icon("Water"), icon("Water (Temp)")
check(b[4] - a[4] == 14 + 4, "from one line to the next: what is seen of a picture, 14, and the padding")
check(w[5] == 1 and w.sx == 1 and w.sy == 1, "at its own size, not see-through")
local ids = {}
for _, g in ipairs(gui_log) do
  if g[1] == "image" and (g[2] == FLASK or g[2] == POUCH) then
    check(not ids[g[6]], "no two pictures with one widget ID: " .. g[6]); ids[g[6]] = true
  end
end

-- the colour
check(hex(icon("Water").color) == "376259", "a flask's colour: the material's Graphics colour, without its first two digits: " .. hex(icon("Water").color))
check(hex(icon("Oil").color) == "3b3b3c", "a Graphics colour of 0 is none: the wang_color: " .. hex(icon("Oil").color))
check(hex(icon("Whiskey").color) == "ffffff", "no Graphics: the wang_color")
check(hex(icon("Healium").color) == "a1f18c", "a gas the same way")
check(hex(icon("Water (Temp)").color) == "376259", "a child that gives no Graphics colour: its parent's, whatever its own wang_color")
check(hex(icon("Chilly Water").color) == "80c0ff", "a child that gives one: its own")
check(hex(icon("Sand").color) == "bdab75", "a pouch: the colour of the picture the powder is drawn with, not its colour in a flask: " .. hex(icon("Sand").color))
check(hex(icon("Gunpowder (Explosive)").color) == "bdab75", "a child drawn with its parent's picture: that picture's colour")
check(hex(icon("Gunpowder").color) == "b89e57", "a powder drawn with a picture the table hasn't (another mod's): its colour in a flask")
check(icon("Bone Dust").color == nil and icon("Greed-Cursed Liquid").color == nil, "a material the files say nothing of: its picture with no tint")
check(icon("Teleportatium").color == nil, "a colour that isn't one: no tint")

-- a name too wide for what is left beside the picture is cut there
check(drawn("text", "Exceedingly Unstable..") and not drawn("text", "Exceedingly Unstable Teleportatium"), "a long name is still cut to the names' width, beside its picture")

-- the filter leaves the lines it names, each with its own picture still
PC.set_filter("sand"); step()
check(icon("Sand") and hex(icon("Sand").color) == "bdab75" and not drawn("text", "Water"), "filtered: the line left has its picture and colour")
PC.set_filter(""); step()

-- at the list's bottom edge a picture is drawn only once all that is seen of it is in view
settings["potion_cellar.panel_height"] = nil
step(2)
local p; for _, g in ipairs(gui_log) do if g[1] == "panel" then p = g end end
local bottom = p[3] + p[5]
local lowest = 0
for _, g in ipairs(gui_log) do
  if g[1] == "image" and (g[2] == FLASK or g[2] == POUCH) then lowest = math.max(lowest, g[4] + 1 + 14) end
end
check(lowest <= bottom and lowest > bottom - 18, "the usual height: no picture's seen part runs past the list's bottom edge (the lowest ends at " .. lowest .. ", the edge is at " .. bottom .. ")")
io.write("\nall checks passed\n")
