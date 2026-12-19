-- The Mix Potions and Mix Powders pages (asked for in play): the list has the liquids and gases
-- (or the powders) there is some of, each material on its own line, and a line is a slider
-- (the whole cell), for how much of it goes into one new flask (or pouch); the one pressed
-- follows the mouse until it is let go, also off its cell. Under the list the new one is drawn large and
-- fills up in layers, in the order the substances were added, the first at the bottom. A press
-- on the Mix button gives the player one of the cellar's empty ones holding what is picked,
-- also with nothing picked, while the cellar has an empty one and the inventory a free slot for
-- it. The picture is always at full brightness and is no part of the button; the button is lit
-- under the mouse; both have the one tooltip, what goes in, above the picture. What is picked
-- stays picked until Reset Mixture.
dofile("tests/support/stubs.lua")
-- (each material has a density of its own, so that none is the same stuff as another by
-- accident)
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellDataChild _parent="water" name="water_temp" wang_color="ff112233" />
  <CellData name="oil" density="2" wang_color="ff3B3B3C" > <Graphics color="00000000" /> </CellData>
  <CellData name="sand" density="3" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
</Materials>
]]
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function tip_of(kind, key)
  for i, w in ipairs(gui_log) do
    if w[1] == kind and w[2] == key then return gui_log[i + 1] and gui_log[i + 1][1] == "tooltip" and gui_log[i + 1][2] or nil end
  end
