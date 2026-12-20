-- A line's tooltip, beyond the whole name of a name cut short (each asked for in play):
--   * on the Browse Collection page, every substance's line: its name, then the game's id of its
--     material in brackets ("(water_ice)"), so that it can be looked up;
--   * there, every item's line: its name, then the name of the game's file it is made from,
--     without its folders and extension, in brackets ("(moon)"), and a kept item's own file;
--   * there, a line that is several things as one (Merge Visual Variants): its name, then
--     "Includes:" and each of them on a line of its own, indented, with its id or file;
--   * anywhere in the line's cell, up to the grid's lines, so that there is no place between
--     two cells with no tooltip (asked for in play);
--   * on the Manage Items page, a stored item with something of its own that its line
--     doesn't say: its name, then "Current State:" and that of the one a click gives back (a
--     runestone on or off, how often an orb was kicked, the crystal key's description, what a
--     kept flask holds). With everything unlimited, what a new one from the game's file has.
--     Every item's tooltip there ends with "Click to retrieve", one with nothing of its own
--     having that alone.
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellDataChild _parent="water" name="water_temp" wang_color="ff112233" />
  <CellDataChild _parent="water" name="water_ice" wang_color="ff112234" density="90" > <Graphics color="ff80C0FF" /> </CellDataChild>
</Materials>]]
local RUNE_KICK = "data/scripts/items/runestones/runestone_activate.lua"
GAME_FILES["data/entities/items/pickup/runestones/runestone_slow.xml"] = [[<Entity name="unknown" tags="item_physics,item_pickup">
  <LuaComponent _tags="enabled_in_world" script_kick="]] .. RUNE_KICK .. [[" />
  <ItemComponent item_name="$item_runestone_slow" ui_sprite="data/ui_gfx/items/runestone_slow.png" />
  <VariableStorageComponent name="active" value_int="0" ></VariableStorageComponent></Entity>]]
GAME_FILES["data/entities/items/pickup/physics_gold_orb.xml"] = [[<Entity tags="item_pickup">
  <LuaComponent script_kick="data/scripts/items/gold_orb.lua" />
  <ItemComponent item_name="$item_gold_orb" ui_sprite="data/ui_gfx/items/gold_orb.png" />
  <VariableStorageComponent name="kick_count" value_int="0" /></Entity>]]
GAME_FILES["data/entities/animals/boss_alchemist/key.xml"] = [[<Entity tags="hittable,alchemist_key">
  <ItemComponent item_name="$item_key" ui_sprite="data/ui_gfx/items/key.png" ui_description="$itemdesc_key_0" />
  <VariableStorageComponent name="status" value_int="0" /></Entity>]]
GAME_FILES["data/entities/items/books/base_book.xml"] = [[<Entity tags="tablet"><ItemComponent item_name="$booktitle01" ui_sprite="data/ui_gfx/items/emerald_tablet.png" /></Entity>]]
local function tablet(n) return '<Entity tags="tablet"><Base file="data/entities/items/books/base_book.xml"><ItemComponent item_name="$booktitle' .. n .. '"></ItemComponent></Base></Entity>' end
GAME_FILES["data/entities/items/books/book_01.xml"] = tablet("01")
GAME_FILES["data/entities/items/books/book_02.xml"] = tablet("02")
GAME_FILES["data/entities/items/pickup/moon.xml"] = [[<Entity><ItemComponent item_name="$item_moon" ui_sprite="data/ui_gfx/items/moon.png" /></Entity>]]
local NAMES = {
  ["$item_runestone_slow"] = "Runestone of weight", ["$item_gold_orb"] = "Shiny orb", ["$item_key"] = "Crystal key",
  ["$itemdesc_key_0"] = "The key is voiceless.", ["$itemdesc_alchemy_key_musicbox_2"] = "The key remembers two songs.",
  ["$booktitle01"] = "Emerald Tablet of Thoth", ["$booktitle02"] = "Emerald Tablet - volume II", ["$item_moon"] = "Kuu",
  ["$item_potion"] = "Potion",
}
local translate = GameTextGetTranslatedOrNot
function GameTextGetTranslatedOrNot(s) return NAMES[s] or translate(s) end
load_mod()
print = function() end
PC.text.substance.word = {}
PC.item_files = {
  "data/entities/items/pickup/runestones/runestone_slow.xml", "data/entities/items/pickup/physics_gold_orb.xml",
  "data/entities/animals/boss_alchemist/key.xml", "data/entities/items/books/book_01.xml", "data/entities/items/books/book_02.xml",
  "data/entities/items/pickup/moon.xml",
}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function mouse_at(x, y) mouse_at_ui(x, y * 360 / screen_ui[2]) end
-- the line's tooltip (the mod's own) with the mouse on its name: "title|lines", or nil
local function tip_on(name)
  local w = drawn("text", name)
  assert(w, "no line " .. name)
  mouse_at(w[3] + 2, w[4] + 3); step(2)
  local t = own_tip()
  mouse_at(20, 470); step()
  return t and (t.title .. "|" .. table.concat(t.lines, "\n")) or nil
