-- Items that are one item reading differently (asked for in play): the game's emerald tablets
-- are one definition with another name and text each, its books too, and the anvil's stone
-- tablet has the name of the tablet it was. Each such set is listed as a substance's display
-- variants are: on lines of their own with what tells one apart in brackets ("Emerald Tablet
-- (Volume II)"), and as one line where variants are merged. The sets are known by the game's
-- own tags, on a file and on a carried item alike. And the runestones, one stone that does
-- another thing each, are listed as a name's functional variants are ("Runestone - Edges"),
-- one line only where those are merged; they are known by the script they run at a kick.
dofile("tests/support/stubs.lua")
GAME_FILES["data/entities/items/books/base_book.xml"] = [[<Entity tags="tablet"><ItemComponent item_name="$booktitle01" ui_sprite="data/ui_gfx/items/emerald_tablet.png" /></Entity>]]
local function tablet(n, tags) return '<Entity tags="' .. tags .. '"><Base file="data/entities/items/books/base_book.xml"><ItemComponent item_name="$booktitle' .. n .. '"></ItemComponent></Base></Entity>' end
GAME_FILES["data/entities/items/books/book_01.xml"] = tablet("01", "tablet,normal_tablet")
GAME_FILES["data/entities/items/books/book_02.xml"] = tablet("02", "tablet,forgeable,normal_tablet")
GAME_FILES["data/entities/items/books/book_04.xml"] = tablet("04", "tablet,forgeable,normal_tablet")
GAME_FILES["data/entities/items/books/book_corpse.xml"] = tablet("_corpse", "tablet,normal_tablet")
-- (an entity inside the item's own has tags too: they aren't the item's)
GAME_FILES["data/entities/items/books/base_forged.xml"] = [[<Entity tags="tablet,forged_tablet"><ItemComponent item_name="$booktitle01" ui_sprite="data/ui_gfx/items/laboratory_tablet.png" /><Entity tags="scroll"></Entity></Entity>]]
local function book(name, sprite) return '<Entity tags="scroll"><Base file="data/entities/items/books/base_book.xml"><ItemComponent ui_sprite="data/items_gfx/' .. sprite .. '.png" item_name="' .. name .. '"></ItemComponent></Base></Entity>' end
GAME_FILES["data/entities/items/books/book_diamond.xml"] = book("$booktitle_key", "book")
GAME_FILES["data/entities/items/books/book_robot.xml"] = book("$booktitle_robot", "book")
GAME_FILES["data/entities/items/books/book_s_a.xml"] = book("$item_book_s", "book_s")
GAME_FILES["data/entities/items/pickup/runestones/runestone_base.xml"] = [[<Entity name="unknown" tags="item_physics,item_pickup">
  <LuaComponent _tags="enabled_in_world" script_kick="data/scripts/items/runestones/runestone_activate.lua" />
  <ItemComponent item_name="$item_runestone_slow" ui_sprite="data/ui_gfx/items/runestone_slow.png" />
  <LuaComponent _tags="activate" script_source_file="data/scripts/items/runestones/runestone_slow.lua" /></Entity>]]
GAME_FILES["data/entities/items/pickup/runestones/runestone_slow.xml"] = [[<Entity><Base file="data/entities/items/pickup/runestones/runestone_base.xml"></Base></Entity>]]
GAME_FILES["data/entities/items/pickup/runestones/runestone_disc.xml"] = [[<Entity><Base file="data/entities/items/pickup/runestones/runestone_base.xml">
  <LuaComponent></LuaComponent><ItemComponent item_name="$item_runestone_disc" ui_sprite="data/ui_gfx/items/runestone_disc.png"></ItemComponent>
  <LuaComponent _tags="activate" script_source_file="data/scripts/items/runestones/runestone_disc.lua"></LuaComponent></Base></Entity>]]
GAME_FILES["data/entities/items/pickup/moon.xml"] = [[<Entity tags="hittable"><ItemComponent item_name="$item_moon" ui_sprite="data/ui_gfx/items/moon.png" /></Entity>]]
local NAMES = {
  ["$booktitle01"] = "Emerald Tablet of Thoth", ["$booktitle02"] = "Emerald Tablet - volume II", ["$booktitle04"] = "Emerald Tablet - volume IV",
  ["$booktitle_corpse"] = "Tabula Smaragdina", ["$booktitle_key"] = "Book of the Key", ["$booktitle_robot"] = "A cunning contraption",
  ["$item_book_s"] = "Notes on Grand Alchemy", ["$item_moon"] = "Kuu",
  ["$item_runestone_slow"] = "Runestone of weight", ["$item_runestone_disc"] = "Runestone of edges",
}
local translate = GameTextGetTranslatedOrNot
function GameTextGetTranslatedOrNot(s) return NAMES[s] or translate(s) end
load_mod()
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
PC.item_files = {
  "data/entities/items/books/book_01.xml", "data/entities/items/books/book_02.xml", "data/entities/items/books/book_04.xml",
  "data/entities/items/books/book_corpse.xml", "data/entities/items/books/book_diamond.xml", "data/entities/items/books/book_robot.xml",
  "data/entities/items/books/book_s_a.xml", "data/entities/items/pickup/moon.xml",
  "data/entities/items/pickup/runestones/runestone_slow.xml", "data/entities/items/pickup/runestones/runestone_disc.xml",
}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
-- the list's items of a colour (1 white: stored, 0.6 grey: none of it), in their order: the
-- lines that are an item's, by what they begin with
local function listed(color)
  local t = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w.z and w.z > -1100 and w.color and w.color[1] == color and (w[2]:find("Tablet", 1, true) or w[2]:find("Book", 1, true) or w[2]:find("Kuu", 1, true) or w[2]:find("Notes", 1, true) or w[2]:find("Tabula", 1, true) or w[2]:find("Runestone", 1, true)) then t[#t + 1] = w[2] end
  end
  return table.concat(t, ", ")
end
local function mouse_at(x, y) mouse_at_ui(x, y * 360 / 480) end
local function press_at(x, y)
  mouse_at(x, y); step()
  mouse_down = true; step(); mouse_down = false; step()
  mouse_at(20, 400); step()
end
local function carried(e) return EntityGetParent(e) == INV_QUICK end
-- (a taller screen and panel than the game's, so that every line is in view, and a panel
-- with one wide column, so that no name is cut)
screen_ui = { 640, 480 }
settings["potion_cellar.panel_height"] = "440"
settings["potion_cellar.panel_width"] = "260"
PC.set_box("show_gases", false); PC.set_box("show_liquids", false); PC.set_box("show_solids", false)
PC.set_box("merge_functional", false); PC.set_box("merge_display", false)
tap(KEY_CELLAR)
step(3)

-- Each on a line of its own ----------------------------------------------------------------------
check(listed(0.6) == "Book (A Cunning Contraption), Book (Notes On Grand Alchemy), Book (The Key), Emerald Tablet (Tabula Smaragdina), Emerald Tablet (Thoth), Emerald Tablet (Volume II), Emerald Tablet (Volume IV), Kuu, Runestone - Edges, Runestone - Weight, Stone Tablet (Volume II), Stone Tablet (Volume IV)",
  "neither merge box ticked: a tablet and a book have their set's name, with their own in brackets, without the set's name it begins with; a runestone its own after a dash: " .. listed(0.6))
check(not drawn("text", "Stone Tablet (Thoth)") and not drawn("text", "Stone Tablet (Tabula Smaragdina)"), "a stone tablet is listed for each tablet the anvil reforges, and for no other")
local stone_line = drawn("text", "Stone Tablet (Volume II)")
local pictures = {}
for _, w in ipairs(gui_log) do if w[1] == "image" and w[4] == stone_line[4] - (drawn("text", "Kuu")[4] - drawn("image", "data/ui_gfx/items/moon.png")[4]) then pictures[#pictures + 1] = w[2] end end
check(table.concat(pictures, ",") == "data/ui_gfx/items/laboratory_tablet.png", "with the picture of the anvil's file: " .. table.concat(pictures, ","))

-- As one line ------------------------------------------------------------------------------------
PC.set_box("merge_display", true); step(2)
check(listed(0.6) == "Book, Emerald Tablet, Kuu, Runestone - Edges, Runestone - Weight, Stone Tablet",
  "Merge '(Display)' variants ticked: each set that only reads differently is one line with its name; the runestones, which do different things, are still two: " .. listed(0.6))
local picture = nil
for _, w in ipairs(gui_log) do if w[1] == "image" and (w[2] == "data/items_gfx/book.png" or w[2] == "data/items_gfx/book_s.png") then picture = (picture and picture .. "," or "") .. w[2] end end
check(picture == "data/items_gfx/book.png", "with the picture most of its items have: " .. tostring(picture))
PC.set_filter("volume"); step(2)
check(listed(0.6) == "", "the filter box's text is looked for in the line's name, not in the names it stands for")
PC.set_filter("tablet"); step(2)
check(listed(0.6) == "Emerald Tablet, Stone Tablet", "(and finds the sets by theirs: " .. listed(0.6) .. ")")
PC.set_filter("")
PC.set_box("merge_display", false); PC.set_box("merge_functional", true); step(2)
check(listed(0.6) == "Book, Emerald Tablet, Kuu, Runestone, Stone Tablet", "Merge '- Functional' variants ticked: the runestones are one line too, and the others as before, as for the substances: " .. listed(0.6))
check(drawn("image", "data/ui_gfx/items/runestone_disc.png") and not drawn("image", "data/ui_gfx/items/runestone_slow.png"), "with the first by path of their pictures, each having its own")

-- Stored ones: a carried item's set is known by its tags ------------------------------------------
local function item(name, sprite, tags)
  local e = make_item(name, { sprite = sprite })
  for tag in tags:gmatch("[^,]+") do add_tag(e, tag) end
  return e
end
local two = item("$booktitle02", "data/ui_gfx/items/emerald_tablet.png", "tablet,forgeable,normal_tablet")
local thoth = item("$booktitle01", "data/ui_gfx/items/emerald_tablet.png", "tablet,normal_tablet")
local forged = item("$booktitle04", "data/ui_gfx/items/laboratory_tablet.png", "tablet,forged_tablet")
-- (a carried runestone has no tag of its own: it is known by the script it runs at a kick)
local rune = item("$item_runestone_disc", "data/ui_gfx/items/runestone_disc.png", "item_physics")
add_comp(rune, "LuaComponent", { script_source_file = "data/scripts/items/runestones/runestone_disc.lua" })
add_comp(rune, "LuaComponent", { script_kick = "data/scripts/items/runestones/runestone_activate.lua" })
step(2)
printed = {}
click = { match = "All items" }; step(3); click = nil
check(listed(1) == "Emerald Tablet, Runestone, Stone Tablet" and listed(0.6) == "Book, Kuu" and drawn("text", "x2"), "two tablets, a stone tablet and a runestone stored, merged: the tablets' line is white with x2, the other two white: " .. listed(1))
PC.set_box("merge_functional", false); step(2)
check(listed(1) == "Emerald Tablet (Thoth), Emerald Tablet (Volume II), Runestone - Edges, Stone Tablet (Volume IV)" and not drawn("text", "x2"),
  "not merged: each is the white line of its own name, taking its faded line's place: " .. listed(1))
check(listed(0.6) == "Book (A Cunning Contraption), Book (Notes On Grand Alchemy), Book (The Key), Emerald Tablet (Tabula Smaragdina), Emerald Tablet (Volume IV), Kuu, Runestone - Weight, Stone Tablet (Volume II)",
  "the others still faded: " .. listed(0.6))

-- The Retrieve page has every item on a line of its own -------------------------------------------
PC.set_box("merge_functional", true); PC.set_box("merge_display", true)
PC.set_page("retrieve"); step(3)
check(listed(1) == "Emerald Tablet (Thoth), Emerald Tablet (Volume II), Runestone - Edges, Stone Tablet (Volume IV)" and listed(0.6) == "",
  "the Retrieve page, both merge boxes ticked: each stored one on its own line, so that a click names one: " .. listed(1))
local name = drawn("text", "Emerald Tablet (Volume II)")
printed = {}
press_at(name[3] + 5, name[4] + 3)
check(carried(two) and not carried(thoth) and not carried(forged), "a press on Volume II gives that tablet back, not another of its set")
check(printed[#printed] == "Potion Cellar: Emerald Tablet (Volume II) retrieved", "the message names it as the list does: " .. tostring(printed[#printed]))
step(2)
check(listed(1) == "Emerald Tablet (Thoth), Runestone - Edges, Stone Tablet (Volume IV)", "the others are still kept: " .. listed(1))

-- An item with a set's tag and the set's own name, and one of another mod -------------------------
PC.set_page("store"); step(3)
local plain = item("book", "data/items_gfx/book.png", "scroll")
local other = item("my tablet of doom", "mods/other/tablet.png", "tablet")
step(2); click = { match = "All items" }; step(3); click = nil
PC.set_box("merge_functional", false); PC.set_box("merge_display", false); step(2)
check(drawn("text", "Book") and drawn("text", "Emerald Tablet (My Tablet Of Doom)"), "an item called by the set's name alone has no brackets; another mod's item with the game's tag is a variant by its whole name")
io.write("\nall checks passed\n")
