-- Storing: the buttons "Store all: Held substance / All substances" under the panel's title
-- bar take the held flask or pouch, or every one carried, into the cellar: what each holds is
-- added to the amounts and the flask or pouch itself to the empty ones, with nothing of it
-- reaching the world. The list then shows how full each substance is, of one flask (or one
-- pouch), as a number and in its picture, as the game draws a carried flask; one there is none
-- of is faded, and "Show unowned" unticked leaves those out. What the cellar holds is saved
-- with the run.
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellDataChild _parent="water" name="water_temp" wang_color="ff112233" />
  <CellData name="oil" wang_color="ff3B3B3C" > <Graphics color="00000000" /> </CellData>
  <CellData name="sand" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
</Materials>
]]
dofile(MOD_ROOT .. "init.lua")
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end
-- the tooltip of the widget drawn just before it
local function tip_of(kind, key)
  for i, w in ipairs(gui_log) do
    if w[1] == kind and w[2] == key then return gui_log[i + 1] and gui_log[i + 1][1] == "tooltip" and gui_log[i + 1][2] or nil end
  end
end
-- the pictures on a name's line: its outline, and its picture or its picture's two parts
local function pictures(name)
  local text = drawn("text", name)
  if not text then return nil end
  local found = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[4] == text[4] + 2 - 5 and w[3] == text[3] - 20 then
      local kind = w[2]:match("_outline%.png$") and "outline" or w[2]:match("_(%a+)%.png$") or "whole"
      if kind ~= "top" and kind ~= "fill" and kind ~= "outline" then kind = "whole" end
      found[kind] = w
    end
  end
  return found, text
end
local GFX = "mods/potion_cellar/files/gfx/"
local inv2 = EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")
local function hold(e) comps[inv2].f.mActiveItem = e end

-- (every material its own line, so each has its own number; a panel wide enough for two
-- columns, so that every line is in view)
settings["potion_cellar.merge_variants"] = false
settings["potion_cellar.merge_colors"] = false
settings["potion_cellar.panel_width"] = "300"
hold(WAND)
inventory_open = true
step(2)

-- Under the title bar -------------------------------------------------------------------------
local title, label, held, all = drawn("text", "POTION CELLAR"), drawn("text", "Store all:"), drawn("text", "Held substance"), drawn("text", "All substances")
local slash, empties, filter = drawn("text", " / "), drawn("text", "Empty:"), drawn("text", "Filter by name...")
check(label and held and all and slash and empties, "under the title bar: Store all:, the two buttons with a slash between them, and the empty flasks and pouches")
-- (the third line has the pictures, 16 tall, its text 5 under their top as a line of the list has its name)
check(label[4] > title[4] and held[4] == label[4] + 10 and all[4] == held[4] and empties[4] == held[4] + 10 + 5 and filter[4] > empties[4] + 16 - 5,
  "on three lines, the letters the padding apart, above the filter box")
