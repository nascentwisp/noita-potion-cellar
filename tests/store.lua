-- Storing a flask or a pouch, on the Store Items page: the buttons "Store all: Held Item / All
-- items" under the pages' names take the held one, or every one carried, into the cellar: what
-- each holds is added to the amounts and the flask or pouch itself to the empty ones, with
-- nothing of it reaching the world. (Any other item is kept whole: tests/misc_items.lua.) The list then shows how full each substance is, of one flask (or one
-- pouch), as a number and in its picture, as the game draws a carried flask; one there is none
-- of is faded, and "Show Unowned" unticked leaves those out. What the cellar holds is saved
-- with the run.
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
settings["potion_cellar.merge_display"] = false
settings["potion_cellar.panel_width"] = "300"
-- (and a taller screen and panel than the game's)
screen_ui = { 640, 480 }
settings["potion_cellar.panel_height"] = "440"
hold(WAND)
tap(KEY_CELLAR)
step(2)

-- Under the title bar -------------------------------------------------------------------------
local title, label, held, all = drawn("text", "POTION CELLAR"), drawn("text", "Store:"), drawn("text", "Held Item"), drawn("text", "All Items")
local slash, empties, filter = drawn("text", " / "), drawn("text", "Containers:"), drawn("text", "Filter By Name...")
local page = drawn("button", "(x) Store Items")
check(label and held and all and slash and empties, "under the title bar: the empty flasks and pouches, then Store: and the two buttons with a slash between them")
-- (the first line has the pictures, 16 tall, its text 5 under their top as a line of the list
-- has its name; the second line's letters are the padding under the pictures)
check(page and page[4] > title[4] and empties[4] > page[4] and label[4] == empties[4] - 5 + 16 + 4 and held[4] == label[4] and all[4] == label[4] and filter[4] > label[4],
  "on two lines under the pages' names, the containers first, then Store: with its buttons on its line, above the filter box")
-- the empty ones: "Containers:", a flask's picture and its number, a pouch's and its number
local function empties_drawn()
  local found, y = {}, drawn("text", "Containers:")[4] + 2 - 5
  for _, w in ipairs(gui_log) do
    if w[4] == y and w[1] == "image" and not w[2]:find("hit_area", 1, true) then found[#found + 1] = w[2]:match("([%w_]+)%.png$") .. "@" .. w[3] - empties[3]
    elseif w[4] == y - 2 + 5 and w[1] == "text" and w[2] ~= "Containers:" then found[#found + 1] = w[2] .. "@" .. w[3] - empties[3] end
  end
  return table.concat(found, " ")
end
-- ("Containers:" is 55 wide here, then 4; a picture 16, then 4, its number, x0; then 8 to the next picture)
check(empties_drawn() == "flask_outline@59 potion@59 x0@79 pouch_outline@97 pouch@97 x0@117 jar_outline@135 jar@135 x0@155 bottle_outline@173 bottle@173 x0@193 alchemist_outline@211 potion_alchemist@211 x0@231 flask_outline@249 potion@249 x0@269",
  "Containers:, a flask with its number, a pouch with its number, then the game's other flasks (tests/containers.lua): " .. empties_drawn())
-- ("Store:" is 30 wide here, then the padding)
check(held[3] == label[3] + 30 + 4 and slash[3] == held[3] + 45 and all[3] == slash[3] + 15, "the buttons one after the other, the padding after their label")
check(hex(held.color) == "999999" and hex(all.color) == "999999" and not drawn("button", "Held Item") and not drawn("button", "All Items"),
  "with no item carried: both are grey text, not buttons")
check(tip_of("text", "Held Item") == "You have no held item. Equip one first" and tip_of("text", "All Items") == "You have no items",
  "each with a tooltip that says why")
check(drawn("text", "Water").color[1] == 0.6 and pictures("Water").whole[5] == 0.3 and pictures("Water").outline[5] == 0.3 and drawn("text", "0%") and drawn("text", "0%").color[1] == 0.6,
  "nothing stored: every substance is faded, its name grey, and its number, 0%, grey too")

-- Held Item ------------------------------------------------------------------------------
local water = make_container("flask", { water = 658 })
local oil = make_container("flask", { oil = 1000 })
local sand = make_container("pouch", { sand = 1307, bone = 30 })
step()
check(drawn("button", "All Items") and not drawn("button", "Held Item"), "flasks carried, a wand held: All Items is a button, Held Item still grey")
hold(water); step()
check(drawn("button", "Held Item") and hex(drawn("button", "Held Item").color) == "ffffff" and tip_of("button", "Held Item") == nil, "a flask held: Held Item is a white button, with no tooltip")
printed = {}
click = { match = "Held Item" }; step()
check(not EntityGetIsAlive(water) and EntityGetIsAlive(oil) and EntityGetIsAlive(sand), "a click on it: the held flask is gone from the inventory, the others stay")
check(world_spills == 0 and world_shards == 0 and world_bursts == 0, "nothing of it reached the world: no spill, no shards, no burst")
check(PC.amounts.water == 658 and PC.empties.flask == 1 and PC.empties.pouch == 0, "the cellar has what it held, and one more empty flask")
check(globals["potion_cellar_amounts"] == "water=658" and globals["potion_cellar_empties"] == "1,0", "saved with the run")
check(printed[#printed] == "Potion Cellar: flask stored" and comps[inv2].f.mForceRefresh == true, "with a message, and the inventory told to draw itself again")
step()
check(empties_drawn():find("flask_outline@59 potion@59 x1@79 pouch_outline@97 pouch@97 x0@117 jar", 1, true) == 1, "the panel counts the empty flask: " .. empties_drawn())
check(not drawn("button", "Held Item") and tip_of("text", "Held Item") == nil, "the button is grey again, with no tooltip while the mouse hasn't left it")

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
-- (the panel is 300 wide here: two cells of 145, a cell beginning at its picture's left; "66%" is 15 wide)
check(col_w > 0 and drawn("text", "66%")[3] + 15 == p.outline[3] + 145 and drawn("text", "66%")[3] > p.outline[3] + 20 + 25 + 4,
  "the number is at its cell's right end, away from its name (asked for in play)")
check(p.top and p.fill and not p.whole and p.top[2] == GFX .. "fill/flask_07_top.png" and p.fill[2] == GFX .. "fill/flask_07_fill.png",
  "its picture in two parts, cut at the fill level's row: " .. tostring(p.top and p.top[2]))
check(hex(p.top.color) == "d9d9d9" and hex(p.fill.color) == "2f534c" and p.top[5] == 1 and p.fill[5] == 1 and p.outline[5] == 1,
  "the part above the level in the picture's own greys, the part below in the water's colour, both at 0.85 of their brightness as the game has them: " .. hex(p.fill.color))
check(pictures("Oil").whole and pictures("Oil").whole[5] == 0.3 and drawn("text", "Oil").color[1] == 0.6, "the others are still faded")

-- All Items ------------------------------------------------------------------------------
printed = {}
click = { match = "All Items" }; step()
check(not EntityGetIsAlive(oil) and not EntityGetIsAlive(sand) and world_spills + world_shards + world_bursts == 0, "a click on All Items: every flask and pouch carried is taken, nothing reaching the world")
check(PC.amounts.oil == 1000 and PC.amounts.sand == 1307 and PC.amounts.bone == 30 and PC.amounts.water == 658, "each material of each is added, a pouch's two as well")
check(PC.empties.flask == 2 and PC.empties.pouch == 1 and globals["potion_cellar_empties"] == "2,1" and globals["potion_cellar_amounts"] == "bone=30;oil=1000;sand=1307;water=658",
  "the flask and the pouch are counted, and all of it saved: " .. tostring(globals["potion_cellar_amounts"]))
check(printed[#printed] == "Potion Cellar: 2 items stored", "with a message that says how many")
step()
check(empties_drawn():find("flask_outline@59 potion@59 x2@79 pouch_outline@97 pouch@97 x1@117 jar", 1, true) == 1, "the panel counts them: " .. empties_drawn())
check(drawn("text", "100%") and pictures("Oil").fill[2] == GFX .. "fill/flask_03_fill.png" and pictures("Oil").top[2] == GFX .. "fill/flask_03_top.png",
  "a full flask's worth: 100%, the colour from row 3, the rim above it grey")
-- (1307 of a pouch's 1500 is 87.2 in a hundred: 88; 30 is 2)
check(drawn("text", "88%") and pictures("Sand").fill[2] == GFX .. "fill/pouch_04_fill.png" and pictures("Sand").top[2] == GFX .. "fill/pouch_04_top.png",
  "a powder is counted of a pouch's 1500, its pouch filled by the same rule: 88%, from row 4")
check(hex(pictures("Sand").fill.color) == "a19163", "in the colour of the picture sand is drawn with, at 0.85")
check(drawn("text", "2%") and pictures("Bone Dust").fill[2] == GFX .. "fill/pouch_13_fill.png" and hex(pictures("Bone Dust").fill.color) == "d9d9d9",
  "a little of something: its number rounded up, and the lowest row still in its colour (none known here: the picture's own)")
check(not drawn("button", "All Items") and not drawn("button", "Held Item"), "nothing left to store: both buttons grey")

-- Show Unowned --------------------------------------------------------------------------------
check(drawn("button", "[x] Show Unowned") and drawn("button", "[x] Show Unowned")[4] > drawn("button", "[x] Misc Items")[4], "the box Show Unowned, ticked, under the four that say what is listed")
check(drawn("text", "Whiskey") and drawn("text", "Whiskey").color[1] == 0.6, "ticked: the substances there is none of are listed, faded")
click = { match = "[x] Show Unowned" }; step(2)
local names = {}
for _, w in ipairs(gui_log) do if w[1] == "text" and w.color and w.color[1] == 1 and w[2] ~= "POTION CELLAR" and not w[2]:match("^x?%d+%%?$") then names[#names + 1] = w end end
-- (as the list is read: across a line, then the next)
table.sort(names, function(a, b) if a[4] ~= b[4] then return a[4] < b[4] end return a[3] < b[3] end)
for i, w in ipairs(names) do names[i] = w[2] end
check(settings["potion_cellar.show_unowned"] == false and table.concat(names, ", ") == "Bone Dust, Oil, Sand, Water" and not drawn("text", "Whiskey"),
  "unticked: only what the cellar has some of: " .. table.concat(names, ", "))
PC.set_filter("zzz"); step()
check(drawn("text", "All Items Hidden"), "the filter box's text leaving none of them: the list says all are hidden")
PC.set_filter(""); step()
PC.amounts = {}; step()
check(drawn("text", "All Items Hidden"), "unticked with nothing stored: the list says all are hidden")
PC.load_cellar(); step()
check(PC.amounts.water == 658 and PC.amounts.sand == 1307 and PC.empties.flask == 2 and PC.empties.pouch == 1 and drawn("text", "66%"), "read again from the run's values: what was stored is back")
PC.set_box("show_unowned", true); step()

-- Several materials on one line ---------------------------------------------------------------
local temp = make_container("flask", { water_temp = 500 })
hold(temp); step()
click = { match = "Held Item" }; step(2)
check(drawn("text", "66%") and drawn("text", "50%") and pictures("Water - Temp").fill, "another material of the same name, each on its own line: its own number")
PC.set_box("merge_display", true); step(2)
check(drawn("text", "116%") and not drawn("text", "66%") and pictures("Water").fill[2] == GFX .. "fill/flask_03_fill.png",
  "Merge Functionally Identical Items ticked: the one line of a material and its colour has all of both: 116%, its picture full")
PC.set_box("merge_display", false); step()

-- What isn't the game's plain flask ------------------------------------------------------------
-- (a flask of another look and a flask holding a material the list hasn't are each kept
-- whole, as any other item is: tests/misc_items.lua has those. None is poured into the
-- amounts. A potion mimic that is carried, an enemy, stays where it is. The game's jar is a
-- container of its own: tests/jar.lua.)
local before = PC.empties.flask
local jar = make_container("flask", { water = 100 }, { sprite = "data/ui_gfx/items/beer_bottle.png" })
local mimic = make_container("flask", { water = 100 }); add_tag(mimic, "mimic_potion")
local fire = make_container("flask", { water = 100, fire = 5 })
local other = make_container("flask", { oil = 10 }); add_tag(other, "ew_des")
hold(other); step()
check(tip_of("text", "Held Item") == "Entangled Worlds has not finished with your held item", "a flask another mod still manages: left, and the tooltip names the mod")
printed = {}
click = { match = "All Items" }; step()
local function whole(e) local c = comps[EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")].f.count_per_material_type; local n = 0; for _, v in ipairs(c) do n = n + v end; return EntityGetIsAlive(e) and n end
check(whole(jar) == 100 and whole(fire) == 105 and EntityGetParent(jar) ~= INV_QUICK and EntityGetParent(fire) ~= INV_QUICK,
  "All Items: the flask of another look and the flask with a material the list hasn't leave the inventory whole, holding what they held")
check(EntityGetParent(other) == INV_QUICK and EntityGetParent(mimic) == INV_QUICK and whole(mimic) == 100 and PC.empties.flask == before and PC.amounts.water == 658 and PC.amounts.fire == nil and printed[#printed] == "Potion Cellar: 2 items stored",
  "the other mod's and the potion mimic stay, and nothing is added to the amounts or the empty flasks")
hold(mimic); step()
check(tip_of("text", "Held Item") == "Your held item can't be stored", "the mimic held: Held Item is grey, its tooltip saying it can't be stored")
local empty = make_container("flask", {})
step()
click = { match = "All Items" }; step()
check(not EntityGetIsAlive(empty) and EntityGetParent(other) == INV_QUICK and PC.empties.flask == before + 1, "an empty flask is taken as one more empty flask")
check(world_spills + world_shards + world_bursts == 0, "still nothing reached the world")

-- The options hidden: the buttons stay ---------------------------------------------------------
PC.set_show_options(PLAYER, false); step(2)
check(drawn("button", "(x) Store Items") and drawn("text", "Store:") and drawn("text", "Held Item") and empties_drawn():find("flask_outline@59 potion@59 x4@79 pouch_outline@97 pouch@97 x1@117 jar", 1, true) == 1 and not drawn("text", "Filter By Name..."),
  "the panel's options hidden: the pages' names and the Store all part are still there")
local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(log:find("stored (held): flask", 1, true) and log:find("(water 658)", 1, true) and log:find("stored (all):", 1, true), "the log has what was stored")
io.write("\nall checks passed\n")