end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end
local function contents(e)
  local c = comps[EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")].f.count_per_material_type
  local parts = {}
  for i, n in ipairs(c) do if n > 0 then parts[#parts + 1] = CellFactory_GetName(i - 1) .. "=" .. n end end
  table.sort(parts)
  return table.concat(parts, ";")
end
local function carried(e) return EntityGetParent(e) == INV_QUICK end
local GFX = "mods/potion_cellar/files/gfx/"
-- (the mouse at a place of the interface, on this test's taller screen: the stand-in's own
-- helper is for the game's 360)
local function mouse_at(x, y) mouse_at_ui(x, y * 360 / screen_ui[2]) end

-- (two columns, so every line is in view; the stand-in's letters are 5 wide)
PC.panel_parts.usual.w = 300
-- (and a taller screen and panel than the game's: the page has the containers and the Store
-- buttons above its list, on this narrow panel one to a line beside the new flask)
screen_ui = { 640, 1400 }
PC.panel_parts.usual.h = 1355
settings["potion_cellar.page"] = "mix_flask"
globals["potion_cellar_amounts"] = "bone=30;oil=1000;sand=1307;water=658;water_temp=500"
globals["potion_cellar_empties"] = "2,1"
tap(KEY_CELLAR)
step(2)

-- A line's track: its whole cell inside the grid's lines (asked for in play), from 2 left of its
-- picture (the picture 20 left of the name) to 1 past its column's right end, and from 2 above
-- the picture to 1 under the padding under it. The bars drawn on it.
-- (the panel is 300 wide here: its list 294, two columns of 145 with 4 between them)
local col_w = 145
local track_w = col_w + 3
local function track_x(t) return t[3] - 22 end
local function line(name)
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == name and w.color and w.color[1] == 1 then return w end end
end
local function bars(name)
  local t, found = line(name), {}
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[2] == "data/debug/whitebox.png" and w[6] >= 3000 and w[3] == track_x(t) and w[4] == t[4] - 5 then
      found[hex(w.color) == "ffffff" and "has" or "picked"] = w
    end
  end
  return found
end
-- (the stand-in's white pixel is 20 wide: a bar's width is its scale times that)
local function width(bar) return bar and math.floor(bar.sx * 20 + 0.5) or 0 end
-- Drags on a line's track: a press at one place along it (0 to 1: its first pixel to its last),
-- then the mouse moved to another, and let go.
local function along(t, f) return track_x(t) + f * (track_w - 1) end
local function drag(name, from, to, hold)
  local t = line(name)
  local y = t[4] + 3
  mouse_at(along(t, from), y); step()
  mouse_down = true; step()
  mouse_at(along(t, to), y); step(2)
  -- (and off the panel again, and a few frames on: a click just after a drag is let go doesn't count)
  if not hold then mouse_down = false; step(); mouse_at(20, 300); step(3) end
end
-- The large picture: its outline (whole times the list's: its scale), and its strips from the
-- top, each { y (under the picture's top), h, colour, the row's file }.
local function picture(kind)
  local outline
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.MIX_OUTLINE and w[2] == GFX .. kind .. "_outline.png" then outline = w end end
  if not outline then return nil end
  local rows = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[2]:find(GFX .. "rows/" .. kind .. "_", 1, true) and w[6] < PC.widgets.ID.MIX_LEVEL then rows[#rows + 1] = { y = w[4] - outline[4], h = w.sy, color = hex(w.color), alpha = w[5], sx = w.sx, file = w[2] } end
  end
  table.sort(rows, function(a, b) return a.y < b.y end)
  return outline, rows, outline.sx
end
-- The rows of each picture with a pixel: its inside, which the layers fill.
local INSIDE = { flask = { 2, 13 }, pouch = { 1, 14 } }
-- The runs of one colour down the picture's inside, from the top: "colour@from-to", in
-- hundredths of the inside's height from its bottom (rounded to a hundredth of that).
local function layers_drawn(kind)
  local outline, rows, scale = picture(kind)
  local bottom = outline[4] + (INSIDE[kind][2] + 1) * scale
  local height = (INSIDE[kind][2] - INSIDE[kind][1] + 1) * scale
  local runs = {}
  for _, r in ipairs(rows) do
    local last = runs[#runs]
    local y = outline[4] + r.y
    if last and last.color == r.color and math.abs(last.bottom - y) < 1e-6 then last.bottom = y + r.h else runs[#runs + 1] = { color = r.color, top = y, bottom = y + r.h } end
  end
  local parts = {}
  local function at(y) return string.format("%g", math.floor((bottom - y) / height * 10000 + 0.5) / 100) end
  for i, r in ipairs(runs) do parts[i] = r.color .. "@" .. at(r.bottom) .. "-" .. at(r.top) end
  return table.concat(parts, " ")
end
-- A colour as the picture has it: at 0.85 of its brightness, as the list's pictures, wherever
-- the mouse is (asked for in play: always lit).
local function shade(rgb) local k = 0.85; return hex({ rgb[1] * k, rgb[2] * k, rgb[3] * k }) end
local WATER, OIL, GLASS = { 0x37 / 255, 0x62 / 255, 0x59 / 255 }, { 0x3b / 255, 0x3b / 255, 0x3c / 255 }, { 1, 1, 1 }
-- The Mix button: its two lines of text ("Mix New Potion" and how full; with nothing picked
-- "Retrieve Empty" and "Potion Flask"; with no empty one "Mix New Potion" alone; with no free item
-- slot "No Free" and "Item Slots"; the stand-in's letters being 5 wide).
local function mix_button()
  local name, percent
  for i, w in ipairs(gui_log) do if w[1] == "text" and (w[2] == "Mix New Potion" or w[2] == "Mix New Powder" or w[2] == "Retrieve Empty" or w[2] == "No Empty" or w[2] == "No Free") then name, percent = w, gui_log[i + 1] end end
  return name, percent
end
-- (the tooltips of the picture and the buttons: not the containers' own, their names, nor
-- the Store buttons')
local OTHERS = { ["Potion Flask"] = true, ["Powder Pouch"] = true, ["Jar"] = true, ["Beer Bottle"] = true, ["Alchemist's Flask"] = true, ["Cocktail Flask"] = true }
for _, why in pairs(PC.text.store) do OTHERS[why] = true end
local function tips() local t = {}; for _, w in ipairs(gui_log) do if w[1] == "tooltip" and not OTHERS[w[2]] then t[#t + 1] = w[2] .. (w[3] ~= "" and (": " .. w[3]:gsub("\n", ", ")) or "") end end; return t end
local function press_at(x, y)
  mouse_at(x, y); step()
  mouse_down = true; step(); mouse_down = false; step()
end

-- The page ---------------------------------------------------------------------------------------
check(drawn("button", "(x) Mix Potions") and drawn("button", "( ) Browse Cellar") and not drawn("button", "( ) Store Items") and drawn("button", "( ) Mix Powders") and drawn("button", "( ) Retrieve Misc Items"),
  "the pages' names, Mix Potions the one shown (no Store Items page: storing is on this one)")
local function empties_drawn() return select(2, store_containers()) end
local G = "#999999 faded"
check(empties_drawn() == "potion x 2#ffd966, jar x 0" .. G .. ", bottle x 0" .. G .. ", potion_alchemist x 0" .. G .. ", potion x 0" .. G,
  "the containers a potion is made in, with their numbers, no pouch (asked for in play), the flask gold: the one a new potion is made in (tests/store.lua, tests/containers.lua): " .. empties_drawn())
check(#store_buttons() == 4 and store_button("Selected Empty Slot") and not drawn("button", "[x] Show Unowned") and not drawn("button", "[x] Liquid") and not drawn("text", "Filter By Type:") and not drawn("text", "[x] Merge Visual Variants") and drawn("text", "Filter By Name..."),
  "the Store buttons and no boxes; the filter box is there")
local names = {}
for _, w in ipairs(gui_log) do if w[1] == "text" and w[6] == nil and w.z and w.z > -1100 and w.color and w.color[1] == 1 then names[#names + 1] = w end end
-- (as the list is read: across a line, then the next)
table.sort(names, function(a, b) if a[4] ~= b[4] then return a[4] < b[4] end return a[3] < b[3] end)
for i, w in ipairs(names) do names[i] = w[2] end
check(table.concat(names, ", ") == "Oil, Water, Water - Temp", "the list: the liquids there is some of, each material on its own line: " .. table.concat(names, ", "))
check(not drawn("text", "Sand") and not drawn("text", "Whiskey"), "no powder, and nothing there is none of")

-- The Mix part ----------------------------------------------------------------------------------
-- Under the list (asked for in play), left to right: the containers' grid; the new flask,
-- large, with Reset Mixture under it; the Mix button, an arrow pointing right, to the item
-- slots; the slots. The panel here has no room for all of it on one line (tests/containers.lua
-- has it on the game's panel, on one line).
local outline, rows, scale = picture("flask")
local size = 16 * scale
local same_rows = true
for _, r in ipairs(rows) do same_rows = same_rows and r.sx == scale and r.file:find(string.format("flask_%02d", math.floor(r.y / scale)), 1, true) ~= nil end
local function box_edge(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
local ARROW = PC.widgets.ID.MIX_ARROW
-- (the arrow's body: its top and bottom edges, its left and width (the stand-in's white picture
-- is 20 wide); its point's columns, each one's top edge)
local body_top, body_bottom = box_edge(ARROW + 1), box_edge(ARROW + 2)
local body_x, body_w = body_top[3], math.floor(body_top.sx * 20 + 0.5)
local point = 0
while box_edge(ARROW + 6 + 3 * point + 1) do point = point + 1 end
local tip_column = box_edge(ARROW + 6 + 3 * (point - 1) + 1)
local cells = store_containers()
local divider = box_edge(PC.widgets.ID.BOTTOM_DIVIDER)
-- (the grid: its heading, 6 and the padding, and two rows)
local GRID_TOP, GRID_H = cells[1].picture[4] - (6 + 4), 6 + 4 + 2 * 32 + 4
check(divider and GRID_TOP == divider[4] + 1 + 4 and drawn("text", "Filter By Name...")[4] < divider[4], "under the list: the divider, the padding, then the part; the filter box above the list")
-- (the two's piece: as wide as Reset Mixture's letters, 65 here, and the padding each side, the
-- picture in its middle)
local BLOCK_X, BLOCK_W = cells[1].picture[3] + 3 * 65 - 4 + 4, 65 + 2 * 4
check(outline and scale >= 3 and outline.sy == scale and #rows == 12 and same_rows and outline[3] == BLOCK_X + math.floor((BLOCK_W - size) / 2),
  "the new flask right of the containers, the padding between, whole times as large, at least three, in its rows: " .. tostring(scale))
local reset_top = box_edge(PC.widgets.ID.MIX_RESET + 1)
check(reset_top[4] == outline[4] + size + 4 and reset_top[3] == BLOCK_X and box_edge(PC.widgets.ID.MIX_RESET + 4)[3] == BLOCK_X + BLOCK_W - 1,
  "Reset Mixture under it (asked for in play), the padding between, as wide as its letters need, the flask in its middle")
check(outline[4] == GRID_TOP + math.floor((GRID_H - (size + 4 + 14)) / 2), "the two in the middle of the line's height, as tall as the containers: " .. outline[4])
local bh = body_bottom[4] + 1 - body_top[4]
check(point == math.floor((bh - 1) / 4) and tip_column[3] == body_x + body_w - 1 + point and tip_column[4] == body_top[4] + 2 * point and bh == 3 * 6 + 2 * 4 + 2 * 4,
  "the Mix button an arrow pointing right, to the item slots (asked for in play), as tall as its longest label needs: its point a column for every four rows of its body, each two rows shorter at each end: " .. point .. " columns")
check(body_top[4] > GRID_TOP + GRID_H and store_buttons()[1].y > body_bottom[4], "here on a line of its own under them, and the slots on the next")
check(layers_drawn("flask") == shade(GLASS) .. "@0-100", "nothing picked: all of it in the glass's greys, as bright as the list's pictures: " .. layers_drawn("flask"))
check(#(function() local n = {} for _, w in ipairs(gui_log) do if w[6] and w[6] >= PC.widgets.ID.MIX_LEVEL and w[6] < PC.widgets.ID.MIX_LEVEL + 64 then n[#n + 1] = w end end return n end)() == 0, "and no surface line")
local name, percent = mix_button()
check(name and name[2] == "Retrieve Empty" and percent[2] == "Potion Flask" and name[3] > body_x and name[3] + 5 * #name[2] < body_x + body_w and percent[4] == name[4] + 10 and hex(name.color) == "ffffff",
  "in the arrow's body its lines, white; with nothing picked it reads Retrieve Empty Potion Flask, on two lines here (asked for in play): " .. tostring(name and name[2]) .. " / " .. tostring(percent and percent[2]))
local reset = drawn("text", "Reset Mixture")
-- (its box: the padding above and below its letters, and its four edges)
check(reset and hex(reset.color) == "999999" and tip_of("text", "Reset Mixture") == nil and reset[4] + 2 + 6 + 4 == box_edge(PC.widgets.ID.MIX_RESET + 2)[4] + 1,
  "Reset Mixture a box button of its own (asked for in play), grey with no tooltip while nothing is picked")
local mix_box = { body_bottom[4], box_edge(ARROW + 3)[3], outline[3], outline[4], scale }
check(#tips() == 0 and new_flask_tip() == "Potion Flask / Empty", "the picture and the button have one tooltip, the mod's own, as a filled item slot's (asked for in play): a new potion flask, empty")
check(line("Water") and drawn("text", "66%") and width(bars("Water").has) == math.floor(track_w * 0.658 + 0.5) and width(bars("Oil").has) == track_w,
  "a line has a faint bar as far as there is of it, of one flask")
check(bars("Water").has.z > line("Water").z and math.floor(bars("Water").has.sy * 20 + 0.5) == 19 and not bars("Water").picked,
  "behind its picture and name, as tall as the cell inside the grid's lines (16 and the padding 4, less the line), and no other bar while nothing is picked")

-- A press alone --------------------------------------------------------------------------------
drag("Water", 0.5, 0.5)
check(PC.picked.flask.water == 500 and line_number("Water") == "66<-50>%", "a press on a line and letting go, the mouse not moved: the slider is set where the mouse is (asked for in play)")
PC.reset_picked("flask"); PC.save_cellar(); step(2)

-- Dragging -------------------------------------------------------------------------------------
local sounds_before = #sounds
drag("Water", 0.1, 0.5, true)
check(PC.picked.flask.water == 500, "dragged to the middle of the track: half a flask of it is picked")
check(sounds_since(sounds_before) == "data/audio/Desktop/ui.bank ui/item_move_over_new_slot, data/audio/Desktop/ui.bank ui/item_move_over_new_slot",
  "a tick on the press, and one in the frame it crossed tenths of the flask (asked for in play: sounds): " .. sounds_since(sounds_before))
check(line_number("Water") == "66<-50>%" and hex(drawn("text", "-50").color) == "ff7373", "the number reads what there is, and in red what is picked of it (asked for in play): 66-50%")
check(width(bars("Water").picked) == math.floor(track_w * 0.5 + 0.5) and hex(bars("Water").picked.color) == "ffb333" and bars("Water").picked.z < bars("Water").has.z,
  "an amber bar reaches as far as is picked, in front of the faint one")
check(select(2, mix_button())[2] == "50%", "the Mix button reads how full the flask will be")
check(globals["potion_cellar_picked"] == nil or globals["potion_cellar_picked"] == "", "not saved while the mouse is held")
mouse_down = false; step(); mouse_at(20, 300); step()
check(globals["potion_cellar_picked"] == "flask:water=500", "let go: saved with the run: " .. tostring(globals["potion_cellar_picked"]))
check(hex(drawn("text", "Reset Mixture").color) == "ffffff", "Reset Mixture can be pressed now: white")
-- (half a flask: half the inside's height, exactly: asked for in play)
check(layers_drawn("flask") == shade(GLASS) .. "@50-100 " .. shade(WATER) .. "@0-50", "the picture has the water in its lower half, in the water's colour: " .. layers_drawn("flask"))

drag("Water", 0.5, 1)
check(PC.picked.flask.water == 658 and line_number("Water") == "66<-66>%", "dragged to the cell's right end: all there is of it, and no more")
drag("Oil", 0.2, 1)
check(PC.picked.flask.oil == 342 and line_number("Oil") == "100<-35>%" and select(2, mix_button())[2] == "100%", "another line: what is left of the one flask, and no more")
drag("Water - Temp", 0, 1)
check(PC.picked.flask.water_temp == nil, "the flask is full: nothing of a third can be picked")
drag("Water", 0.9, 0.3)
check(PC.picked.flask.water == 300 and line_number("Water") == "66<-30>%", "dragged back: less of it")
drag("Oil", 0.2, 1)
check(PC.picked.flask.oil == 700 and line_number("Oil") == "100<-70>%" and select(2, mix_button())[2] == "100%", "the other line then has what is left of the flask: 70 hundredths")

-- In layers --------------------------------------------------------------------------------------
-- The surface's line (asked for in play: a pale substance hard to see filling it): black, 1
-- tall, just above the top layer, as wide as the picture's row there, in front of the strips;
-- at the top above the inside, over the neck.
local function level_lines()
  local found = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[6] and w[6] >= PC.widgets.ID.MIX_LEVEL and w[6] < PC.widgets.ID.MIX_LEVEL + 64 then found[#found + 1] = w end
  end
  return found
end
do
  local outline, rows, scale = picture("flask")
  local inside_top = outline[4] + INSIDE.flask[1] * scale
  local lines = level_lines()
  local l = lines[1]
  check(#lines == 1 and hex(l.color) == "000000" and math.abs(l.sy - 1) < 1e-6 and math.abs(l[4] + 1 - inside_top) < 1e-6
    and l[2] == GFX .. "rows/flask_02.png" and l.z < outline.z,
    "full: the surface's line is black, 1 tall, just above the inside, as wide as its top row, in front: " .. #lines)
end
drag("Oil", 1, 0.2)
do
  local outline, _, scale = picture("flask")
  local bottom = outline[4] + (INSIDE.flask[2] + 1) * scale
  local height = (INSIDE.flask[2] - INSIDE.flask[1] + 1) * scale
  local surface = bottom - PC.mix_layers("flask")[#PC.mix_layers("flask")].to * height
  local top, tall = math.huge, 0
  for _, l in ipairs(level_lines()) do top = math.min(top, l[4]); tall = tall + l.sy end
  check(math.abs(top + 1 - surface) < 1e-6 and math.abs(tall - 1) < 1e-6, "part full: the line just above the top layer's surface")
end
drag("Oil", 0.2, 1)
-- (the water was added first: it is at the bottom, to 0.3 of the inside; the oil on it, to
-- the top)
check(layers_drawn("flask") == shade(OIL) .. "@30-100 " .. shade(WATER) .. "@0-30",
  "the picture in layers, the first added at the bottom: " .. layers_drawn("flask"))
check(new_flask_tip() == "Potion Flask 100% Full / Contains: / Water 30% / Oil 70%", "the tooltip: how full, then Contains: and each, the bottom layer first: " .. tostring(new_flask_tip()))
check(globals["potion_cellar_picked"] == "flask:water=300;flask:oil=700", "saved in the order they were added: " .. tostring(globals["potion_cellar_picked"]))
local ids, twice = {}, nil
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] >= 2200 and w[6] < 2300 then twice = twice or (ids[w[6]] and w[6]); ids[w[6]] = true end end
check(twice == nil, "no two of the page's pictures with one widget ID: " .. tostring(twice))

-- The mouse on the picture, or on the button -----------------------------------------------------
local LIT = hex(PC.widgets.VIEW)
-- (the tooltip's texts: all above the picture's top, the tooltip's gap of 10 under the last one)
local function tip_above()
  local bottom = nil
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.z == -10100 then bottom = math.max(bottom or -1e9, w[4] + 11) end end
  return bottom ~= nil and bottom <= outline[4] - 10
end
mouse_at(outline[3] + 20, outline[4] + 20); step(2)
local on_picture_tip = mod_tip()
check(on_picture_tip == "Potion Flask 100% Full / Contains: / Water 30% / Oil 70%" and tip_above(),
  "the mouse on the picture: its tooltip, above the picture (asked for in play: it covers the list, not the button or the slots)")
check(hex(mix_button().color) == "ffffff" and not empties_drawn():find("<", 1, true) and #store_buttons()[1].pictures == 0,
  "and the Mix button not lit, nothing it would change shown (asked for in play: the picture is no part of the button)")
name = mix_button()
mouse_at(name[3] + 2, name[4] + 3); step(2)
check(hex(mix_button().color) == LIT and mod_tip() == "", "the mouse on the button: lit, with no tooltip (asked for in play: the new flask's is the picture's alone)")
-- what making it would change (asked for in play): the flask it takes, the slot it goes in
check(empties_drawn():find("^potion x 2<%-1>#ffd966, jar") ~= nil, "and -1 in red in the flasks' number: " .. empties_drawn())
local minus
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == "-1" then minus = w end end
check(minus and hex(minus.color) == "ff7373", "(its red)")
local slot = store_buttons()[1]
check(slot.text == "Empty Slot" and #slot.pictures > 0 and slot.pictures[1][5] == 0.5 and slot.pictures[1].sx == 2,
  "the slot it goes in has its picture, faded, at twice the list's size, and no Selected in front of it (asked for in play)")
check(#store_buttons()[2].pictures == 0, "(the others none)")
mouse_at(20, 300); step(2)
check(hex(mix_button().color) == "ffffff" and layers_drawn("flask"):find(shade(WATER), 1, true) and mod_tip() == "", "the mouse elsewhere: the button white, the picture as bright, no tooltip")
check(not empties_drawn():find("<", 1, true) and #store_buttons()[1].pictures == 0, "and no -1, no picture in the slot")

-- A press on the Mix button ----------------------------------------------------------------------
press_at(outline[3] + 20, outline[4] + 20)
check(#entities_loaded == 0, "a press on the picture: nothing is made (asked for in play: the picture is no part of the button)")
printed = {}
press_at(name[3] + 2, name[4] + 3)
local flask = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "data/entities/items/pickup/potion_empty.xml" and #entities_loaded == 1 and carried(flask) and EntityHasTag(flask, "potion"),
  "a press on the Mix button: the game's empty flask is made, once, and given to the player")
check(contents(flask) == "oil=700;water=300", "holding what was picked: " .. contents(flask))
check(PC.amounts.water == 358 and PC.amounts.oil == 300 and PC.empties.flask == 1, "the cellar has that much less, and one empty flask fewer")
check(globals["potion_cellar_amounts"] == "bone=30;oil=300;sand=1307;water=358;water_temp=500" and globals["potion_cellar_empties"] == "1,1", "saved with the run")
check(printed[#printed] == "Potion Cellar: potion made", "with a message: " .. tostring(printed[#printed]))
mouse_at(20, 300); step(2)
check(PC.picked.flask.water == 300 and PC.picked.flask.oil == 300 and line_number("Water") == "36<-30>%" and line_number("Oil") == "30<-30>%" and select(2, mix_button())[2] == "60%",
  "what was picked stays picked, as far as there is still that much: the oil's 70 is now 30")

-- Mix Powders ------------------------------------------------------------------------------------
click = { match = "( ) Mix Powders" }; step(3); click = nil
check(drawn("button", "(x) Mix Powders") and settings["potion_cellar.page"] == "mix_pouch" and printed[#printed] == "Potion Cellar: Mix Powders selected",
  "a click on another page's name: that page is shown, kept in the mod's setting, with a message: " .. tostring(printed[#printed]))
check(empties_drawn() == "pouch x 1", "the pouch alone (asked for in play), nothing to choose: " .. empties_drawn())
names = {}
for _, w in ipairs(gui_log) do if w[1] == "text" and w.z and w.z > -1100 and w.color and w.color[1] == 1 then names[#names + 1] = w[2] end end
check(table.concat(names, ", ") == "Bone Dust, Sand", "the list: the powders there is some of: " .. table.concat(names, ", "))
outline, rows = picture("pouch")
check(outline and #rows == 14 and not picture("flask"), "the pouch's picture, large")
check(box_edge(ARROW + 2)[4] == mix_box[1] and box_edge(ARROW + 3)[3] == mix_box[2] and outline[3] == mix_box[3] and outline[4] == mix_box[4] and outline.sx == mix_box[5],
  "the picture and the Mix button where and as large as on Mix Potions (asked for in play: the button as tall on both)")
drag("Sand", 0, 1)
check(PC.picked.pouch.sand == 1307 and line_number("Sand") == "88<-88>%" and select(2, mix_button())[2] == "88%" and PC.picked_total("flask") == 600,
  "a line is picked for a pouch, of its 1500: all the sand there is, the flask's as it was")
check(new_flask_tip() == "Powder Pouch 88% Full / Contains: / Sand 88%", "the tooltip: a new powder pouch: " .. tostring(new_flask_tip()))
name = mix_button()
press_at(name[3] + 2, name[4] + 3)
local pouch = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "mods/potion_cellar/files/entities/pouch_empty.xml" and carried(pouch) and EntityHasTag(pouch, "powder_stash"), "a press on the Mix button: the mod's empty pouch is made and given to the player")
check(contents(pouch) == "sand=1307", "holding the sand and nothing else (the game's pouch would fill itself as it is made): " .. contents(pouch))
local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(not log:find("came holding", 1, true) and not log:find("switched off", 1, true), "it came empty, its filling script off: nothing had to be undone")
check(PC.amounts.sand == nil and PC.empties.pouch == 0 and PC.picked.pouch.sand == nil and printed[#printed] == "Potion Cellar: pouch made", "the cellar has no sand left, no empty pouch, and nothing of it picked")
check(hex(mix_button().color) == "999999" and mix_button()[2] == "Mix New Powder" and #tips() == 0 and mod_tip() == "",
  "no empty pouch left: the button is grey and reads Mix New Powder alone (asked for in play), with no tooltip while the mouse hasn't left it")
mouse_at(20, 300); step(2)
mouse_at(name[3] + 2, name[4] + 3); step(2)
check(hex(mix_button().color) == "999999" and #tips() == 0 and mod_tip() == "No Empty Pouches" and not drawn("text", "No Empty"),
  "the mouse back on it: still grey, the mod's tooltip saying why, No Empty Pouches (asked for in play)")
outline, rows = picture("pouch")
check(outline[5] == 0.3 and rows[1].alpha == 0.3 and layers_drawn("pouch") == shade(GLASS) .. "@0-100", "and the picture is faded and empty: " .. layers_drawn("pouch"))
press_at(outline[3] + 20, outline[4] + 20)
check(#entities_loaded == 2, "a press on it makes nothing")
mouse_at(20, 300); step(2)
check(not drawn("text", "Sand") and line("Bone Dust"), "Sand has left the list: there is none of it")
-- (what the stand-in gives for the game's own pouch file: one that has filled itself)
check(contents(EntityLoad("data/entities/items/pickup/powder_stash.xml", 0, 0)) == "sand=300", "(the game's own pouch comes filled: the mod's file is what keeps a new one empty)")
entities_loaded = {}

-- Reset Mixture ----------------------------------------------------------------------------------
PC.set_page("mix_flask"); step(2)
reset = drawn("text", "Reset Mixture")
mouse_at(reset[3] + 2, reset[4] + 3); step(2)
check(hex(drawn("text", "Reset Mixture").color) == LIT, "the mouse on Reset Mixture: lit")
sounds_before = #sounds
press_at(reset[3] + 2, reset[4] + 3)
mouse_at(20, 300); step(2)
check(sounds_since(sounds_before) == "data/audio/Desktop/ui.bank ui/button_click", "with the game's click: " .. sounds_since(sounds_before))
check(PC.picked_total("flask") == 0 and select(2, mix_button())[2] == "Potion Flask" and drawn("text", "36%") and not bars("Water").picked and globals["potion_cellar_picked"] == "",
  "a press on Reset Mixture: nothing is picked for a flask any more")
check(hex(drawn("text", "Reset Mixture").color) == "999999" and layers_drawn("flask") == shade(GLASS) .. "@0-100", "it is grey again, and the picture empty")

-- Exactly as much -------------------------------------------------------------------------------
-- (asked for in play: 1 hundredth of a flask is 1 hundredth of the inside's height, from the
-- first: layers of one hundredth each, one on another, each as tall)
local function of(name) for _, s in ipairs(PC.substances()) do if s.name == name and not s.potion then return s end end end
PC.set_picked(of("Water"), 10); PC.set_picked(of("Oil"), 10); PC.set_picked(of("Water - Temp"), 10); PC.set_picked(of("Oil"), 20)
step(2)
-- (Water - Temp is drawn in the water's colour: a child of it, with no Graphics of its own)
local TEMP = WATER
check(layers_drawn("flask") == shade(GLASS) .. "@4-100 " .. shade(TEMP) .. "@3-4 " .. shade(OIL) .. "@1-3 " .. shade(WATER) .. "@0-1",
  "1, then 1 (then 2), then 1 hundredth: each layer exactly its share of the height: " .. layers_drawn("flask"))
PC.reset_picked("flask"); PC.set_picked(of("Water"), 1); step(2)
check(layers_drawn("flask") == shade(GLASS) .. "@0.1-100 " .. shade(WATER) .. "@0-0.1", "a thousandth: a thousandth of the height: " .. layers_drawn("flask"))
PC.reset_picked("flask"); PC.save_cellar(); step(2)

-- An empty one ---------------------------------------------------------------------------------
name = mix_button()
press_at(name[3] + 2, name[4] + 3)
local empty = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(empty ~= pouch and carried(empty) and contents(empty) == "" and PC.empties.flask == 0, "Mix with nothing picked: an empty flask, out of the cellar")
mouse_at(20, 300); step(2)
local grey = mix_button()
check(grey[2] == "Mix New Potion" and hex(grey.color) == "999999" and not drawn("text", "No Empty"), "no empty flask left: grey, reading Mix New Potion alone (asked for in play)")
mouse_at(grey[3] + 2, grey[4] + 3); step(2)
local why_bottom = -1e9
for _, w in ipairs(gui_log) do if w[1] == "text" and w.z == -10100 then why_bottom = math.max(why_bottom, w[4] + 11) end end
check(#tips() == 0 and mod_tip() == "No Empty Flasks" and why_bottom <= box_edge(ARROW + 1)[4] - 10,
  "the mouse on it: the mod's tooltip above the button says why (asked for in play), and nothing of the new flask")
PC.set_picked(of("Water"), 100); step(2)
check(mix_button()[2] == "Mix New Potion" and not drawn("text", "10%"), "and with something picked, still Mix New Potion alone, with no number")
PC.reset_picked("flask"); mouse_at(20, 300); step(2)

-- No free slot ---------------------------------------------------------------------------------
PC.empties.flask = 1
step()
check(hex(mix_button().color) == "ffffff" and new_flask_tip() == "Potion Flask / Empty", "(an empty flask in the cellar, three items carried: the button is white)")
local fourth = new_entity("stone", INV_QUICK)
step()
name, percent = mix_button()
check(#tips() == 0 and name[2] == "No Free" and percent[2] == "Item Slots" and hex(name.color) == "999999" and picture("flask")[5] == 1,
  "the inventory's four slots for items taken: grey, the button saying why, No Free Item Slots, on two even lines, with no tooltip (asked for in play); the picture not faded, the cellar has an empty one")
mouse_at(name[3] + 2, name[4] + 3); step(2)
check(#tips() == 0 and mod_tip() == "", "nor with the mouse on it")
mouse_at(20, 300); step(2)
PC.make(PLAYER, "flask")
check(PC.empties.flask == 1 and pickups_refused == 0 and #ents[INV_QUICK].children == 5, "and nothing is made then")
EntityKill(fourth); end_of_frame()

-- A drag off the cell -----------------------------------------------------------------------------
-- (asked for in play: the slider pressed follows the mouse until it is let go, also off its
-- cell, and no other moves; the press is anywhere in the cell, here on its picture. The lines
-- here, two to a row: Oil, Water; Water - Temp under Oil)
PC.reset_picked("flask"); step(2)
local oil_t, water_t, temp_t = line("Oil"), line("Water"), line("Water - Temp")
mouse_at(along(oil_t, 0.05), oil_t[4] + 3); step()
mouse_down = true; step()
mouse_at(along(water_t, 0.3), water_t[4] + 3); step()
local all_oil = PC.picked.flask.oil
mouse_at(along(temp_t, 0.1), temp_t[4] + 3); step()
mouse_at(along(oil_t, 0.2), oil_t[4] + 3); step()
mouse_down = false; step(); mouse_at(20, 300); step(3)
check(all_oil == PC.amounts.oil and PC.picked.flask.oil == 200 and PC.picked.flask.water == nil and PC.picked.flask.water_temp == nil,
  "a press on Oil's picture, the mouse then over the other two lines and back: only Oil follows it (all there is, past its cell's end), the others not picked: " .. tostring(all_oil) .. ", " .. tostring(PC.picked.flask.oil))
-- (the cells' areas meet: one pixel under a cell's track, on the grid's line, is the next
-- row's cell; the space between the two columns, on the grid's line, the right one's)
mouse_at(along(temp_t, 0.5), temp_t[4] - 5 - 1 + 0.5); step()
mouse_down = true; step(); mouse_at(along(temp_t, 0.4), temp_t[4] - 5 - 1 + 0.5); step()
mouse_down = false; step(); mouse_at(20, 300); step(3)
mouse_at(track_x(water_t) - 1 + 0.5, water_t[4] + 3); step()
mouse_down = true; step(); mouse_at(along(water_t, 0.1), water_t[4] + 3); step()
mouse_down = false; step(); mouse_at(20, 300); step(3)
check(PC.picked.flask.water_temp == 400 and PC.picked.flask.water == 100 and PC.picked.flask.oil == 200,
  "a press on the grid's line above a cell, or left of it, takes that cell's slider: " .. tostring(PC.picked.flask.water_temp) .. ", " .. tostring(PC.picked.flask.water))
PC.reset_picked("flask"); PC.save_cellar(); step(2)

-- The Browse Cellar page has no sliders ------------------------------------------------------------
PC.set_page("view"); step(2)
-- (the bars' IDs are among the lines' pictures', from 3000; the list's grid lines' are from 7900)
local sliders = 0
for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == "data/debug/whitebox.png" and w[6] >= 3000 and w[6] < 7900 then sliders = sliders + 1 end end
check(line("Water") and sliders == 0, "on the Browse Cellar page a line has no bar")
drag("Water", 0.1, 0.5)
check(PC.picked_total("flask") == 0 and PC.widgets.grabbed() == nil, "and a drag on it picks nothing")

-- Saved with the run -----------------------------------------------------------------------------
PC.set_page("mix_flask"); step(2)
drag("Water - Temp", 0, 0.2)
drag("Oil", 0, 0.1)
check(globals["potion_cellar_picked"] == "flask:water_temp=200;flask:oil=100", "(two picked: " .. tostring(globals["potion_cellar_picked"]) .. ")")
save_and_reopen()
PC.picked, PC.pick_order = { flask = {}, pouch = {} }, { flask = {}, pouch = {} }
PC.load_cellar(); step()
local order = {}
for i, p in ipairs(PC.picked_list("flask")) do order[i] = p.id .. "=" .. p.amount end
check(table.concat(order, ";") == "water_temp=200;oil=100" and line_number("Oil") == "30<-10>%" and line_number("Water - Temp") == "50<-20>%", "after a save and quit: what was picked is picked still, in its order: " .. table.concat(order, ";"))
check(world_spills + world_shards + world_bursts == 0, "nothing was spilled or broken in all of it")
io.write("\nall checks passed\n")