end
local function holder() for _, c in ipairs(ents[PLAYER].children) do if ents[c].name == "potion_cellar_items" then return c end end end
local function carried(e) return EntityGetParent(e) == INV_QUICK end
local function hold(e) comps[INV2].f.mActiveItem = e end
local I = "    "

-- (a taller screen and panel than the game's (the pages with Store buttons have them and
-- the containers above their list), with one wide column, so that no name is cut)
screen_ui = { 640, 800 }
PC.panel_parts.usual.h = 755
PC.panel_parts.usual.w = 260
PC.set_box("show_gases", false); PC.set_box("show_solids", false)
PC.set_box("show_liquids", true); PC.set_box("show_misc", true); PC.set_box("show_unowned", true)
hold(WAND)
tap(KEY_CELLAR)
step(3)

-- Includes ---------------------------------------------------------------------------------------
check(tip_on("Water") == "Water|Includes:\n" .. I .. "Water (water)\n" .. I .. "Water - Temp (water_temp)",
  "Merge Visual Variants ticked: the line that is Water and its colour has its name, then Includes: and each of them on a line of its own, indented, with the game's id of each: " .. tostring(tip_on("Water")))
check(tip_on("Chilly Water") == "Chilly Water|(water_ice)", "a line that is one material: its name, and the game's id of it on the next line (asked for in play): " .. tostring(tip_on("Chilly Water")))
check(tip_on("Emerald Tablet") == "Emerald Tablet|Includes:\n" .. I .. "Emerald Tablet - Thoth (book_01)\n" .. I .. "Emerald Tablet - Vol. II (book_02)",
  "a set of items that only read differently, as one line: the same, with each item's own line and its file: " .. tostring(tip_on("Emerald Tablet")))
check(tip_on("Kuu") == "Kuu|(moon)", "an item on its own: its name, and the game's file it is made from (asked for in play): " .. tostring(tip_on("Kuu")))

-- anywhere in a line's cell: under its picture, up to the grid line between it and the next
-- row, and left of its picture, in the padding (a picture's top is 3 above its name's text
-- here; the lines are 20 apart, a picture of 16 and the padding 4, the grid line 1 into it)
local function title_at(x, y)
  mouse_at(x, y); step(2)
  local t = own_tip()
  mouse_at(20, 470); step()
  return t and t.title or ""
