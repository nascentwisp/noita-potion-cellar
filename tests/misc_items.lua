-- Items that are neither the game's plain flask nor its pouch (asked for in play: storing is
-- for all items, and the Manage Items page gives one back on a click). The pages that
-- put items in the inventory have a large button for each of the inventory's four item slots,
-- with its item's picture (tests/store.lua).
-- Such an item is kept whole: the entity itself is moved from the inventory to a child of the
-- player made for the kept ones, nothing of it changed, and moved back the same way. The one
-- in the player's hand is put away by the game first. They are listed by name, with their
-- inventory picture and how many, among the substances on the Browse Collection page while "Show
-- misc items" is ticked, and alone on the Retrieve page. A wand, an item another mod still
-- manages and the Sampo are never taken.
dofile("tests/support/stubs.lua")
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
local function hold(e) comps[INV2].f.mActiveItem = e end
local function holder() for _, c in ipairs(ents[PLAYER].children) do if ents[c].name == "potion_cellar_items" then return c end end end
local function kept(e) return holder() ~= nil and EntityGetParent(e) == holder() and EntityGetIsAlive(e) end
local function carried(e) return EntityGetParent(e) == INV_QUICK end
-- the list's names in their order (the list's own layer is behind the panel's other text)
-- (as the list is read: across a line, then the next)
local function as_read(t)
  table.sort(t, function(a, b) if a[4] ~= b[4] then return a[4] < b[4] end return a[3] < b[3] end)
  local s = {}
  for i, w in ipairs(t) do s[i] = w[2] end
  return table.concat(s, ", ")
