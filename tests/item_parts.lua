-- Several of the game's files with one name and one picture but a text each are different
-- items, each a line of its own, numbered in the files' order (asked for in play: the five
-- Notes on Grand Alchemy, book_s_a to book_s_e, are five parts of one text): "Book - Notes On
-- Grand Alchemy 1" to "... 5". A stored one is known by the file it was made from, not by
-- the text it has now (the crystal key's text changes as it is used). Where display variants
-- are merged they are members of their set's line, each with its file.
dofile("tests/support/stubs.lua")
GAME_FILES["data/entities/items/books/base_book.xml"] = [[<Entity tags="tablet"><ItemComponent item_name="$booktitle01" ui_sprite="data/ui_gfx/items/emerald_tablet.png" /></Entity>]]
local function book(name, sprite, text) return '<Entity tags="scroll"><Base file="data/entities/items/books/base_book.xml"><ItemComponent ui_sprite="data/items_gfx/' .. sprite .. '.png" item_name="' .. name .. '" ui_description="' .. text .. '"></ItemComponent></Base></Entity>' end
local B = "data/entities/items/books/"
GAME_FILES[B .. "book_s_a.xml"] = book("$item_book_s_a", "book_s", "$itemdesc_book_s_a")
GAME_FILES[B .. "book_s_b.xml"] = book("$item_book_s_a", "book_s", "$itemdesc_book_s_b")
GAME_FILES[B .. "book_s_c.xml"] = book("$item_book_s_a", "book_s", "$itemdesc_book_s_c")
-- (two files with one name, picture and text: one item, not numbered)
GAME_FILES[B .. "book_key.xml"] = book("$booktitle_key", "book", "$bookdesc_key")
GAME_FILES[B .. "book_key_copy.xml"] = book("$booktitle_key", "book", "$bookdesc_key")
GAME_FILES["data/entities/items/pickup/moon.xml"] = [[<Entity tags="hittable"><ItemComponent item_name="$item_moon" ui_sprite="data/ui_gfx/items/moon.png" ui_description="$itemdesc_moon" /></Entity>]]
local NAMES = { ["$item_book_s_a"] = "Notes on Grand Alchemy", ["$booktitle_key"] = "Book of the Key", ["$item_moon"] = "Kuu" }
local translate = GameTextGetTranslatedOrNot
function GameTextGetTranslatedOrNot(s) return NAMES[s] or translate(s) end
load_mod()
print = function() end
PC.text.substance.word = {}
PC.item_files = { B .. "book_s_a.xml", B .. "book_s_b.xml", B .. "book_s_c.xml", B .. "book_key.xml", B .. "book_key_copy.xml", "data/entities/items/pickup/moon.xml" }
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function mouse_at(x, y) mouse_at_ui(x, y * 360 / screen_ui[2]) end
-- the item lines drawn, of a colour (1 white: stored, 0.6 grey: none of it), in their order
local function listed(color)
  local t = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w.z and w.z > -1100 and w.color and (w.color[1] == color or (color == 0.6 and w.color[1] == 0.66) or (color == 1 and w.color[1] == 1 and w.color[2] < 1 and w.color[2] > 0.85))
      and (w[2]:find("Book", 1, true) or w[2]:find("Kuu", 1, true) or w[2]:find("Notes", 1, true)) then t[#t + 1] = w[2] end
  end
  return table.concat(t, ", ")
end
local function tip_on(name)
  local w = drawn("text", name)
  assert(w, "no line " .. name)
  mouse_at(w[3] + 2, w[4] + 3); step(2)
  local t = own_tip()
  mouse_at(20, 470); step()
  return t and (t.title .. "|" .. table.concat(t.lines, "\n")) or nil
end
local function carried(e) return EntityGetParent(e) == INV_QUICK end
local I = "    "
screen_ui = { 640, 800 }
PC.panel_parts.usual.h = 755
PC.panel_parts.usual.w = 260
PC.set_box("show_gases", false); PC.set_box("show_liquids", false); PC.set_box("show_solids", false)
PC.set_box("merge_display", false)
tap(KEY_CELLAR)
step(3)

check(listed(0.6) == "Book - Notes On Grand Alchemy 1, Book - Notes On Grand Alchemy 2, Book - Notes On Grand Alchemy 3, Book - The Key, Kuu",
  "three files of one name and picture with a text each: three lines, numbered in the files' order; two with one text too: one line: " .. listed(0.6))
check(tip_on("Book - Notes On Grand Alchemy 2") == "Book - Notes On Grand Alchemy 2|(book_s_b)" and tip_on("Book - The Key") == "Book - The Key|(book_key, book_key_copy)",
  "each with its own file; the one line of two files with both")
PC.set_box("merge_display", true); step(2)
check(listed(0.6) == "Book, Kuu", "merged: one line for the set, as before")
check(tip_on("Book") == "Book|Includes:\n" .. I .. "Book - Notes On Grand Alchemy 1 (book_s_a)\n" .. I .. "Book - Notes On Grand Alchemy 2 (book_s_b)\n" .. I .. "Book - Notes On Grand Alchemy 3 (book_s_c)\n" .. I .. "Book - The Key (book_key, book_key_copy)",
  "its members each of them, with its file: " .. tostring(tip_on("Book")))

-- A stored one: known by its file -----------------------------------------------------------------
-- (the third part, its text changed: it is still the third)
local third = make_item("$item_book_s_a", { sprite = "data/items_gfx/book_s.png", file = B .. "book_s_c.xml", fields = { ui_description = "$something_else" } })
add_tag(third, "scroll")
-- (and one made from no file the game has: the name alone, no number)
local stray = make_item("$item_book_s_a", { sprite = "data/items_gfx/book_s.png", file = "mods/another/files/notes.xml" })
add_tag(stray, "scroll")
step(2)
store_all()
PC.set_box("merge_display", false); step(2)
check(listed(1) == "Book - Notes On Grand Alchemy, Book - Notes On Grand Alchemy 3",
  "stored: the one from the third file is the third line, white, its text whatever it is now; one from another file is the name alone: " .. listed(1))
check(listed(0.6) == "Book - Notes On Grand Alchemy 1, Book - Notes On Grand Alchemy 2, Book - The Key, Kuu", "the other parts still faded: " .. listed(0.6))
-- given back by its own line
click = { match = "( ) Retrieve Misc Items" }; step(3); click = nil
local w = drawn("text", "Book - Notes On Grand Alchemy 3")
mouse_at(w[3] + 2, w[4] + 3); step()
mouse_down = true; step(); mouse_down = false; step()
mouse_at(20, 470); step()
check(carried(third) and not carried(stray), "a click on the third's line gives back that one")
-- with everything unlimited, each part's line gives a new one of its own file
PC.INFINITE_SETTING = true -- (switched off in the mod: tests/infinite_off.lua)
settings["potion_cellar.infinite"] = true; step(2)
loaded = #entities_loaded
w = drawn("text", "Book - Notes On Grand Alchemy 2")
mouse_at(w[3] + 2, w[4] + 3); step()
mouse_down = true; step(); mouse_down = false; step()
mouse_at(20, 470); step(3)
check(entities_loaded[loaded + 1] == B .. "book_s_b.xml", "everything unlimited: the second's line gives a new one of the second's file: " .. tostring(entities_loaded[loaded + 1]))
io.write("\nall checks passed\n")