end
local first_w = drawn("text", "Alchemist's Flask")
local pic_x, pic_y = first_w[3] - 20, first_w[4] - 3
-- (the Alchemist's Flask, an empty container, the first row here, the Beer Bottle the second)
check(title_at(pic_x + 4, pic_y + 16.5) == "Alchemist's Flask" and title_at(pic_x - 1.5, pic_y + 8) == "Alchemist's Flask" and title_at(pic_x + 4, pic_y - 3.5) == "Alchemist's Flask",
  "the mouse in the line's cell outside its picture and name (under it up to the grid line, left of it, above it up to the list's edge): its tooltip (asked for in play)")
check(title_at(pic_x + 4, pic_y + 17.5) == "Beer Bottle" and title_at(pic_x + 4, pic_y + 20 - 2.5) == "Beer Bottle" and title_at(pic_x + 4, pic_y + 20 - 3.5) == "Alchemist's Flask",
  "past the grid line the next row's cell, its tooltip, from the grid line on: the two meet with no gap")
-- the colour: a merged line's name a little warmer than the others'
local function color_of(name) local w = drawn("text", name); return w and w.color and table.concat(w.color, ",") end
check(color_of("Water") == "0.66,0.6,0.5" and color_of("Emerald Tablet") == "0.66,0.6,0.5" and color_of("Chilly Water") == "0.6,0.6,0.6" and color_of("Kuu") == "0.6,0.6,0.6",
  "a merged line there is none of: the grey with a touch of gold; a line of one thing the plain grey: " .. tostring(color_of("Water")))
PC.amounts.water_temp, PC.amounts.water_ice = 300, 300; step(2)
check(color_of("Water") == "1,0.9,0.72" and color_of("Chilly Water") == "1,1,1",
  "with some of each: the merged line's name white with the touch of gold, the other white: " .. tostring(color_of("Water")))

-- where it is: the mod's own, its lines aligned to the left, 10 right of the square of the
-- line the mouse is in, in a box of the game's tooltip picture 5 larger than its text
local water = drawn("text", "Water")
mouse_at(water[3] + 2, water[4] + 3); step(2)
local t = own_tip()
local line_x = water[3] - 20      -- the line's area begins at its picture
-- (the mouse 22 into the line: in its second square of 16)
check(t.texts[1][3] == line_x + 16 + 16 + 10 and t.texts[2][3] == t.texts[1][3] and t.texts[3][3] == t.texts[1][3],
  "right of the square under the mouse, 10 from it, every line beginning where the first does")
check(t.texts[1][4] == water[4] - 5 + 2 and t.texts[2][4] == t.texts[1][4] + 11 + 2 and t.texts[3][4] == t.texts[2][4] + 13,
  "level with the line's top; the lines under the name 2 under it and 13 apart, as the game has them")
check(t.box and t.box[2] == t.texts[1][3] - 5 and t.box[4] == 5 * #(I .. "Water - Temp (water_temp)") + 10 and t.box.z == -10099,
  "in a box of data/ui_gfx/decorations/9piece0_gray.png 5 larger on every side, behind the text: " .. tostring(t.box and t.box[4]))
local function anim(kind) for i = #anim_log, 1, -1 do if anim_log[i][1] == kind then return anim_log[i] end end end
check(anim("fade")[2] == PC.widgets.ID.TIP_FADE and anim("fade")[3] == 0.1 and anim("fade")[5] == false and anim("scale")[3] == 0.07,
  "fading and growing in at the game's pace, not started anew while it stays")
local tips = 0
for _, w in ipairs(gui_log) do if w[1] == "tooltip" and w[2] == "Water" then tips = tips + 1 end end
check(tips == 0, "the game's own tooltip isn't used for it")
local chilly = drawn("text", "Chilly Water")
mouse_at(chilly[3] + 2, chilly[4] + 3); step(); mouse_at(water[3] + 2, water[4] + 3); step()
check(anim("fade")[5] == true, "another line's: started anew")
mouse_at(20, 470); step()
-- near the screen's right edge: left of the square, its lines still aligned to the left
PC.panel_parts.usual.x = 520; step(3)
water = drawn("text", "Water")
mouse_at(water[3] + 2, water[4] + 3); step(2)
t = own_tip()
local width = 5 * #(I .. "Water - Temp (water_temp)")
check(t.texts[1][3] == water[3] - 20 + 16 - 10 - width and t.texts[2][3] == t.texts[1][3] and t.texts[3][3] == t.texts[1][3],
  "with no room for it right of the square: left of it, 10 from it, its lines still aligned to the left: " .. t.texts[1][3])
mouse_at(20, 470); step()
PC.panel_parts.usual.x = TEST_PLACE.x; step(3)

PC.set_box("merge_display", false); step(2)
check(color_of("Water") == "0.6,0.6,0.6" and color_of("Water - Temp") == "1,1,1", "unmerged: no touch of gold, owned or not")
check(tip_on("Water") == "Water|(water)" and tip_on("Water - Temp") == "Water - Temp|(water_temp)" and tip_on("Emerald Tablet - Thoth") == "Emerald Tablet - Thoth|(book_01)",
  "Merge Visual Variants unticked: the lines are each one thing: a material's with its id, an item's with its file")
PC.set_box("merge_display", true); step(2)

-- Current State ---------------------------------------------------------------------------------
local function runestone(active)
  local e = make_item("$item_runestone_slow", { sprite = "data/ui_gfx/items/runestone_slow.png" })
  add_comp(e, "LuaComponent", { script_kick = RUNE_KICK })
  add_comp(e, "VariableStorageComponent", { name = "active", value_int = active })
  return e
end
local on, off = runestone(1), runestone(0)
local orb = make_item("$item_gold_orb", { sprite = "data/ui_gfx/items/gold_orb.png" })
add_comp(orb, "LuaComponent", { script_kick = "data/scripts/items/gold_orb.lua" })
add_comp(orb, "VariableStorageComponent", { name = "kick_count", value_int = 3 })
step()
store_all()
check(not carried(on) and not carried(off) and not carried(orb), "(the two runestones and the orb are kept)")
local key = make_item("$item_key", { sprite = "data/ui_gfx/items/key.png", fields = { ui_description = "$itemdesc_alchemy_key_musicbox_2" } })
add_tag(key, "alchemist_key")
add_comp(key, "VariableStorageComponent", { name = "music_machine", value_int = 2 })
-- (a flask of another look, one the cellar doesn't know as a container, is kept whole)
local flask = make_container("flask", { fire = 500 }, { sprite = "data/ui_gfx/items/potion_of_another_mod.png" })
local stone = make_item("$item_moon", { sprite = "data/ui_gfx/items/moon.png", file = "data/entities/items/pickup/moon_of_another_mod.xml" })
step()
store_all()
check(EntityGetParent(flask) == holder() and EntityGetParent(key) == holder(), "(the key, the flask and the stone are kept)")
step(2)
check(tip_on("Runestone Of Weight") == "Runestone Of Weight|(runestone_slow)",
  "on the Browse Collection page a kept item has no Current State, only its file: " .. tostring(tip_on("Runestone Of Weight")))
-- (and a kept one from a file of that name in another folder: the name once)
local stone2 = make_item("$item_moon", { sprite = "data/ui_gfx/items/moon.png", file = "mods/another/files/moon_of_another_mod.xml" })
step(); store_all(); step(2)
check(tip_on("Kuu") == "Kuu|(moon, moon_of_another_mod)",
  "one kept from another file than the game's for its line: both on one line, the game's first (seen in play: Notes On Grand Alchemy, five of the game's files, had five lines): " .. tostring(tip_on("Kuu")))
check(tip_on("Potion") == nil, "a kept item made from no file (here a flask of another look the stand-in makes so): none, its name being whole")

local R = "\nClick to retrieve" -- (the last line of every tooltip on the page: asked for in play)
click = { match = "( ) Manage Items" }; step(3); click = nil
check(tip_on("Runestone Of Weight") == "Runestone Of Weight|Current State:\n" .. I .. "Inactive" .. R,
  "the runestones: their name, then Current State: and the state of the one a click gives back, the last one kept (off)")
local w = drawn("text", "Runestone Of Weight")
mouse_at(w[3] + 2, w[4] + 3); step()
mouse_down = true; step(); mouse_down = false; step()
mouse_at(20, 470); step()
check(carried(off) and not carried(on), "(a click gives back that one)")
check(tip_on("Runestone Of Weight") == "Runestone Of Weight|Current State:\n" .. I .. "Active" .. R, "then the one left: on")
check(tip_on("Shiny Orb") == "Shiny Orb|Current State:\n" .. I .. "Kicked 3 Times" .. R, "the shiny orb: how often it has been kicked")
check(tip_on("Crystal Key") == "Crystal Key|Current State:\n" .. I .. "The key remembers two songs." .. R, "the crystal key: its description, the game's own words")
check(tip_on("Potion") == "Potion|Current State:\n" .. I .. "Fire 50%" .. R, "a kept flask: what it holds, of what it can hold")
check(tip_on("Kuu") == "Kuu|Click to retrieve", "an item with nothing of its own: its name, and what a click does (asked for in play: every item there has a tooltip)")

-- with everything unlimited, a new one is given: what a new one has
PC.INFINITE_SETTING = true -- (switched off in the mod: tests/infinite_off.lua)
settings["potion_cellar.infinite"] = true; step(2)
check(tip_on("Runestone Of Weight") == "Runestone Of Weight|Current State:\n" .. I .. "Inactive" .. R, "Infinite Cellar: a runestone as the game's file makes it, off")
check(tip_on("Shiny Orb") == "Shiny Orb|Current State:\n" .. I .. "Never Kicked" .. R and tip_on("Crystal Key") == "Crystal Key|Current State:\n" .. I .. "The key is voiceless." .. R,
  "an orb never kicked, the key with its first description")
check(tip_on("Potion") == "Potion|Current State:\n" .. I .. "Fire 50%" .. R, "a kept item the game has no file for is still given back itself: what it holds")
settings["potion_cellar.infinite"] = false; step(2)
