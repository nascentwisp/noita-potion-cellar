-- Items that are neither the game's plain flask nor its pouch (asked for in play: the Store
-- Items page is for all items, and the Retrieve Misc Items page gives one back on a click).
-- Such an item is kept whole: the entity itself is moved from the inventory to a child of the
-- player made for the kept ones, nothing of it changed, and moved back the same way. The one
-- in the player's hand is put away by the game first. They are listed by name, with their
-- inventory picture and how many, among the substances on the Store Items page while "Show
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
-- (as the list is read: down a column, then the next)
local function as_read(t)
  table.sort(t, function(a, b) if a[3] ~= b[3] then return a[3] < b[3] end return a[4] < b[4] end)
  local s = {}
  for i, w in ipairs(t) do s[i] = w[2] end
  return table.concat(s, ", ")
end
local function listed()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.z and w.z > -1100 and w.color and (w.color[1] == 1 or w.color[1] == 0.6) and not w[2]:match("^x?%d+%%?$") then t[#t + 1] = w end end
  return as_read(t)
end
-- (the mouse at a place of the interface, on this test's taller screen: the stand-in's own
-- helper is for the game's 360)
local function mouse_at(x, y) mouse_at_ui(x, y * 360 / 480) end
local function press_at(x, y)
  mouse_at(x, y); step()
  mouse_down = true; step(); mouse_down = false; step()
  mouse_at(20, 400); step()
end
local function fields(e) local f = comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f; return f.item_name .. " " .. f.ui_sprite .. " " .. tostring(f.custom) end

-- (a taller screen and panel than the game's, so that every line is in view)
screen_ui = { 640, 480 }
settings["potion_cellar.panel_height"] = "440"
local stone1 = make_item("kiuaskivi", { fields = { custom = "a" } })
local stone2 = make_item("kiuaskivi", { fields = { custom = "b" } })
local tablet = make_item("emerald tablet")
hold(WAND)
tap(KEY_CELLAR)
step(3)

-- All Items --------------------------------------------------------------------------------------
check(drawn("button", "All Items") and drawn("text", "Held Item") and tip_of("text", "Held Item") == "You have no held item. Equip one first", "items carried, a wand held: All Items is a button, Held Item grey")
check(holder() == nil, "(nothing kept yet: the player has no child for kept items)")
printed = {}
click = { match = "All Items" }; step(); click = nil
check(kept(stone1) and kept(stone2) and kept(tablet), "a click on All Items: each item is now a child of the player's child for kept items, alive")
check(fields(stone1) == "kiuaskivi data/ui_gfx/items/kiuaskivi.png a" and fields(stone2):find(" b$") and #ents[stone1].comps == 1, "nothing of an item is changed: what it holds stays with it")
check(carried(WAND) and comps[INV2].f.mActiveItem == WAND, "the wand stays, and stays held")
check(printed[#printed] == "Potion Cellar: 3 items stored" and comps[INV2].f.mForceRefresh == true, "with a message, and the inventory told to draw itself again: " .. tostring(printed[#printed]))
check(next(PC.amounts) == nil and PC.empties.flask == 0 and PC.empties.pouch == 0, "nothing is added to the amounts or the empty flasks and pouches")
step(2)
check(not drawn("button", "All Items") and tip_of("text", "All Items") == "You have no items", "nothing left to store: All Items is grey, its tooltip saying why")
local holders = 0
for _, c in ipairs(ents[PLAYER].children) do if ents[c].name == "potion_cellar_items" then holders = holders + 1 end end
check(holders == 1 and #ents[holder()].comps == 0, "one child of the player holds them all, an entity with nothing of its own")

-- In the list ------------------------------------------------------------------------------------
check(listed() == "Bone Dust, Chilly Water, Emerald Tablet, Exceedingly Unsta.., Greed Cursed Liquid, Gunpowder, Gunpowder - Explo.., Healium, Kiuaskivi, Oil, Sand, Teleportatium, Water, Water - Temp, Whiskey",
  "the Store Items page lists them by name among the substances, a capital on each word, the two alike as one line: " .. listed())
local function all_texts(s) local o = {}; for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == s then o[#o + 1] = w end end; return o end
local name, count = drawn("text", "Kiuaskivi"), drawn("text", "x2")
check(hex(name.color) == "ffffff" and count and count[4] == name[4] and count[3] + 10 == name[3] - 20 + 130 and #all_texts("x1") == 1, "white, with how many at the cell's right end (the cell is 130 wide here, from its picture's left): x2, and x1 on the one tablet's line")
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
check(kept(stone1) and kept(stone2), "on the Store Items page a press on an item's line does nothing")
PC.set_page("mix_flask"); step(3)
check(listed() == "All Items Hidden", "a Mix page lists no item: " .. listed())
PC.set_page("store"); step(3)

-- The held item ----------------------------------------------------------------------------------
local held = make_item("ukkoskivi")
hold(held); step(2)
check(comps[INV2].f.mActualActiveItem == held and drawn("button", "Held Item"), "(an item in the player's hand: Held Item is a button)")
printed = {}
click = { match = "Held Item" }; step(); click = nil
check(comps[INV2].f.mActiveItem == WAND and printed[#printed] == "Potion Cellar: Ukkoskivi stored", "a click on Held Item: the game is told to hold the wand instead, with a message: " .. tostring(printed[#printed]))
step()
check(kept(held) and carried(WAND) and #tag_switches == 0, "once the game has put the item away it is moved to the kept ones, as the game left it")
check((GlobalsGetValue("potion_cellar_debug_log", "")):find("(Ukkoskivi) kept after", 1, true), "and the log says so")
step(2)
check(listed():find("Teleportatium, Ukkoskivi, Water", 1, true), "and listed")
-- a game that doesn't get to putting it away: it is moved all the same, after half a second
local stuck = make_item("stuck stone")
hold(stuck); step(2)
hand_stuck = true
click = { match = "Held Item" }; step(); click = nil
step(5)
check(carried(stuck) and not drawn("button", "Held Item"), "the game still has it in hand: it waits, and Held Item is grey meanwhile")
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
click = { match = "Held Item" }; step(); click = nil
check(comps[INV2].f.mActiveItem == sampo, "no wand carried: the game is told to hold an item that stays")
step(2)
check(kept(last), "and the held one is kept")
set_parent(WAND, INV_QUICK)

-- What is never taken ----------------------------------------------------------------------------
hold(sampo); step(2)
check(not drawn("button", "Held Item") and tip_of("text", "Held Item") == "Your held item can't be stored", "the Sampo held: Held Item is grey, its tooltip saying it can't be stored")
check(not drawn("button", "All Items") and tip_of("text", "All Items") == "None of your items can be stored", "it alone carried: All Items is grey too")
local theirs = make_item("their stone"); add_tag(theirs, "ew_des")
local mine = make_item("my stone")
hold(theirs); step(2)
check(tip_of("text", "Held Item") == "Entangled Worlds has not finished with your held item", "an item another mod still manages, held: grey, the tooltip names the mod")
click = { match = "All Items" }; step(2); click = nil
check(kept(mine) and carried(sampo) and carried(theirs) and carried(WAND), "All Items takes the one it can and leaves the Sampo, the other mod's item and the wand")
EntityKill(theirs); end_of_frame()
hold(WAND); step(2)

-- Retrieve Misc Items ----------------------------------------------------------------------------
click = { match = "( ) Retrieve Misc Items" }; step(3); click = nil
check(listed() == "Emerald Tablet, Kiuaskivi, Last Stone, My Stone, Stuck Stone, Ukkoskivi", "the Retrieve page lists the kept items alone, by name: " .. listed())
check(drawn("text", "x2") and drawn("image", "data/ui_gfx/items/kiuaskivi.png"), "with how many and their pictures")
name = drawn("text", "Kiuaskivi")
mouse_at(name[3] + 5, name[4] + 3); step(2)
check(hex(drawn("text", "Kiuaskivi").color) == hex(PC.widgets.VIEW) and hex(drawn("text", "Emerald Tablet").color) == "ffffff", "the line under the mouse is lit")
local tips = 0
for _, w in ipairs(gui_log) do if w[1] == "tooltip" then tips = tips + 1 end end
check(tips == 0, "with no tooltip")
-- (the Sampo is in the first slot for items: the first free one is the second)
comps[EntityGetFirstComponentIncludingDisabled(sampo, "ItemComponent")].f.inventory_slot = { 0, 0 }
printed = {}
comps[INV2].f.mForceRefresh = false
press_at(name[3] + 5, name[4] + 3)
local back = carried(stone2) and stone2 or stone1
check(carried(back) and (kept(stone1) or kept(stone2)) and item_slot(back)[1] == 1, "a press on the line: one of the two is back in the inventory, in its first free slot for items")
check(fields(back):find("^kiuaskivi data/ui_gfx/items/kiuaskivi.png [ab]$") and #ents[back].comps == 1, "as it was when it was stored")
check(printed[#printed] == "Potion Cellar: Kiuaskivi retrieved" and comps[INV2].f.mForceRefresh == true, "with a message, and the inventory told to draw itself again: " .. tostring(printed[#printed]))
step(2)
name = drawn("text", "Kiuaskivi")
local its_one = false
for _, w in ipairs(all_texts("x1")) do if name and w[4] == name[4] and w[3] + 10 == name[3] - 20 + 130 then its_one = true end end
check(name and not drawn("text", "x2") and its_one, "the line is still there for the other one, now with x1 at its cell's right end")
press_at(name[3] + 5, name[4] + 3)
check(carried(stone1) and carried(stone2) and item_slot(stone1)[1] ~= item_slot(stone2)[1], "a press again: the other one too, in a slot of its own")
step(2)
check(listed() == "Emerald Tablet, Last Stone, My Stone, Stuck Stone, Ukkoskivi", "and the line is gone: " .. listed())
-- the inventory's four slots for items: the Sampo, the two stones, one more
name = drawn("text", "Emerald Tablet")
press_at(name[3] + 5, name[4] + 3)
check(carried(tablet), "(a fourth item retrieved: the inventory's slots for items are full)")
printed = {}
name = drawn("text", "Ukkoskivi")
press_at(name[3] + 5, name[4] + 3)
check(kept(held) and printed[#printed] == "Potion Cellar: Your inventory has no free item slot", "no free slot: a press gives nothing back, and a message says why: " .. tostring(printed[#printed]))
local slots = {}
for _, e in ipairs(ents[INV_QUICK].children) do if not EntityHasTag(e, "wand") then slots[#slots + 1] = item_slot(e)[1] end end
table.sort(slots)
check(table.concat(slots, ",") == "0,1,2,3", "the four carried items are in the four slots: " .. table.concat(slots, ","))

-- Stored again -----------------------------------------------------------------------------------
PC.set_page("store"); step(3)
click = { match = "All Items" }; step(2); click = nil
check(kept(stone1) and kept(stone2) and kept(tablet) and carried(sampo), "back on the Store Items page, All Items: they are kept again, the Sampo stays")
check(#ents[PLAYER].children == 3, "in the same child of the player: no second one is made")
local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(log:find("stored (all): item", 1, true) and log:find("retrieved: item", 1, true) and log:find("made the player's child for kept items", 1, true), "the log has what was stored and retrieved")
check(world_spills + world_shards + world_bursts == 0, "nothing was spilled or broken in all of it")
io.write("\nall checks passed\n")