end
local function listed()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.z and w.z > -1100 and w.color and (w.color[1] == 1 or w.color[1] == 0.6) and not w[2]:match("^%d+[x%%]?$") then t[#t + 1] = w end end
  return as_read(t)
end
-- (the mouse at a place of the interface, on this test's taller screen: the stand-in's own
-- helper is for the game's 360)
local function mouse_at(x, y) mouse_at_ui(x, y * 360 / screen_ui[2]) end
local function press_at(x, y)
  mouse_at(x, y); step()
  mouse_down = true; step(); mouse_down = false; step()
  mouse_at(20, screen_ui[2] - 80); step()
end
local function fields(e) local f = comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f; return f.item_name .. " " .. f.ui_sprite .. " " .. tostring(f.custom) end

-- (a taller screen and panel than the game's, so that every line is in view)
screen_ui = { 640, 480 }
PC.panel_parts.usual.h = 435
local stone1 = make_item("kiuaskivi", { fields = { custom = "a" } })
local stone2 = make_item("kiuaskivi", { fields = { custom = "b" } })
local tablet = make_item("emerald tablet")
hold(WAND)
tap(KEY_CELLAR)
step(3)

-- The Store buttons -------------------------------------------------------------------------------
PC.set_page("retrieve"); step(2)
local DIM, WHITE = "999999", "ffffff"
local b1, b2, b3 = store_button("Store Kiuaskivi", 1), store_button("Store Kiuaskivi", 2), store_button("Store Emerald Tablet")
local b4 = store_button("Selected Empty Slot")
-- (read across: each as wide as its title, the panel here, 270 wide, has them on one line)
local function before(a, b) return a.y < b.y or (a.y == b.y and a.x < b.x) end
check(b1 and b2 and b3 and b4 and before(b1, b2) and before(b2, b3) and before(b3, b4) and b1.y == b2.y and b4.y == b1.y and #store_buttons() == 4 and not drawn("text", "Store All"),
  "a button for each of the four item slots, in their order, and no other (asked for in play: no Store All)")
check(hex(b1.title.color) == WHITE and hex(b4.title.color) == "ffd966" and b1.tip == nil and b4.tip == nil,
  "the ones that can store white, with no tooltip; the empty slot a new item goes in gold, with none either")
-- (the stand-in's pictures are 20 x 20: drawn as large as fits the 32 x 32 in the box, 1.6 times)
check(b1.picture and b1.picture[2] == "data/ui_gfx/items/kiuaskivi.png" and b1.picture.sx == 1.6 and b1.picture[5] == 1 and b3.picture[2] == "data/ui_gfx/items/emerald_tablet.png" and b4.picture == nil,
  "each slot's button has its item's picture from the inventory in its box, at most twice its size; the empty slot's none")
local inside = true
for _, l in ipairs(b1.lines) do inside = inside and l[3] >= b1.x - 20 and l[3] + 5 * #l[2] <= b1.x - 20 + 80 end
check(b1.title[4] > b1.y + b1.h and inside and b1.text == "Item Slot", "the title under the box, in the button's 80: Item Slot")
check(b1.box[2] == "data/ui_gfx/inventory/full_inventory_box.png" and not b1.lit, "its box the game's item slot (asked for in play: the buttons look as the item slots)")
hover_store("Store Kiuaskivi")
check(store_button("Store Kiuaskivi").lit and store_button("Store Kiuaskivi").ring == "ffffb3" and hex(store_button("Store Kiuaskivi").title.color) == "ffffb3", "the mouse on one: lit, its box's edge and its title in the game's yellow")
mouse_at(20, 470); step()

-- Stored ------------------------------------------------------------------------------------
check(holder() == nil, "(nothing kept yet: the player has no child for kept items)")
printed = {}
store_all(true)
check(kept(stone1) and kept(stone2) and kept(tablet), "a press on each one's button: each item is now a child of the player's child for kept items, alive")
check(fields(stone1) == "kiuaskivi data/ui_gfx/items/kiuaskivi.png a" and fields(stone2):find(" b$") and #ents[stone1].comps == 1, "nothing of an item is changed: what it holds stays with it")
check(carried(WAND) and comps[INV2].f.mActiveItem == WAND, "the wand stays, and stays held")
check(printed[#printed] == "Potion Cellar: Emerald Tablet stored in the Cellar" and comps[INV2].f.mForceRefresh == true, "each with a message, and the inventory told to draw itself again: " .. tostring(printed[#printed]))
check(next(PC.amounts) == nil and PC.empties.flask == 0 and PC.empties.pouch == 0, "nothing is added to the amounts or the empty flasks and pouches")
step(2)
check(store_button("Selected Empty Slot") and store_button("Empty Slot", 3), "nothing left to store: four empty slots")
local holders = 0
for _, c in ipairs(ents[PLAYER].children) do if ents[c].name == "potion_cellar_items" then holders = holders + 1 end end
check(holders == 1 and #ents[holder()].comps == 0, "one child of the player holds them all, an entity with nothing of its own")
PC.set_page("view"); step(2)

-- In the list ------------------------------------------------------------------------------------
check(#store_buttons() == 0 and not drawn("text", "Containers:"), "(the Browse Collection page: no Store buttons, no containers)")
check(listed() == "Bone Dust, Chilly Water, Emerald Tablet, Empty Alchemist .., x 0, Empty Cocktail, x 0, Empty Jar, x 0, Empty Kaljapullo, x 0, Empty Potion, x 0, Empty Powder pouch, x 0, Exceedingly Unsta.., Greed Cursed Liquid, Gunpowder, Gunpowder - Explo.., Healium, Kiuaskivi, Oil, Sand, Teleportatium, Water, Water - Temp, Whiskey",
  "the Browse Collection page lists them by name among the substances (and the six empty containers, under Misc too, none of them here), a capital on each word, the two alike as one line: " .. listed())
local function all_texts(s) local o = {}; for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == s then o[#o + 1] = w end end; return o end
local name, count = drawn("text", "Kiuaskivi"), drawn("text", "x 2")
check(hex(name.color) == "ffffff" and count and count[4] == name[4] and count[3] + 15 == name[3] - 20 + 130 and #all_texts("x 1") == 1, "white, with how many at the cell's right end (the cell is 130 wide here, from its picture's left): x 2, and x 1 on the one tablet's line")
local icon = drawn("image", "data/ui_gfx/items/kiuaskivi.png")
-- (the stand-in's pictures are 20 x 20: drawn at 0.8, 16 x 16, where a substance's picture is)
check(icon and icon[3] == name[3] - 20 and icon[4] == name[4] + 2 - 5 and icon.sx == 0.8 and icon[5] == 1, "its picture from the inventory at the line's left, made to fit a line's picture")
local id1, id2 = icon[6], drawn("image", "data/ui_gfx/items/emerald_tablet.png")[6]
step()
check(id1 ~= id2 and drawn("image", "data/ui_gfx/items/kiuaskivi.png")[6] == id1, "each line's picture has a widget ID of its own, the same from frame to frame")
PC.set_box("show_unowned", false); step(2)
check(listed() == "Emerald Tablet, Kiuaskivi", "Show Unowned unticked: the items are owned: " .. listed())
PC.set_box("show_misc", false); step(2)
check(listed() == "All Items Hidden" and settings["potion_cellar.show_misc"] == false, "Show Misc Items unticked: not listed: " .. listed())
PC.set_box("show_misc", true); PC.set_filter("kiu"); step(2)
check(listed() == "Kiuaskivi", "the filter box's text leaves the items it names: " .. listed())
PC.set_filter(""); PC.set_box("show_unowned", true); step(2)
-- a press on an item's line here does nothing
name = drawn("text", "Kiuaskivi")
press_at(name[3] + 5, name[4] + 3)
check(kept(stone1) and kept(stone2), "on the Browse Collection page a press on an item's line does nothing")
PC.set_page("mix"); step(3)
check(listed() == "No potions in the Cellar", "the Mix page lists no item (and the cellar has no material: the list says so): " .. listed())
PC.set_page("retrieve"); step(3)

-- The held item ----------------------------------------------------------------------------------
local held = make_item("ukkoskivi")
hold(held); step(2)
check(comps[INV2].f.mActualActiveItem == held and hex(store_button("Store Ukkoskivi").title.color) == WHITE, "(an item in the player's hand: its slot's button can store it)")
printed = {}
press_store("Store Ukkoskivi", true)
check(comps[INV2].f.mActiveItem == WAND and printed[#printed] == "Potion Cellar: Ukkoskivi stored in the Cellar", "a press on its button: the game is told to hold the wand instead, with a message: " .. tostring(printed[#printed]))
check(kept(held) and carried(WAND) and #tag_switches == 0, "once the game has put the item away it is moved to the kept ones, as the game left it")
check((GlobalsGetValue("potion_cellar_debug_log", "")):find("(Ukkoskivi) kept after", 1, true), "and the log says so")
PC.set_page("view"); step(2)
check(listed():find("Teleportatium, Ukkoskivi, Water", 1, true), "and listed")
PC.set_page("retrieve"); step(2)
-- a game that doesn't get to putting it away: it is moved all the same, after half a second
local stuck = make_item("stuck stone")
hold(stuck); step(2)
hand_stuck = true
press_store("Store Stuck Stone", true)
step(2)
local waiting = store_button("Store Stuck Stone")
check(carried(stuck) and hex(waiting.title.color) == DIM and waiting.tip == nil,
  "the game still has it in hand: it waits, and its button is grey meanwhile, with no tooltip")
step(30)
check(kept(stuck) and table.concat(tag_switches, ", ") == stuck .. " enabled_in_world off, " .. stuck .. " enabled_in_hand off, " .. stuck .. " enabled_in_inventory on",
  "after thirty frames the mod puts it away as the game does, by its components' tags, and moves it: " .. table.concat(tag_switches, ", "))
check((GlobalsGetValue("potion_cellar_debug_log", "")):find("the game still had it in hand", 1, true), "and the log says the game still had it")
hand_stuck = false; step(2)
-- no wand to hold instead: another item that stays; with none, nothing
local sampo = make_item("sampo"); add_tag(sampo, "this_is_sampo")
EntityRemoveFromParent(WAND)
local last = make_item("last stone")
hold(last); step(2)
press_store("Store Last Stone", true)
check(comps[INV2].f.mActiveItem == sampo, "no wand carried: the game is told to hold an item that stays")
check(kept(last), "and the held one is kept")
set_parent(WAND, INV_QUICK)

-- A slot's own item, not held ----------------------------------------------------------------------
local other = make_item("other stone")
hold(WAND); step(2)
press_store("Store Other Stone", true)
check(kept(other) and carried(sampo) and comps[INV2].f.mActiveItem == WAND, "a press on the button of an item not held: that one alone is kept, the wand still held")

-- What is never taken ----------------------------------------------------------------------------
hold(sampo); step(2)
local sb = store_button("Store Sampo")
check(hex(sb.title.color) == DIM and store_tip("Store Sampo") == "This item can't be stored in the Cellar" and sb.picture[5] < 1, "the Sampo: its button grey, the picture faded, its tooltip saying it can't be stored")
press_store("Store Sampo", true)
check(carried(sampo), "and a press on it does nothing")
local theirs = make_item("their stone"); add_tag(theirs, "ew_des")
local mine = make_item("my stone")
hold(theirs); step(2)
check(store_tip("Store Their Stone") == "Entangled Worlds has not finished with this item", "an item another mod still manages: grey, the tooltip names the mod")
store_all(true)
check(kept(mine) and carried(sampo) and carried(theirs) and carried(WAND), "each that can be stored taken: the one it can, leaving the Sampo, the other mod's item and the wand")
EntityKill(theirs); end_of_frame()
hold(WAND); step(2)

-- Manage Items ----------------------------------------------------------------------------
-- (taller still: the page has the Store buttons above its list, which on this narrow panel take
-- two lines)
screen_ui = { 640, 800 }
PC.panel_parts.usual.h = 755
click = { match = "( ) Manage Items" }; step(3); click = nil
-- (a name on the list's layer: a carried item's name is on its Store button too)
local function in_list(text)
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == text and w.z and w.z > -1100 then return w end end
end
check(listed() == "Emerald Tablet, Kiuaskivi, Last Stone, My Stone, Other Stone, Stuck Stone, Ukkoskivi", "the Retrieve page lists the kept items alone, by name: " .. listed())
check(drawn("text", "x 2") and drawn("image", "data/ui_gfx/items/kiuaskivi.png"), "with how many and their pictures")
name = in_list("Kiuaskivi")
mouse_at(name[3] + 5, name[4] + 3); step(2)
check(hex(in_list("Kiuaskivi").color) == hex(PC.widgets.VIEW) and hex(in_list("Emerald Tablet").color) == "ffffff", "the line under the mouse is lit")
check(line_number("Kiuaskivi") == "x 2<-1>" and line_number("Emerald Tablet") == "x 1", "with in red the one a click gives back: x 2-1")
-- (the containers' and the grey Store buttons' tooltips are on areas of their own above)
local tips = 0
for _, w in ipairs(gui_log) do if w[1] == "tooltip" and (tostring(w[2]) .. tostring(w[3])):find("Kiuaskivi", 1, true) then tips = tips + 1 end end
-- (the mod's own tooltip: the name and what a click does, asked for in play; tests/line_tips.lua)
check(tips == 0 and own_tip() and own_tip().title == "Kiuaskivi" and own_tip().lines[#own_tip().lines] == "Click to retrieve", "with the mod's tooltip: Click to retrieve")
-- (the line under the mouse in the last frame: its picture faded in the slot it would go in)
local target = store_buttons()[PC.target_slot(PLAYER) + 1]
check(target.text == "Empty Slot" and target.picture and target.picture[2] == "data/ui_gfx/items/kiuaskivi.png" and target.picture[5] == 0.5 and target.picture.sx == 1.6,
  "and its picture, faded, in the empty slot it would go in, with no Selected in front of it (asked for in play)")
-- (a line's area, asked for in play: no gap between one line's and the next; the line is 16
-- tall from its picture's top (the name 3 under it here), the padding 4 under it with the grid
-- line in it 1 down: the line's own to that grid line; its cell 130 wide from its picture's
-- left, the grid line 1 right of it)
local lit_now = function() return hex(in_list("Kiuaskivi").color) == hex(PC.widgets.VIEW) end
local top, left = name[4] - 3, name[3] - 20
mouse_at(left + 5, top + 16.5); step(2)
local under_lit = lit_now() and store_buttons()[PC.target_slot(PLAYER) + 1].picture ~= nil
mouse_at(left + 130.5, top + 5); step(2)
local right_lit = lit_now()
mouse_at(left + 5, top + 17.5); step(2)
check(under_lit and right_lit and not lit_now(), "the padding under a line and right of it are the line's (its picture still in the slot), up to the grid's lines")
mouse_at(name[3] + 5, name[4] + 3); step(2)
-- (the Sampo is in the first slot for items; the selected slot, kept since the stones were
-- stored, is free: tests/make_slots.lua)
comps[EntityGetFirstComponentIncludingDisabled(sampo, "ItemComponent")].f.inventory_slot = { 0, 0 }
local selected = PC.target_slot(PLAYER)
printed = {}
comps[INV2].f.mForceRefresh = false
local sounds_before = #sounds
press_at(name[3] + 5, name[4] + 3)
check(sounds_since(sounds_before) == "data/audio/Desktop/event_cues.bank event_cues/potion/create",
  "with the game's cue of a potion found (asked for in play: sounds, then a more pronounced one): " .. sounds_since(sounds_before))
local back = carried(stone2) and stone2 or stone1
check(carried(back) and (kept(stone1) or kept(stone2)) and item_slot(back)[1] == selected and selected ~= 0, "a press on the line: one of the two is back in the inventory, in the selected slot for items: " .. tostring(selected))
check(fields(back):find("^kiuaskivi data/ui_gfx/items/kiuaskivi.png [ab]$") and #ents[back].comps == 1, "as it was when it was stored")
check(comps[INV2].f.mActiveItem == back and comps[INV2].f.mActualActiveItem == back and GlobalsGetValue("potion_cellar_debug_log", ""):find("item " .. back .. " taken in hand", 1, true),
  "and taken in hand (asked for in play), the game told to hold it")
check(printed[#printed] == "Potion Cellar: Kiuaskivi retrieved from the Cellar" and comps[INV2].f.mForceRefresh == true, "with a message, and the inventory told to draw itself again: " .. tostring(printed[#printed]))
step(2)
name = in_list("Kiuaskivi")
local its_one = false
for _, w in ipairs(all_texts("x 1")) do if name and w[4] == name[4] and w[3] + 15 == name[3] - 20 + 130 then its_one = true end end
check(name and not drawn("text", "x 2") and its_one, "the line is still there for the other one, now with x 1 at its cell's right end")
hover_store("Store Kiuaskivi")
check(line_number("Kiuaskivi") == "x 1<+1>", "the mouse on its Store button: in green the one storing it gives back to the line: x 1+1")
mouse_at_ui(20, 790); step(2)
name = in_list("Kiuaskivi")
-- (the button held a while: the item is taken in hand only once it is let go)
mouse_at(name[3] + 5, name[4] + 3); step()
mouse_down = true; step(4)
check(carried(stone1) and carried(stone2) and comps[INV2].f.mActiveItem == back, "a press again: the other one too; while the button is held, the one in hand stays there")
mouse_down = false; step(2)
local other = back == stone1 and stone2 or stone1
check(comps[INV2].f.mActiveItem == other and comps[INV2].f.mActualActiveItem == other, "let go: the new one is taken in hand")
mouse_at(20, screen_ui[2] - 80); step()
check(item_slot(stone1)[1] ~= item_slot(stone2)[1], "each in a slot of its own")
step(2)
check(listed() == "Emerald Tablet, Last Stone, My Stone, Other Stone, Stuck Stone, Ukkoskivi", "and the line is gone: " .. listed())
-- the inventory's four slots for items: the Sampo, the two stones, one more
name = in_list("Emerald Tablet")
-- (a game that doesn't take it in hand: told each frame for 30, then left, with a log line)
hand_stuck = true
press_at(name[3] + 5, name[4] + 3)
check(carried(tablet), "(a fourth item retrieved: the inventory's slots for items are full)")
step(35)
check(comps[INV2].f.mActiveItem == tablet and GlobalsGetValue("potion_cellar_debug_log", ""):find("item " .. tablet .. " NOT taken in hand: the game didn't hold it in 30 frames", 1, true),
  "a game that doesn't take it in hand: told to for 30 frames, then the log says so")
hand_stuck = false; step(2)
printed = {}
name = in_list("Ukkoskivi")
press_at(name[3] + 5, name[4] + 3)
check(kept(held) and printed[#printed] == "Potion Cellar: Your inventory has no empty item slots", "no free slot: a press gives nothing back, and a message says why: " .. tostring(printed[#printed]))
-- (asked for in play: then the lines are grey, not lit, with no -1, and their tooltips say why in
-- place of what a click does; no picture in a slot, there being none free)
mouse_at(name[3] + 5, name[4] + 3); step(2)
check(hex(in_list("Ukkoskivi").color) == DIM and hex(in_list("Last Stone").color) == DIM and line_number("Ukkoskivi") == "x 1",
  "no free slot: every line grey, the one under the mouse too, with no -1: " .. hex(in_list("Ukkoskivi").color) .. " " .. line_number("Ukkoskivi"))
check(own_tip() and own_tip().title == "Ukkoskivi" and own_tip().lines[#own_tip().lines] == "You have no empty item slots",
  "its tooltip ends saying why: " .. tostring(own_tip() and own_tip().lines[#own_tip().lines]))
check(PC.ui.retrieve_on == nil, "and no picture of it for a slot")
local slots = {}
for _, e in ipairs(ents[INV_QUICK].children) do if not EntityHasTag(e, "wand") then slots[#slots + 1] = item_slot(e)[1] end end
table.sort(slots)
check(table.concat(slots, ",") == "0,1,2,3", "the four carried items are in the four slots: " .. table.concat(slots, ","))

-- Stored again -----------------------------------------------------------------------------------
store_all(true)
check(kept(stone1) and kept(stone2) and kept(tablet) and carried(sampo), "stored: they are kept again, the Sampo stays")
check(#ents[PLAYER].children == 3, "in the same child of the player: no second one is made")
local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(log:find("stored: item", 1, true) and log:find("retrieved: item", 1, true) and log:find("made the player's child for kept items", 1, true), "the log has what was stored and retrieved")
check(world_spills + world_shards + world_bursts == 0, "nothing was spilled or broken in all of it")
io.write("\nall checks passed\n")
