-- Storing a flask or a pouch, on the Store Items page (asked for in play): under the empty
-- containers, a large button for each of the inventory's four slots for items, with its item's
-- picture and "Store" and its name, and "Store All"; a press takes that item, or every
-- one carried, into the cellar: what each holds is added to the amounts and the flask or pouch
-- itself to the empty ones, with nothing of it reaching the world. (Any other item is kept
-- whole: tests/misc_items.lua.) The mouse on a button shows, after each container's number, in
-- green, how many more storing would give (tests/containers.lua has more of it). The View
-- Items page's list then shows how full each substance is, of one flask (or one pouch), as a
-- number and in its picture, as the game draws a carried flask; one there is none of is
-- faded, and "Show Unowned" unticked leaves those out. What the cellar holds is saved with the
-- run.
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
PC.panel_parts.usual.w = 300
-- (and a taller screen and panel than the game's)
screen_ui = { 640, 480 }
PC.panel_parts.usual.h = 435
hold(WAND)
tap(KEY_CELLAR)
step(2)

-- The pages ------------------------------------------------------------------------------------
-- (the ones that put items in the inventory show what it holds and store it: no page of its
-- own for storing, asked for in play)
local title, filter = drawn("text", "POTION CELLAR"), drawn("text", "Filter By Name...")
check(drawn("button", "(x) Browse Cellar") and filter and not drawn("button", "( ) Store Items") and #store_containers() == 0 and not drawn("text", "Store All"),
  "the Browse Cellar page, the first: its list and filter box, no containers and no Store buttons, and no Store Items page")
local slots_at = nil
for _, page in ipairs({ "mix_flask", "mix_pouch", "retrieve" }) do
  PC.set_page(page); step(2)
  local cells, name = store_containers(), drawn("button", "(x) " .. PC.text.page[page])
  local filter_box, first = drawn("text", "Filter By Name..."), store_buttons()[1]
  check(name and first and first.y > name[4] and store_button("Store All") and filter_box and filter_box[4] > store_button("Store All").y,
    PC.text.page[page] .. ": the Store buttons under the title bar, then the filter box and the list")
  if page == "retrieve" then
    check(#cells == 0, "Retrieve Misc Items: no containers (asked for in play: they are of no use there)")
  else
    check(#cells > 0 and cells[1].picture[4] > first.y + first.h and filter_box[4] > cells[1].picture[4], "the containers under the Store buttons, above the filter box")
  end
  -- (asked for in play: the slots don't move from page to page)
  slots_at = slots_at or (first.x .. "," .. first.y)
  check(slots_at == first.x .. "," .. first.y, "the first slot's button in the same place on every page: " .. first.x .. "," .. first.y)
end
-- the empty ones: each container's picture and number (store_containers: "potion 2x, ..."),
-- those of Mix Potions, then of Mix Powders
local function empties_drawn()
  local was = PC.page()
  PC.set_page("mix_flask"); step(2)
  local _, text = store_containers()
  PC.set_page("mix_pouch"); step(2)
  local _, pouch = store_containers()
  PC.set_page(was); step(2)
  return text .. ", " .. pouch
end
-- the Store buttons, in the order they are drawn: each one's title
local function titles()
  local found = {}
  for i, b in ipairs(store_buttons()) do found[i] = b.named or b.text end
  return table.concat(found, ", ")
end
-- the pictures drawn in a button, at twice their size
local function big(b)
  local found = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w.sx == 2 and w[3] >= b.x and w[3] < b.x + b.w and w[4] >= b.y and w[4] < b.y + b.h then
      found[#found + 1] = w
    end
  end
  return found
end
local G = "#999999 faded"
-- (none of the flask either: it isn't gold, chosen, as a new potion can't be made in it; asked
-- for in play)
check(empties_drawn() == "potion 0x" .. G .. ", jar 0x" .. G .. ", bottle 0x" .. G .. ", potion_alchemist 0x" .. G .. ", potion 0x" .. G .. ", pouch 0x" .. G,
  "Mix Potions: a flask with its number, then the game's other flasks (tests/containers.lua); Mix Powders: the pouch alone; none of each: " .. empties_drawn())
PC.set_page("mix_flask"); step(2)
check(not drawn("text", "Containers:"), "no label before the containers (asked for in play)")
local box_bottom = store_buttons()[1].y + 40
PC.set_page("retrieve"); step(2)
check(titles() == "Selected Empty Slot, Empty Slot, Empty Slot, Empty Slot, Store All", "no item carried: four empty slots, the first the one a new item goes in, and Store All: " .. titles())
local buttons = store_buttons()
local every, first = store_button("Store All"), store_button("Selected Empty Slot")
local same = true
for i = 1, 4 do local b = buttons[i]; same = same and b.w == 40 and b.h == 40 and b.box[2] and b.box.sx == 2 end
check(same, "the four slots' buttons the game's item slot picture at twice its size, 40 x 40 (asked for in play: one size, as the item slots)")
check(every.w == 80 and every.h == 40 and hex(every.edge) == "999999" and not every.lit, "Store All a box button of its own, 80 x 40 (asked for in play: not like a fifth slot), grey with nothing to store")
check(first.lines[2][2] == "Empty Slot" and first.lines[2][4] + 2 == first.y + 40 + 4, "the title under the box, the padding between them")
check(first.lines[1][2] == "Selected" and first.lines[1][4] > first.y and first.lines[1][4] < first.y + 40 and first.lines[1][3] >= first.x and first.lines[1][3] + 40 <= first.x + 40
  and hex(first.lines[1].color) == "ffd966" and hex(first.lines[2].color) == "ffd966",
  "the slot a new item goes in: Selected inside its box (asked for in play), and Empty Slot under it, both gold")
-- (the row begins left of the part: the first column's title, "Empty Slot" here, at the part's left)
-- (the part's left: the panel's area, then the padding less the 1 the kit counts inside the
-- border, as for everything the panel holds)
check(first.lines[2][3] == panel()[2] + 3, "the first title at the part's left (asked for in play: less room left of the slots): " .. first.lines[2][3] .. " for " .. panel()[2] + 3)
-- (a button is 80 wide, its box in its middle: the padding between two, four times that before Store All)
-- (the tests' panel is 300 wide: three to a line)
check(buttons[2].x == buttons[1].x + 80 + 4 and buttons[3].x == buttons[2].x + 84 and buttons[4].x == buttons[1].x and buttons[4].y > buttons[1].y and every.x == buttons[4].x - 20 + 80 + 16,
  "the padding between two buttons, and four times before Store All, a little apart (asked for in play), or on the next line")
PC.set_page("mix_flask"); step(2)
-- (the buttons are as tall as the box, the padding, and one line of title here; the
-- tests' narrow panel leaves the left part room for one on a line)
local bottom, right = 0, 0
for _, b in ipairs(store_buttons()) do bottom = math.max(bottom, b.y + 40 + 4 + 6); right = math.max(right, b.x + (b.w == 40 and 60 or 80)) end
local new_flask
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.MIX_OUTLINE then new_flask = w end end
check(store_containers()[1].picture[4] == bottom + 4, "the containers the padding under the buttons' titles, as many lines as the slots' titles take, here one (asked for in play: no room kept for more; Selected inside the box): " .. store_containers()[1].picture[4] .. " for " .. bottom)
check(new_flask and new_flask[3] >= right + 16 and new_flask[4] >= store_buttons()[1].y, "the new flask right of them (asked for in play)")
check(store_containers()[1].picture[3] == store_buttons()[1].x, "the containers begin under the first slot's box (asked for in play)")
PC.set_page("retrieve"); step(2)
check(hex(every.title.color) == "999999" and every.tip == "You have no items", "Store All grey, with a tooltip that says why")
local function slot_colors()
  local t = {}
  for i = 1, 4 do t[i] = hex(store_buttons()[i].title.color) end
  return table.concat(t, " ")
end
check(slot_colors() == "ffd966 999999 999999 999999" and first.tip == nil and first.lit and not buttons[2].lit,
  "the first empty slot, the one a new item goes in, in gold, its box the game's lit one; the others grey; no tooltip: " .. slot_colors())
-- choosing another (asked for in play: where a new potion or a retrieved item goes)
hover_store("Empty Slot", 2)
check(slot_colors() == "ffd966 999999 ffffb3 999999" and store_buttons()[3].lit, "the mouse on another: lit, in the game's yellow: " .. slot_colors())
press_store("Empty Slot", true, 2)
check(PC.chosen_slot == 2 and PC.target_slot(PLAYER) == 2 and slot_colors() == "999999 999999 ffd966 999999" and store_buttons()[3].text == "Selected Empty Slot",
  "a press on it: it is the one now (slot 2, counted from 0), \"Selected Empty Slot\": " .. slot_colors())
check(GlobalsGetValue("potion_cellar_debug_log", ""):find("new items go in item slot 2", 1, true), "and the log says so")
PC.chosen_slot = nil; step(2)
PC.set_page("view"); step(2)
check(drawn("text", "Water").color[1] == 0.6 and pictures("Water").whole[5] == 0.3 and pictures("Water").outline[5] == 0.3 and drawn("text", "0%") and drawn("text", "0%").color[1] == 0.6,
  "nothing stored: every substance is faded, its name grey, and its number, 0%, grey too")

-- A slot's button --------------------------------------------------------------------------------
local water = make_container("flask", { water = 658 })
local oil = make_container("flask", { oil = 1000 })
local sand = make_container("pouch", { sand = 1307, bone = 30 })
PC.set_page("retrieve"); step(2)
-- (the name the game gives each while it is held: its material, most first, then how full,
-- rounded up: 658 of 1000 is 66%; the pouch 1337 of 1500, 90%)
check(titles() == "Store Water Potion (66% Full), Store Oil Potion (100% Full), Store Sand+Bone Dust Pouch (90% Full), Selected Empty Slot, Store All",
  "(two flasks and a pouch carried, in the slots' order, named by the stand-in as the game names them while held: " .. titles() .. ")")
local b = store_button("Store Water Potion (66% Full)")
check(#b.lines == 1 and b.text == "Store Item" and store_button("Store Sand+Bone Dust Pouch (90% Full)").text == "Store Item", "each slot's button with an item says Store Item (asked for in play), on one line")
check(hex(b.title.color) == "ffffff" and b.tip == nil and hex(store_button("Store All").title.color) == "ffffff", "white, with no tooltip of the game's; Store All too")
local fill = nil
for _, w in ipairs(b.pictures) do if w[2]:find("_fill.png", 1, true) then fill = w end end
check(b.pictures[1][2]:find("flask_outline", 1, true) and b.pictures[1].sx == 2 and fill and fill[2] == GFX .. "fill/flask_07_fill.png" and hex(fill.color) == "2f534c",
  "its picture: the flask at twice the list's size, filled as the list draws it, in the water's colour: " .. tostring(fill and fill[2]))
PC.set_page("mix_flask"); step(2)
hover_store("Store Water Potion (66% Full)")
check(select(2, store_containers()):find("^potion 0<%+1>x#999999 faded, jar 0x") ~= nil, "the mouse on it: a green +1 in the flasks' number")
-- (what it holds: the mod's own tooltip, its lines at the game's tooltips' layer)
local function tip_lines()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.z == -10100 then t[#t + 1] = w[2] end end
  return table.concat(t, " / ")
end
check(tip_lines() == "Potion Flask 66% Full / Contains: /     Water 66%", "and a tooltip (asked for in play): the container and how full, Contains:, then each material it holds and how full of it: " .. tip_lines())
hover_store("Store Sand+Bone Dust Pouch (90% Full)")
check(tip_lines() == "Powder Pouch 90% Full / Contains: /     Sand 87% /     Bone Dust 2%", "the pouch's, the most first: " .. tip_lines())
mouse_at_ui(20, 300); step(2)
check(not select(2, store_containers()):find("<", 1, true) and tip_lines() == "", "and none of it once the mouse has left it")
hover_store("Store All")
check(select(2, store_containers()):find("^potion 0<%+2>x#999999 faded, jar") ~= nil and tip_lines() == "",
  "on Store All: +2 flasks, and no tooltip: " .. select(2, store_containers()) .. " | " .. tip_lines())
mouse_at_ui(20, 300); step(2)
PC.set_page("mix_pouch"); step(2)
hover_store("Store All")
check(select(2, store_containers()) == "pouch 0<+1>x#999999 faded", "on Mix Powders: +1 pouch: " .. select(2, store_containers()))
mouse_at_ui(20, 300); step(2)
-- Store All's box holds the items' pictures, at the list's size, two by two in the slots' order
local small = store_button("Store All").pictures
check(#small >= 3 and small[1].sx == 1 and small[1][2]:find("flask_outline", 1, true), "Store All's box: the items' pictures, at the list's size")
PC.set_page("retrieve"); step(2)
printed = {}
press_store("Store Water Potion (66% Full)")
check(not EntityGetIsAlive(water) and EntityGetIsAlive(oil) and EntityGetIsAlive(sand), "a press on it: that flask is gone from the inventory, the others stay")
check(world_spills == 0 and world_shards == 0 and world_bursts == 0, "nothing of it reached the world: no spill, no shards, no burst")
check(PC.amounts.water == 658 and PC.empties.flask == 1 and PC.empties.pouch == 0, "the cellar has what it held, and one more empty flask")
check(globals["potion_cellar_amounts"] == "water=658" and globals["potion_cellar_empties"] == "1,0", "saved with the run")
check(printed[#printed] == "Potion Cellar: flask stored" and comps[inv2].f.mForceRefresh == true, "with a message, and the inventory told to draw itself again")
check(empties_drawn():find("^potion 1x#ffd966, jar") ~= nil and empties_drawn():find("pouch 0x", 1, true), "the panel counts the empty flask: " .. empties_drawn())
PC.set_page("retrieve"); step(2)
check(titles():find("^Selected Empty Slot, Store Oil Potion") ~= nil, "its slot is empty now, the first empty one: " .. titles())
PC.set_page("view"); step(2)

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

-- Store All ------------------------------------------------------------------------
printed = {}
press_store("Store All")
check(not EntityGetIsAlive(oil) and not EntityGetIsAlive(sand) and world_spills + world_shards + world_bursts == 0, "a press on Store All: every flask and pouch carried is taken, nothing reaching the world")
check(PC.amounts.oil == 1000 and PC.amounts.sand == 1307 and PC.amounts.bone == 30 and PC.amounts.water == 658, "each material of each is added, a pouch's two as well")
check(PC.empties.flask == 2 and PC.empties.pouch == 1 and globals["potion_cellar_empties"] == "2,1" and globals["potion_cellar_amounts"] == "bone=30;oil=1000;sand=1307;water=658",
  "the flask and the pouch are counted, and all of it saved: " .. tostring(globals["potion_cellar_amounts"]))
check(printed[#printed] == "Potion Cellar: 2 items stored", "with a message that says how many: " .. tostring(printed[#printed]))
step()
check(empties_drawn():find("^potion 2x#ffd966, jar") ~= nil and empties_drawn():find("pouch 1x$") ~= nil, "the panel counts them: " .. empties_drawn())
check(drawn("text", "100%") and pictures("Oil").fill[2] == GFX .. "fill/flask_03_fill.png" and pictures("Oil").top[2] == GFX .. "fill/flask_03_top.png",
  "a full flask's worth: 100%, the colour from row 3, the rim above it grey")
-- (1307 of a pouch's 1500 is 87.2 in a hundred: 88; 30 is 2)
check(drawn("text", "88%") and pictures("Sand").fill[2] == GFX .. "fill/pouch_04_fill.png" and pictures("Sand").top[2] == GFX .. "fill/pouch_04_top.png",
  "a powder is counted of a pouch's 1500, its pouch filled by the same rule: 88%, from row 4")
check(hex(pictures("Sand").fill.color) == "a19163", "in the colour of the picture sand is drawn with, at 0.85")
check(drawn("text", "2%") and pictures("Bone Dust").fill[2] == GFX .. "fill/pouch_13_fill.png" and hex(pictures("Bone Dust").fill.color) == "d9d9d9",
  "a little of something: its number rounded up, and the lowest row still in its colour (none known here: the picture's own)")
PC.set_page("retrieve"); step(2)
check(titles() == "Selected Empty Slot, Empty Slot, Empty Slot, Empty Slot, Store All" and hex(store_button("Store All").title.color) == "999999", "nothing left to store: Store All grey")
PC.set_page("view"); step(2)

-- Show Unowned --------------------------------------------------------------------------------
check(drawn("button", "[x] Show Unowned") and drawn("button", "[x] Show Unowned")[4] < drawn("button", "[x] Misc")[4], "the box Show Unowned, ticked, on the Options line above the four that say what is listed")
check(drawn("text", "Whiskey") and drawn("text", "Whiskey").color[1] == 0.6, "ticked: the substances there is none of are listed, faded")
click = { match = "[x] Show Unowned" }; step(2)
local names = {}
for _, w in ipairs(gui_log) do if w[1] == "text" and w.color and w.color[1] == 1 and w[2] ~= "POTION CELLAR" and not w[2]:match("^%d+[x%%]?$") then names[#names + 1] = w end end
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

-- What storing would add to the list's lines ---------------------------------------------------
-- (asked for in play: in green, on each line the list shows; the Mix pages list what the cellar
-- has. The list filtered, so the lines are in view under the taller top part)
local more_water = make_container("flask", { water = 200, oil = 100 })
PC.set_page("mix_flask"); PC.set_filter("water"); step(2)
hover_store("Store Water+Oil Potion (30% Full)")
local plus = drawn("text", "+20")
check(plus and hex(plus.color) == "73ff73" and drawn("text", "66")[4] == plus[4] and plus[3] == drawn("text", "66")[3] + 10 and drawn("text", "%")[3] == plus[3] + 15,
  "the mouse on a Store button: on the line of each material it holds, in green how much more storing it gives: 66+20%")
PC.set_filter("oil"); step(2)
check(drawn("text", "100") and drawn("text", "+10") and hex(drawn("text", "+10").color) == "73ff73", "and 100+10%")
mouse_at_ui(20, 300); step(2)
check(not drawn("text", "+10") and drawn("text", "100%"), "none once the mouse has left it")
press_store("Store Water+Oil Potion (30% Full)")
PC.amounts.water, PC.amounts.oil, PC.empties.flask = 658, 1000, PC.empties.flask - 1
PC.set_filter(""); PC.set_page("view"); step(2)

-- Several materials on one line ---------------------------------------------------------------
local temp = make_container("flask", { water_temp = 500 })
step()
press_store("Store Water Potion (50% Full)")
check(drawn("text", "66%") and drawn("text", "50%") and pictures("Water - Temp").fill, "another material of the same name, each on its own line: its own number")
PC.set_box("merge_display", true); step(2)
check(drawn("text", "116%") and not drawn("text", "66%") and pictures("Water").fill[2] == GFX .. "fill/flask_03_fill.png",
  "Merge Visual Variants ticked: the one line of a material and its colour has all of both: 116%, its picture full")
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
PC.set_page("retrieve"); step(2)
local theirs = store_button("Store Oil Potion (1% Full)")
check(titles() == "Store Water Potion (10% Full), Store Water Potion (10% Full), Store Water Potion (11% Full), Store Oil Potion (1% Full), Store All" and theirs and hex(theirs.title.color) == "999999" and theirs.tip == "Entangled Worlds has not finished with this item",
  "a flask another mod still manages: grey, and the tooltip names the mod: " .. titles())
local mimics = store_button("Store Water Potion (10% Full)", 2)
check(hex(mimics.title.color) == "999999" and mimics.tip == "This item can't be stored", "the mimic: grey, its tooltip saying it can't be stored")
PC.set_page("view"); step(2)
printed = {}
press_store("Store All")
local function whole(e) local c = comps[EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")].f.count_per_material_type; local n = 0; for _, v in ipairs(c) do n = n + v end; return EntityGetIsAlive(e) and n end
check(whole(jar) == 100 and whole(fire) == 105 and EntityGetParent(jar) ~= INV_QUICK and EntityGetParent(fire) ~= INV_QUICK,
  "Store All: the flask of another look and the flask with a material the list hasn't leave the inventory whole, holding what they held")
check(EntityGetParent(other) == INV_QUICK and EntityGetParent(mimic) == INV_QUICK and whole(mimic) == 100 and PC.empties.flask == before and PC.amounts.water == 658 and PC.amounts.fire == nil and printed[#printed] == "Potion Cellar: 2 items stored",
  "the other mod's and the potion mimic stay, and nothing is added to the amounts or the empty flasks")
local empty = make_container("flask", {})
step()
press_store("Store All")
check(not EntityGetIsAlive(empty) and EntityGetParent(other) == INV_QUICK and PC.empties.flask == before + 1, "an empty flask is taken as one more empty flask")
check(world_spills + world_shards + world_bursts == 0, "still nothing reached the world")

local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(log:find("stored (one): flask", 1, true) and log:find("(water 658)", 1, true) and log:find("stored (all):", 1, true), "the log has what was stored")

-- The held flask --------------------------------------------------------------------------------
-- (seen in play: a held flask stored, the game went on naming it as the one in hand, gone)
local held = make_container("flask", { water = 100 })
hold(held); step(2)
PC.store(PLAYER, held); step(2)
check(not EntityGetIsAlive(held) and comps[inv2].f.mActiveItem == WAND, "a held flask stored: the game is told to hold the wand")
check(GlobalsGetValue("potion_cellar_debug_log", ""):find("held: held instead: " .. WAND, 1, true), "the log says so")
io.write("\nall checks passed\n")