-- the empty ones: "Empty:", a flask's picture and its number, a pouch's and its number
local function empties_drawn()
  local found, y = {}, drawn("text", "Empty:")[4] + 2 - 5
  for _, w in ipairs(gui_log) do
    if w[4] == y and w[1] == "image" then found[#found + 1] = w[2]:match("([%w_]+)%.png$") .. "@" .. w[3] - empties[3]
    elseif w[4] == y - 2 + 5 and w[1] == "text" and w[2] ~= "Empty:" then found[#found + 1] = w[2] .. "@" .. w[3] - empties[3] end
  end
  return table.concat(found, " ")
end
-- ("Empty:" is 30 wide here, then 4; a picture 16, then 4, its number; then 8 to the next picture)
check(empties_drawn() == "flask_outline@34 potion@34 0@54 pouch_outline@67 pouch@67 0@87", "Empty:, a flask with its number, a pouch with its number: " .. empties_drawn())
check(held[3] == label[3] and slash[3] == held[3] + 70 and all[3] == slash[3] + 15, "the buttons one after the other, from the left")
check(hex(held.color) == "999999" and hex(all.color) == "999999" and not drawn("button", "Held substance") and not drawn("button", "All substances"),
  "with no flask and no pouch: both are grey text, not buttons")
check(tip_of("text", "Held substance") == "You have no held flask or pouch. Equip one first" and tip_of("text", "All substances") == "You have no flasks or pouches",
  "each with a tooltip that says why")
check(drawn("text", "Water").color[1] == 0.6 and pictures("Water").whole[5] == 0.3 and pictures("Water").outline[5] == 0.3 and not drawn("text", "0%"),
  "nothing stored: every substance is faded, its name grey, with no number")

-- Held substance ------------------------------------------------------------------------------
local water = make_container("flask", { water = 658 })
local oil = make_container("flask", { oil = 1000 })
local sand = make_container("pouch", { sand = 1307, bone = 30 })
step()
check(drawn("button", "All substances") and not drawn("button", "Held substance"), "flasks carried, a wand held: All substances is a button, Held substance still grey")
hold(water); step()
check(drawn("button", "Held substance") and hex(drawn("button", "Held substance").color) == "ffffff" and tip_of("button", "Held substance") == nil, "a flask held: Held substance is a white button, with no tooltip")
printed = {}
click = { match = "Held substance" }; step()
check(not EntityGetIsAlive(water) and EntityGetIsAlive(oil) and EntityGetIsAlive(sand), "a click on it: the held flask is gone from the inventory, the others stay")
check(world_spills == 0 and world_shards == 0 and world_bursts == 0, "nothing of it reached the world: no spill, no shards, no burst")
check(PC.amounts.water == 658 and PC.empties.flask == 1 and PC.empties.pouch == 0, "the cellar has what it held, and one more empty flask")
check(globals["potion_cellar_amounts"] == "water=658" and globals["potion_cellar_empties"] == "1,0", "saved with the run")
check(printed[#printed] == "Potion Cellar: flask stored" and comps[inv2].f.mForceRefresh == true, "with a message, and the inventory told to draw itself again")
step()
check(empties_drawn() == "flask_outline@34 potion@34 1@54 pouch_outline@67 pouch@67 0@87", "the panel counts the empty flask: " .. empties_drawn())
check(not drawn("button", "Held substance") and tip_of("text", "Held substance") == nil, "the button is grey again, with no tooltip while the mouse hasn't left it")

-- How full ------------------------------------------------------------------------------------
-- (658 of a flask's 1000: 66 in a hundred, rounded up. The picture is in the colour from the
-- row whose middle is at 0.18 + (1 - 0.66) * 0.67 of its height: row 7 of the 16)
local p, text = pictures("Water")
check(text.color[1] == 1 and drawn("text", "66%") and drawn("text", "66%")[4] == text[4], "Water's name is white, with how full it is on its line: 66%")
-- (a column's width: from one column's pictures to the next one's, less the padding between them)
local xs = {}
for _, w in ipairs(gui_log) do if w[1] == "image" and w[2]:find("_outline", 1, true) then xs[w[3]] = true end end
local left, right
for x in pairs(xs) do left, right = math.min(left or x, x), math.max(right or x, x) end
local col_w = right - left - 4
-- (the name begins 20 after the picture's left; "Water" is 25 wide here, then the padding)
check(col_w > 0 and drawn("text", "66%")[3] == p.outline[3] + 20 + 25 + 4, "the number is right after its name, the padding between them")
check(p.top and p.fill and not p.whole and p.top[2] == GFX .. "fill/flask_07_top.png" and p.fill[2] == GFX .. "fill/flask_07_fill.png",
  "its picture in two parts, cut at the fill level's row: " .. tostring(p.top and p.top[2]))
check(hex(p.top.color) == "d9d9d9" and hex(p.fill.color) == "2f534c" and p.top[5] == 1 and p.fill[5] == 1 and p.outline[5] == 1,
  "the part above the level in the picture's own greys, the part below in the water's colour, both at 0.85 of their brightness as the game has them: " .. hex(p.fill.color))
check(pictures("Oil").whole and pictures("Oil").whole[5] == 0.3 and drawn("text", "Oil").color[1] == 0.6, "the others are still faded")

-- All substances ------------------------------------------------------------------------------
printed = {}
click = { match = "All substances" }; step()
check(not EntityGetIsAlive(oil) and not EntityGetIsAlive(sand) and world_spills + world_shards + world_bursts == 0, "a click on All substances: every flask and pouch carried is taken, nothing reaching the world")
check(PC.amounts.oil == 1000 and PC.amounts.sand == 1307 and PC.amounts.bone == 30 and PC.amounts.water == 658, "each material of each is added, a pouch's two as well")
check(PC.empties.flask == 2 and PC.empties.pouch == 1 and globals["potion_cellar_empties"] == "2,1" and globals["potion_cellar_amounts"] == "bone=30;oil=1000;sand=1307;water=658",
  "the flask and the pouch are counted, and all of it saved: " .. tostring(globals["potion_cellar_amounts"]))
check(printed[#printed] == "Potion Cellar: 2 flasks and pouches stored", "with a message that says how many")
step()
check(empties_drawn() == "flask_outline@34 potion@34 2@54 pouch_outline@67 pouch@67 1@87", "the panel counts them: " .. empties_drawn())
check(drawn("text", "100%") and pictures("Oil").fill[2] == GFX .. "fill/flask_03_fill.png" and pictures("Oil").top[2] == GFX .. "fill/flask_03_top.png",
  "a full flask's worth: 100%, the colour from row 3, the rim above it grey")
-- (1307 of a pouch's 1500 is 87.2 in a hundred: 88; 30 is 2)
check(drawn("text", "88%") and pictures("Sand").fill[2] == GFX .. "fill/pouch_04_fill.png" and pictures("Sand").top[2] == GFX .. "fill/pouch_04_top.png",
  "a powder is counted of a pouch's 1500, its pouch filled by the same rule: 88%, from row 4")
check(hex(pictures("Sand").fill.color) == "a19163", "in the colour of the picture sand is drawn with, at 0.85")
check(drawn("text", "2%") and pictures("Bone Dust").fill[2] == GFX .. "fill/pouch_13_fill.png" and hex(pictures("Bone Dust").fill.color) == "d9d9d9",
  "a little of something: its number rounded up, and the lowest row still in its colour (none known here: the picture's own)")
check(not drawn("button", "All substances") and not drawn("button", "Held substance"), "nothing left to store: both buttons grey")

-- Show unowned --------------------------------------------------------------------------------
check(drawn("button", "[x] Show unowned") and drawn("button", "[x] Show unowned")[4] < drawn("button", "[x] Show potions")[4], "the box Show unowned, ticked, above the others")
check(drawn("text", "Whiskey") and drawn("text", "Whiskey").color[1] == 0.6, "ticked: the substances there is none of are listed, faded")
click = { match = "[x] Show unowned" }; step(2)
local names = {}
for _, w in ipairs(gui_log) do if w[1] == "text" and w.color and w.color[1] == 1 and w[2] ~= "POTION CELLAR" and not w[2]:match("^%d+$") then names[#names + 1] = w[2] end end
check(settings["potion_cellar.show_unowned"] == false and table.concat(names, ", ") == "Bone Dust, Oil, Sand, Water" and not drawn("text", "Whiskey"),
  "unticked: only what the cellar has some of: " .. table.concat(names, ", "))
PC.set_filter("zzz"); step()
check(drawn("text", "All substances hidden"), "the filter box's text leaving none of them: the list says all are hidden")
PC.set_filter(""); step()
PC.amounts = {}; step()
check(drawn("text", "All substances hidden"), "unticked with nothing stored: the list says all are hidden")
PC.load_cellar(); step()
check(PC.amounts.water == 658 and PC.amounts.sand == 1307 and PC.empties.flask == 2 and PC.empties.pouch == 1 and drawn("text", "66%"), "read again from the run's values: what was stored is back")
PC.set_box("show_unowned", true); step()

-- Several materials on one line ---------------------------------------------------------------
local temp = make_container("flask", { water_temp = 500 })
hold(temp); step()
click = { match = "Held substance" }; step(2)
check(drawn("text", "66%") and drawn("text", "50%") and pictures("Water (Temp)").fill, "another material of the same name, each on its own line: its own number")
PC.set_box("merge_variants", true); step(2)
check(drawn("text", "116%") and not drawn("text", "66%") and pictures("Water").fill[2] == GFX .. "fill/flask_03_fill.png",
  "Merge functional variants ticked: the name's one line has all of them: 116%, its picture full")
PC.set_box("merge_variants", false); step()

-- What is left alone --------------------------------------------------------------------------
local before = PC.empties.flask
local jar = make_container("flask", { water = 100 }, { sprite = "data/ui_gfx/items/jar.png" })
local mimic = make_container("flask", { water = 100 }); add_tag(mimic, "mimic_potion")
hold(jar); step()
check(not drawn("button", "Held substance") and not drawn("button", "All substances"), "a jar and a potion mimic aren't the game's plain flask: no button takes them")
local fire = make_container("flask", { water = 100, fire = 5 })
hold(fire); step()
check(not drawn("button", "Held substance") and tip_of("text", "Held substance") == "Your held item holds a material that is not in the list"
  and tip_of("text", "All substances") == "Your flasks and pouches hold materials that are not in the list", "a flask with a material the list hasn't: left, and the tooltips say so")
local other = make_container("flask", { oil = 10 }); add_tag(other, "ew_des")
hold(other); step()
check(tip_of("text", "Held substance") == "Entangled Worlds has not finished with your held item", "a flask another mod still manages: left, and the tooltip names the mod")
local empty = make_container("flask", {})
step()
click = { match = "All substances" }; step()
check(not EntityGetIsAlive(empty) and EntityGetIsAlive(jar) and EntityGetIsAlive(mimic) and EntityGetIsAlive(fire) and EntityGetIsAlive(other) and PC.empties.flask == before + 1,
  "All substances takes the one it can, an empty flask, as one more empty flask, and leaves the rest")
check(PC.amounts.water == 658 and PC.amounts.fire == nil, "and nothing of what the others hold")
check(world_spills + world_shards + world_bursts == 0, "still nothing reached the world")

-- The options hidden: the buttons stay ---------------------------------------------------------
PC.set_show_options(PLAYER, false); step(2)
check(drawn("text", "Store all:") and drawn("text", "Held substance") and empties_drawn() == "flask_outline@34 potion@34 4@54 pouch_outline@67 pouch@67 1@87" and not drawn("text", "Filter by name..."),
  "the panel's options hidden: the Store all part is still there")
local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(log:find("stored (held): flask", 1, true) and log:find("(water 658)", 1, true) and log:find("stored (all):", 1, true), "the log has what was stored")
io.write("\nall checks passed\n")
