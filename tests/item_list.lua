-- The game's own items there is none of (asked for in play): with "Show Misc Items" and "Show
-- unowned" ticked, the Browse Collection page has a faded line for each item of the game's that a
-- player carries and that is neither a flask, a pouch nor a wand, until one of it is stored.
-- What each is called and its picture are read from the game's files in the game, by the paths
-- in files/item_files.lua (made by dev/game_looks.py).
dofile("tests/support/stubs.lua")
-- The game's files, as this test has them. An item is made from the files it names.
GAME_FILES["data/entities/base_item.xml"] = [[<Entity tags="item"><ItemComponent item_name="$item_default" is_pickable="1" /></Entity>]]
GAME_FILES["data/entities/items/pickup/brimstone.xml"] = [[
<Entity tags="hittable,item_pickup">
  <Base file="data/entities/base_item.xml" />
  <!-- <ItemComponent item_name="$item_wrong" ui_sprite="wrong.png" /> -->
  <UIInfoComponent name="$item_other_name" />
  <ItemComponent
    item_name="$item_brimstone"
    ui_sprite="data/ui_gfx/items/brimstone.png"
    preferred_inventory="QUICK" >
  </ItemComponent>
</Entity>]]
GAME_FILES["data/entities/items/books/base_book.xml"] = [[<Entity><Base file="data/entities/base_item.xml"><ItemComponent item_name="$booktitle01" ui_sprite="data/ui_gfx/items/emerald_tablet.png" /></Base></Entity>]]
GAME_FILES["data/entities/items/books/book_02.xml"] = [[<Entity><Base file="data/entities/items/books/base_book.xml"><ItemComponent item_name="$booktitle02"></ItemComponent></Base></Entity>]]
GAME_FILES["data/entities/items/books/book_s_a.xml"] = [[<Entity><ItemComponent item_name="$item_book_s" ui_sprite="data/items_gfx/book_s.png" /></Entity>]]
GAME_FILES["data/entities/items/books/book_s_b.xml"] = [[<Entity><ItemComponent item_name="$item_book_s" ui_sprite="data/items_gfx/book_s.png" /><ItemComponentish item_name="no" /></Entity>]]
GAME_FILES["data/entities/items/pickup/moon.xml"] = [[<Entity><ItemComponent item_name="" ui_sprite="data/ui_gfx/items/moon.png" /><UIInfoComponent name="$item_moon" /></Entity>]]
GAME_FILES["data/entities/items/pickup/no_picture.xml"] = [[<Entity><ItemComponent item_name="$item_brimstone" /></Entity>]]
local NAMES = { ["$item_brimstone"] = "Kiuaskivi", ["$booktitle02"] = "Emerald Tablet - volume II", ["$item_book_s"] = "Notes on Grand Alchemy", ["$item_moon"] = "Kuu" }
local translate = GameTextGetTranslatedOrNot
function GameTextGetTranslatedOrNot(s) return NAMES[s] or translate(s) end
local texts_read = 0
local read_text = ModTextFileGetContent
function ModTextFileGetContent(path) texts_read = texts_read + 1; return read_text(path) end
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function all(kind, key) local t = {}; for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then t[#t + 1] = w end end; return t end
-- (as the list is read: across a line, then the next)
local function as_read(t)
  table.sort(t, function(a, b) if a[4] ~= b[4] then return a[4] < b[4] end return a[3] < b[3] end)
  local s = {}
  for i, w in ipairs(t) do s[i] = w[2] end
  return table.concat(s, ", ")
end
local function listed(color)
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.z and w.z > -1100 and w.color and w.color[1] == color and not w[2]:match("^%d+%%?$") and not w[2]:match("^x %d+$") then t[#t + 1] = w end end
  return as_read(t)
end

-- The mod's own list of the game's files ---------------------------------------------------------
local paths, bad, twice, has = PC.item_files, nil, nil, {}
for _, path in ipairs(paths) do
  if type(path) ~= "string" or not path:find("^data/entities/.+%.xml$") or path:find("/wands/", 1, true) or path:find("potion", 1, true) or path:find("powder_stash", 1, true) or path:find("/base_", 1, true) then bad = bad or path end
  twice = twice or (has[path] and path)
  has[path] = true
end
check(#paths > 50 and not bad and not twice, "files/item_files.lua: " .. #paths .. " of the game's entity files, each once, no wand, flask, pouch or base file" .. (bad and (": not " .. tostring(bad)) or ""))
check(has["data/entities/items/pickup/brimstone.xml"] and has["data/entities/items/books/book_02.xml"] and not has["data/entities/items/pickup/jar.xml"] and not has["data/entities/items/flute.xml"] and not has["data/entities/items/kantele.xml"],
  "a stone and a tablet are in it; the jar (a flask of another look) and the flute and the kantele (wands) aren't")
check(has["data/entities/animals/boss_alchemist/key.xml"], "the crystal key is in it, whose file is with the creature that drops it (it was missing: seen in play)")
check(not has["data/entities/items/books/book_all_spells.xml"] and not has["data/entities/items/pickup/egg_red.xml"] and not has["data/entities/items/pickup/egg_spiders.xml"],
  "the three files nothing in the game makes an item of aren't in it")

-- (this test's own files from here: one of them isn't there to read)
PC.item_files = {
  "data/entities/items/pickup/brimstone.xml", "data/entities/items/books/book_02.xml", "data/entities/items/books/book_s_a.xml",
  "data/entities/items/books/book_s_b.xml", "data/entities/items/pickup/moon.xml", "data/entities/items/pickup/no_picture.xml",
  "data/entities/items/pickup/gone.xml",
}
-- (a taller screen and panel than the game's, so that every line is in view)
screen_ui = { 640, 480 }
PC.panel_parts.usual.h = 435
tap(KEY_CELLAR)
step(3)

-- The faded lines --------------------------------------------------------------------------------
check(listed(1) == "" and listed(0.6) == "Bone Dust, Chilly Water, Emerald Tablet V.., Empty Alchemist'.., Empty Cocktail, Empty Jar, Empty Kaljapullo, Empty Potion, Empty Powder pouch, Exceedingly Unsta.., Greed Cursed Liquid, Gunpowder, Gunpowder - Explo.., Healium, Kiuaskivi, Kuu, Notes On Grand A.., Oil, Sand, Teleportatium, Water, Water - Temp, Whiskey",
  "the Browse Collection page, nothing stored: the game's items (and the six empty containers, none here) are listed by name among the substances, grey: " .. listed(0.6))
local name, icon = drawn("text", "Kiuaskivi"), drawn("image", "data/ui_gfx/items/brimstone.png")
check(icon and icon[5] == 0.3 and icon[3] == name[3] - 20 and icon.sx == 0.8, "each with its picture from the inventory, faded as a substance there is none of")
check(drawn("image", "data/ui_gfx/items/emerald_tablet.png") and drawn("image", "data/items_gfx/book_s.png") and drawn("image", "data/ui_gfx/items/moon.png"),
  "a name the file itself gives with the picture of the file it is made from; a name from the item's other parts when its own is empty")
check(#all("text", "Notes On Grand A..") == 1 and not drawn("text", "x 2") and drawn("text", "x 0") and drawn("text", "x 0").color[1] == 0.6, "two files with one name and one picture are one line, and a faded line's number is x0, grey")
check(not drawn("image", "wrong.png") and not drawn("text", "$item_wrong"), "what a file has in a comment isn't read")
local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(log:find("the game's items: 6 of 7 files read, 4 lines by name and picture", 1, true), "the log says how many files were read and how many lines they are")
local read = texts_read
step(5)
check(texts_read == read, "the files are read once, not every frame")

-- One of them stored -----------------------------------------------------------------------------
local stone = make_item("$item_brimstone", { sprite = "data/ui_gfx/items/brimstone.png" })
local mine = make_item("my own stone")
step(2)
store_all()
check(listed(1) == "Kiuaskivi, My Own Stone" and #all("text", "Kiuaskivi") == 1 and drawn("image", "data/ui_gfx/items/brimstone.png")[5] == 1,
  "a stored one takes the place of its faded line: white, its picture at full strength: " .. listed(1))
check(listed(0.6):find("Emerald Tablet V..", 1, true) and listed(0.6):find("Kuu", 1, true) and not listed(0.6):find("Kiuaskivi", 1, true), "the others are still faded")
make_item("$item_brimstone", { sprite = "data/ui_gfx/items/brimstone.png" })
step(); store_all()
check(#all("text", "Kiuaskivi") == 1 and drawn("text", "x 2"), "a second one stored: the same line, x2")

-- The boxes and the filter -----------------------------------------------------------------------
PC.set_filter("ku"); step(2)
check(listed(0.6) == "Kuu" and listed(1) == "", "the filter box's text leaves the faded lines it names: " .. listed(0.6))
PC.set_filter(""); PC.set_box("show_unowned", false); step(2)
check(listed(1) == "Kiuaskivi, My Own Stone" and listed(0.6) == "", "Show Unowned unticked: only what is stored")
PC.set_box("show_unowned", true); PC.set_box("show_misc", false); step(2)
check(not drawn("text", "Kuu") and not drawn("text", "Kiuaskivi") and drawn("text", "Oil"), "Show Misc Items unticked: no item, stored or not")
PC.set_box("show_misc", true)

-- The other pages --------------------------------------------------------------------------------
PC.set_page("retrieve"); step(3)
check(listed(1) == "Kiuaskivi, My Own Stone" and listed(0.6) == "", "the Retrieve page lists only what is stored: nothing faded")
PC.set_page("mix"); step(3)
check(not drawn("text", "Kuu") and not drawn("text", "Kiuaskivi"), "a Mix page lists no item")
io.write("\nall checks passed\n")
