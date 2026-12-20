-- Storing a flask or a pouch (asked for in play), on the pages that put items in the inventory
-- (Mix Potions, Manage Items): in the row under the list, a large button
-- for each of the inventory's four slots for items, with its item's picture and "Item Slot"
-- (and no button that stores every item: asked for in play); a press takes that item into the cellar: what each holds is added to the amounts and the flask or pouch
-- itself to the empty ones, with nothing of it reaching the world. (Any other item is kept
-- whole: tests/misc_items.lua.) The mouse on a button shows, after each container's number, in
-- green, how many more storing would give (tests/containers.lua has more of it). The Browse
-- Cellar page's list then shows how much there is of each substance, of one flask (a powder
-- too), as a number and in its picture, as the game draws a carried flask; one there is none of is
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
check(drawn("button", "(x) Browse Collection") and filter and not drawn("button", "( ) Store Items") and #store_containers() == 0 and #store_buttons() == 0,
  "the Browse Collection page: its list and filter box, no containers and no Store buttons, and no Store Items page")
local slots_at = nil
for _, page in ipairs({ "mix", "retrieve" }) do
  PC.set_page(page); step(2)
  local cells, name = store_containers(), drawn("button", "(x) " .. PC.text.page[page])
  local filter_box, first = drawn("text", "Filter By Name..."), store_buttons()[1]
  check(name and first and #store_buttons() == 4 and filter_box and filter_box[4] > name[4] and filter_box[4] < first.y,
    PC.text.page[page] .. ": the filter box under the title bar, then the list, and the Store buttons under it (asked for in play)")
  if page == "retrieve" then
    check(#cells == 0, "Manage Items: no containers (asked for in play: they are of no use there)")
  else
    check(#cells > 0 and cells[1].picture[4] < first.y and filter_box[4] < cells[1].picture[4], "the containers before the Store buttons (on the tests' narrow panel a line above them: tests/containers.lua), under the list")
  end
  -- (asked for in play: on Manage Items the slots are in the middle across, as high as
  -- on the Mix page: tests/containers.lua)
  local at = page == "retrieve" and tostring(first.y) or (first.x .. "," .. first.y)
  slots_at = slots_at or (first.x .. "," .. first.y)
  check(at == (page == "retrieve" and slots_at:match(",(.*)") or slots_at), "the first slot's button as high on Retrieve as on the Mix page: " .. first.x .. "," .. first.y)
end
-- the empty ones: each container's picture and number (store_containers: "potion x 2, ..."),
-- as Mix Potions has them
local function empties_drawn()
  local was = PC.page()
  PC.set_page("mix"); step(2)
  local _, text = store_containers()
  PC.set_page(was); step(2)
  return text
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
-- (none of the flask either: it isn't gold, chosen, as a new mixture can't be made in it; asked
-- for in play)
check(empties_drawn() == "potion x 0" .. G .. ", pouch x 0" .. G .. ", potion_alchemist x 0" .. G .. ", jar x 0" .. G .. ", bottle x 0" .. G .. ", potion x 0" .. G,
  "Mix Potions: a flask with its number, then the game's other flasks (tests/containers.lua), then the pouch; none of each: " .. empties_drawn())
PC.set_page("mix"); step(2)
check(not drawn("text", "Containers:"), "no label before the containers (asked for in play)")
local box_bottom = store_buttons()[1].y + 50
PC.set_page("retrieve"); step(2)
check(titles() == "Selected Empty Slot, Empty Slot, Empty Slot, Empty Slot", "no item carried: four empty slots, the first the one a new item goes in, and nothing else (asked for in play: no Store All): " .. titles())
local buttons = store_buttons()
local first = store_button("Selected Empty Slot")
-- (over the slots, as the inventory has over its own, asked for in play: 1 right of the first
-- box, as the game's ITEMS is of its first item slot, the padding between its foot and the box)
local heading = drawn("text", "ITEMS")
check(heading and heading[3] == first.x + 1 and heading[4] + PC.widgets.TEXT_TOP + 6 + 4 == first.y and hex(heading.color) == "cccccc",
  "ITEMS over the slots, in the grey of the game's own headings (asked for in play)")
local same = true
for i = 1, 4 do local b = buttons[i]; same = same and b.w == 50 and b.h == 50 and b.box[2] and b.box.sx == 2.5 end
check(same, "the four slots' buttons the game's item slot picture at two and a half times its size, 50 x 50 (asked for in play: one size, as the item slots; larger, for Selected)")
check(first.lines[2][2] == "Empty Slot" and first.lines[2][4] + 2 == first.y + 50 + 4, "the title under the box, the padding between them")
check(first.lines[1][2] == "Selected" and first.lines[1][4] > first.y and first.lines[1][4] < first.y + 50 and first.lines[1][3] >= first.x + 2.5 and first.lines[1][3] + 40 <= first.x + 50 - 2.5
  and hex(first.lines[1].color) == "ffd966" and hex(first.lines[2].color) == "ffd966",
  "the slot a new item goes in: Selected inside its box (asked for in play), and Empty Slot under it, both gold")
-- (a button is as wide as its title, "Empty Slot" here, 50, as its box is: the padding
-- between two, asked for in play: close together; the tests' panel, 300 wide, has them on one line)
check(buttons[2].x == buttons[1].x + 50 + 4 and buttons[3].x == buttons[2].x + 54 and buttons[4].x == buttons[3].x + 54 and buttons[4].y == buttons[1].y,
  "the padding between two buttons, each as wide as its title")
check(first.lines[2][3] == first.x, "its title as wide as the button, the box in its middle")
PC.set_page("mix"); step(2)
local new_flask
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.MIX_OUTLINE then new_flask = w end end
-- (the panel here has no room for the whole row on one line: the containers and the new flask
-- first, the slots on a line under them; on one line as on the game's panel: tests/containers.lua)
check(store_containers()[1].picture[4] < store_buttons()[1].y and new_flask[3] == store_containers()[1].picture[3] + 3 * 65 - 4 + 4 + math.floor((65 + 2 * 4 - 48) / 2), "the containers, then the new flask right of them (asked for in play), the slots under them")
PC.set_page("retrieve"); step(2)
local function slot_colors()
  local t = {}
  for i = 1, 4 do t[i] = hex(store_buttons()[i].title.color) end
  return table.concat(t, " ")
end
check(slot_colors() == "ffd966 999999 999999 999999" and first.tip == nil and first.lit and first.ring == "ffd966" and not buttons[2].lit,
  "the first empty slot, the one a new item goes in, in gold, its box's outer edge gold too (asked for in play); the others grey; no tooltip: " .. slot_colors())
-- (the edge: the slot picture's own outer pixels, drawn as large as it is: the top and bottom
-- rows 1 and 18 from column 2 to 17, the left and right columns 1 and 18 from row 2 to 17,
-- but for the dark marks at 5, 8, 11 and 14 in each, which stay as the picture has them)
local box = first.box
local got, want = {}, {}
for _, w in ipairs(gui_log) do
  if w[1] == "image" and w[6] >= 2500 and w[6] < 2520 then
    local px, py = (w[3] - box[3]) / 2.5, (w[4] - box[4]) / 2.5
    for dx = 0, math.floor(w.sx * 20 + 0.5) / 2.5 - 1 do
      for dy = 0, math.floor(w.sy * 20 + 0.5) / 2.5 - 1 do got[#got + 1] = (px + dx) .. "," .. (py + dy) end
    end
  end
end
local MARK = { [5] = true, [8] = true, [11] = true, [14] = true }
for n = 2, 17 do
  if not MARK[n] then
    for _, p in ipairs({ { n, 1 }, { n, 18 }, { 1, n }, { 18, n } }) do want[#want + 1] = p[1] .. "," .. p[2] end
  end
end
table.sort(got); table.sort(want)
check(table.concat(got, " ") == table.concat(want, " ") and box[2] == "data/ui_gfx/inventory/full_inventory_box.png",
  "on the game's own slot picture, in that picture's shape, its dark marks kept (asked for in play: the game's picture for a slot under the mouse is of another shape): " .. #got .. " pixels")
-- choosing another (asked for in play: where a new potion or a retrieved item goes)
hover_store("Empty Slot", 2)
local three = store_buttons()[3]
check(slot_colors() == "ffd966 999999 ffffb3 999999" and three.lit and three.ring == "ffffb3", "the mouse on another: lit, in the game's yellow, its edge too: " .. slot_colors())
check(three.text == "Select Empty Slot" and hex(three.lines[1].color) == "ffffb3" and three.lines[1][4] > three.y and three.lines[1][4] < three.y + 50
  and three.lines[1][3] == three.x + math.floor((50 - 30) / 2) and store_buttons()[1].text == "Selected Empty Slot" and store_buttons()[2].text == "Empty Slot",
  "\"Select\" inside its box, where \"Selected\" is on the chosen one, in the game's yellow (asked for in play); the others as they were")
local sounds_before = #sounds
press_store("Select Empty Slot", true)
check(sounds_since(sounds_before) == "data/audio/Desktop/ui.bank ui/button_click", "with the game's click (asked for in play: sounds): " .. sounds_since(sounds_before))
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
check(titles() == "Store Water Potion (66% Full), Store Oil Potion (100% Full), Store Sand+Bone Dust Pouch (90% Full), Selected Empty Slot",
  "(two flasks and a pouch carried, in the slots' order, named by the stand-in as the game names them while held: " .. titles() .. ")")
local b = store_button("Store Water Potion (66% Full)")
check(#b.lines == 1 and b.text == "Item Slot" and store_button("Store Sand+Bone Dust Pouch (90% Full)").text == "Item Slot", "each slot's button with an item says Item Slot (asked for in play), on one line, with nothing written in its box")
check(hex(b.title.color) == "ffffff" and b.tip == nil, "white, with no tooltip of the game's")
local fill = nil
for _, w in ipairs(b.pictures) do if w[2]:find("_fill.png", 1, true) then fill = w end end
check(b.pictures[1][2]:find("flask_outline", 1, true) and b.pictures[1].sx == 2 and fill and fill[2] == GFX .. "fill/flask_07_fill.png" and hex(fill.color) == "2f534c",
  "its picture: the flask at twice the list's size, filled as the list draws it, in the water's colour: " .. tostring(fill and fill[2]))
PC.set_page("mix"); step(2)
hover_store("Store Water Potion (66% Full)")
check(select(2, store_containers()):find("^potion x 0<%+1>#999999 faded, pouch x 0") ~= nil, "the mouse on it: a green +1 in the flasks' number")
-- (the word Store in its box, over the item's picture: asked for in play)
local lit_b = store_button("Store Water Potion (66% Full)")
local word, under = lit_b.lines[1], lit_b.lines[2]
check(#lit_b.lines == 2 and word[2] == "Store" and under[2] == "Item Slot" and hex(word.color) == "ffffb3" and hex(under.color) == "ffffb3",
  "and the word Store in its box, over Item Slot under it, both in the game's yellow: " .. lit_b.text)
check(word[3] == lit_b.x + math.floor((50 - 5 * 5) / 2) and word[4] > lit_b.y and word[4] + 9 < lit_b.y + lit_b.h and word.z < lit_b.pictures[1].z,
  "in the box's middle, in front of the item's picture")
check(#store_button("Store Oil Potion (100% Full)").lines == 1, "no other slot has it")
-- (and the picture under the word dimmed, so the word can be read over any item: asked for in play)
local function alphas(pics) local t = {} for i, w in ipairs(pics) do t[i] = tostring(w[5]) end return table.concat(t, ",") end
check(#lit_b.pictures > 0 and alphas(lit_b.pictures):gsub("0%.3", "") :gsub(",", "") == "", "the picture under the word Store dimmed: " .. alphas(lit_b.pictures))
check(alphas(store_button("Store Oil Potion (100% Full)").pictures):gsub("1", ""):gsub(",", "") == "", "the others' at full strength: " .. alphas(store_button("Store Oil Potion (100% Full)").pictures))
-- (what it holds: the mod's own tooltip, its lines at the game's tooltips' layer)
local function tip_lines()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.z == -10100 then t[#t + 1] = w[2] end end
  return table.concat(t, " / ")
end
check(tip_lines() == "Potion (66% Full) / Contains: /     Water 66%", "and a tooltip (asked for in play): the container and how full, Contains:, then each material it holds and how full of it: " .. tip_lines())
-- (above the slot, asked for in play: every text of it, as the game reports a line 11 tall,
-- over the slot's top; in the middle of it across, at least as far as its title is)
local slot_b, tip_top, tip_bottom, tip_x = store_button("Store Water Potion (66% Full)"), nil, -1e9, nil
for _, w in ipairs(gui_log) do if w[1] == "text" and w.z == -10100 then tip_bottom = math.max(tip_bottom, w[4] + 11); tip_x = tip_x or w[3] end end
-- (its widest line the first, "Potion (66% Full)", 17 letters of 5; the slot's column 50 wide, as its box is)
local tip_middle, column_middle = tip_x + 5 * 17 / 2, slot_b.x + 25
check(tip_bottom <= slot_b.y - 10 and math.abs(tip_middle - column_middle) <= 1,
  "the tooltip above the slot, in the middle of its column: " .. tip_bottom .. " for " .. slot_b.y .. ", " .. tip_middle .. " for " .. column_middle)
hover_store("Store Sand+Bone Dust Pouch (90% Full)")
check(tip_lines() == "Powder pouch (90% Full) / Contains: /     Sand 88% /     Bone Dust 2%", "the pouch's, the most first, each number rounded up (1307 of 1500 is 88%): " .. tip_lines())
mouse_at_ui(20, 300); step(2)
check(not select(2, store_containers()):find("<", 1, true) and tip_lines() == "" and not drawn("text", "Store"), "and none of it once the mouse has left it, the word Store neither")
hover_store("Store Sand+Bone Dust Pouch (90% Full)")
check(select(2, store_containers()):find("pouch x 0<+1>#999999 faded", 1, true) and not select(2, store_containers()):find("potion x 0<", 1, true), "the mouse on the pouch's button: +1 pouch, and no other: " .. select(2, store_containers()))
mouse_at_ui(20, 300); step(2)
PC.set_page("retrieve"); step(2)
printed = {}
sounds_before = #sounds
press_store("Store Water Potion (66% Full)")
check(sounds_since(sounds_before) == "data/audio/Desktop/ui.bank ui/item_move_success", "storing has the game's sound for an item put in a slot (asked for in play): " .. sounds_since(sounds_before))
check(not EntityGetIsAlive(water) and EntityGetIsAlive(oil) and EntityGetIsAlive(sand), "a press on it: that flask is gone from the inventory, the others stay")
check(world_spills == 0 and world_shards == 0 and world_bursts == 0, "nothing of it reached the world: no spill, no shards, no burst")
check(PC.amounts.water == 658 and PC.empties.flask == 1 and PC.empties.pouch == 0, "the cellar has what it held, and one more empty flask")
check(globals["potion_cellar_amounts"] == "water=658" and globals["potion_cellar_empties"] == "1,0", "saved with the run")
check(printed[#printed] == "Potion Cellar: Potion stored in the Cellar" and comps[inv2].f.mForceRefresh == true, "with a message, and the inventory told to draw itself again")
check(empties_drawn():find("^potion x 1#ffd966, pouch") ~= nil and empties_drawn():find("pouch x 0", 1, true), "the panel counts the empty flask: " .. empties_drawn())
PC.set_page("retrieve"); step(2)
check(titles():find("^Empty Slot, Store Oil Potion") ~= nil and titles():find("Selected Empty Slot$") ~= nil,
  "its slot is empty now, and the selected one is still the one it was (reported from play: the slot stored from became it): " .. titles())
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

-- The others stored ------------------------------------------------------------------------
printed = {}
store_all()
check(not EntityGetIsAlive(oil) and not EntityGetIsAlive(sand) and world_spills + world_shards + world_bursts == 0, "a press on each one's button: every flask and pouch carried is taken, nothing reaching the world")
check(PC.amounts.oil == 1000 and PC.amounts.sand == 1307 and PC.amounts.bone == 30 and PC.amounts.water == 658, "each material of each is added, a pouch's two as well")
check(PC.empties.flask == 2 and PC.empties.pouch == 1 and globals["potion_cellar_empties"] == "2,1" and globals["potion_cellar_amounts"] == "bone=30;oil=1000;sand=1307;water=658",
  "the flask and the pouch are counted, and all of it saved: " .. tostring(globals["potion_cellar_amounts"]))
check(printed[#printed - 1] == "Potion Cellar: Potion stored in the Cellar" and printed[#printed] == "Potion Cellar: Powder pouch stored in the Cellar", "each with its message: " .. tostring(printed[#printed]))
step()
check(empties_drawn():find("^potion x 2#ffd966, pouch") ~= nil and empties_drawn():find("pouch x 1#cccccc faded") ~= nil, "the panel counts them (the pouch one a click would choose): " .. empties_drawn())
check(drawn("text", "100%") and pictures("Oil").fill[2] == GFX .. "fill/flask_03_fill.png" and pictures("Oil").top[2] == GFX .. "fill/flask_03_top.png",
  "a full flask's worth: 100%, the colour from row 3, the rim above it grey")
-- (1307 is 130.7 hundredths of a flask's 1000: 131; 30 is 3)
check(drawn("text", "131%") and not drawn("text", "88%") and pictures("Sand").fill[2] == GFX .. "fill/pouch_04_fill.png" and pictures("Sand").top[2] == GFX .. "fill/pouch_04_top.png",
  "a powder is counted of a flask's 1000 too (asked for in play: one measure): 131%, its pouch drawn as full as a pouch, which holds 1500, would be: not yet full (asked for in play; tests/pouch_fill.lua)")
check(hex(pictures("Sand").fill.color) == "a19163", "in the colour of the picture sand is drawn with, at 0.85")
check(drawn("text", "3%") and pictures("Bone Dust").fill[2] == GFX .. "fill/pouch_13_fill.png" and hex(pictures("Bone Dust").fill.color) == "d9d9d9",
  "a little of something: its number rounded up, and the lowest row still in its colour (none known here: the picture's own)")
PC.set_page("retrieve"); step(2)
check(titles() == "Empty Slot, Empty Slot, Empty Slot, Selected Empty Slot", "nothing left to store: four empty slots, the selected one still the fourth: " .. titles())
PC.set_page("view"); step(2)

-- Show Unowned --------------------------------------------------------------------------------
check(drawn("button", "[x] Show Unowned") and drawn("button", "[x] Show Unowned")[4] < drawn("button", "[x] Item")[4], "the box Show Unowned, ticked, on the Options line above the four that say what is listed")
check(drawn("text", "Whiskey") and drawn("text", "Whiskey").color[1] == 0.6, "ticked: the substances there is none of are listed, faded")
click = { match = "[x] Show Unowned" }; step(2)
local names = {}
for _, w in ipairs(gui_log) do if w[1] == "text" and w.color and w.color[1] == 1 and w[2] ~= "POTION CELLAR" and not w[2]:match("^%d+[x%%]?$") then names[#names + 1] = w end end
-- (as the list is read: across a line, then the next)
table.sort(names, function(a, b) if a[4] ~= b[4] then return a[4] < b[4] end return a[3] < b[3] end)
for i, w in ipairs(names) do names[i] = w[2] end
check(settings["potion_cellar.show_unowned"] == false and table.concat(names, ", ") == "Bone Dust, Empty Potion, Empty Powder pouch, Oil, Sand, Water" and not drawn("text", "Whiskey"),
  "unticked: only what the cellar has some of (the empty flask and pouch among them): " .. table.concat(names, ", "))
PC.set_filter("zzz"); step()
check(drawn("text", "All Items Hidden"), "the filter box's text leaving none of them: the list says all are hidden")
PC.set_filter(""); step()
PC.amounts = {}; for kind in pairs(PC.empties) do PC.empties[kind] = 0 end; step()
check(drawn("text", "No items in the Cellar"), "unticked with nothing stored (no empty container either: they are listed, tests/flask_lines.lua): the list says the cellar has no items")
PC.load_cellar(); step()
check(PC.amounts.water == 658 and PC.amounts.sand == 1307 and PC.empties.flask == 2 and PC.empties.pouch == 1 and drawn("text", "66%"), "read again from the run's values: what was stored is back")
PC.set_box("show_unowned", true); step()

-- What storing would add to the list's lines ---------------------------------------------------
-- (asked for in play: in green, on each line the list shows; the Mix page lists what the cellar
-- has. The list filtered, so the lines are in view under the taller top part)
local more_water = make_container("flask", { water = 200, oil = 100 })
PC.set_page("mix"); PC.set_filter("water"); step(2)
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
-- (a flask of another look is kept whole, as any other item is: tests/misc_items.lua has
-- those; it isn't poured into the amounts. A flask holding a material none of the game's
-- lists gives is poured in as any other: tests/reaction_products.lua. A potion mimic that is carried, an enemy, stays where it is. The game's jar is a
-- container of its own: tests/jar.lua.)
local before = PC.empties.flask
local jar = make_container("flask", { water = 100 }, { sprite = "data/ui_gfx/items/beer_bottle.png" })
local mimic = make_container("flask", { water = 100 }); add_tag(mimic, "mimic_potion")
local fire = make_container("flask", { water = 100, fire = 5 })
local other = make_container("flask", { oil = 10 }); add_tag(other, "ew_des")
PC.set_page("retrieve"); step(2)
local theirs = store_button("Store Oil Potion (1% Full)")
check(titles() == "Store Water Potion (10% Full), Store Water Potion (10% Full), Store Water Potion (11% Full), Store Oil Potion (1% Full)" and theirs and hex(theirs.title.color) == "999999" and store_tip("Store Oil Potion (1% Full)") == "Entangled Worlds has not finished with this item",
  "a flask another mod still manages: grey, and the tooltip names the mod: " .. titles())
local mimics = store_button("Store Water Potion (10% Full)", 2)
check(hex(mimics.title.color) == "999999" and store_tip("Store Water Potion (10% Full)", 2) == "This item can't be stored in the Cellar", "the mimic: grey, its tooltip saying it can't be stored")
PC.set_page("view"); step(2)
printed = {}
store_all()
local function whole(e) local c = comps[EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")].f.count_per_material_type; local n = 0; for _, v in ipairs(c) do n = n + v end; return EntityGetIsAlive(e) and n end
check(whole(jar) == 100 and EntityGetParent(jar) ~= INV_QUICK, "stored: the flask of another look leaves the inventory whole, holding what it held")
check(not EntityGetIsAlive(fire) and PC.empties.flask == before + 1 and PC.amounts.water == 758 and PC.amounts.fire == 5,
  "the flask with a material none of the game's lists gives is poured in: an empty flask more, and what it held in the amounts")
check(EntityGetParent(other) == INV_QUICK and EntityGetParent(mimic) == INV_QUICK and whole(mimic) == 100 and #printed == 2 and printed[1]:find(" stored in the Cellar$") and printed[2]:find(" stored in the Cellar$"),
  "the other mod's and the potion mimic stay")
-- (as it was before that flask, for what follows)
PC.empties.flask, PC.amounts.water, PC.amounts.fire = before, 658, nil
local empty = make_container("flask", {})
step()
store_all()
check(not EntityGetIsAlive(empty) and EntityGetParent(other) == INV_QUICK and PC.empties.flask == before + 1, "an empty flask is taken as one more empty flask")
check(world_spills + world_shards + world_bursts == 0, "still nothing reached the world")

local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(log:find("stored: flask", 1, true) and log:find("(water 658)", 1, true) and log:find("stored: item", 1, true), "the log has what was stored")

-- The held flask --------------------------------------------------------------------------------
-- (seen in play: a held flask stored, the game went on naming it as the one in hand, gone)
local held = make_container("flask", { water = 100 })
hold(held); step(2)
PC.store(PLAYER, held); step(2)
check(not EntityGetIsAlive(held) and comps[inv2].f.mActiveItem == WAND, "a held flask stored: the game is told to hold the wand")
check(GlobalsGetValue("potion_cellar_debug_log", ""):find("held: held instead: " .. WAND, 1, true), "the log says so")
io.write("\nall checks passed\n")
