-- The panel's pages (asked for in play): in the title bar, the four pages' names, "Browse Collection",
-- "Mix Potions" and "Manage Items", the one shown marked; a click on
-- another shows that page, and each page has its own lines, boxes and list. The three that
-- put items in the inventory begin with what it holds and storing it (the containers and the
-- Store buttons: tests/store.lua); there is no Store Items page (asked for in play).
-- The names are on as few lines as the panel's width allows. The page shown is kept in the
-- mod's settings.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end
local PAGES = { "Mix Potions", "Manage Items", "Browse Collection" }
-- the names as they are drawn: "(x) Mix Potions@0,0 ( ) Manage Items@83,0 ...", each with its
-- place from the first one's
local function names()
  local found, first = {}, nil
  for _, page in ipairs(PAGES) do
    local w = drawn("button", "(x) " .. page) or drawn("button", "( ) " .. page) or drawn("text", "(x) " .. page) or drawn("text", "( ) " .. page)
    if w then
      first = first or w
      found[#found + 1] = w[2] .. "@" .. w[3] - first[3] .. "," .. w[4] - first[4]
    end
  end
  return table.concat(found, " ")
end
local function wide(w) PC.panel_parts.usual.w = w; step(3) end
local function boxes() local n = 0; for _, w in ipairs(gui_log) do if (w[1] == "button" or w[1] == "text") and w[2]:find("^%[[x ]%] ") then n = n + 1 end end; return n end

globals["potion_cellar_amounts"] = "oil=1000;sand=1307;water=658"
globals["potion_cellar_empties"] = "2,1"
-- (the names' lines measured on the Retrieve page, whose first line is the Store buttons')
settings["potion_cellar.page"] = "retrieve"
tap(KEY_CELLAR)
step(3)

-- The names ------------------------------------------------------------------------------------
-- (the stand-in's letters are 5 wide: a name with its mark is 75, 80 and 105 (asked for in play:
-- Mix Potions first, then Manage Items, then Browse Collection); twice
-- the padding, 8, between two on a line. They are in the title bar, after the title, 65 wide
-- here, and twice the padding: the usual panel, 264 for its parts, has 191 for them: two, then
-- the third; the count's room, 103, is on a line of its own under them, tests/count.lua)
check(names() == "( ) Mix Potions@0,0 (x) Manage Items@83,0 ( ) Browse Collection@0,10",
  "the usual width: the names on two lines, the one shown marked: " .. names())
local shown, title = drawn("button", "(x) Manage Items"), drawn("text", "POTION CELLAR")
local first = drawn("button", "( ) Mix Potions")
-- (under the names' last line: the title bar's line 5 under their letters, then the padding)
local under_names = 10 + 1 + 4
-- (what is under the bar: the filter box, its text this far under the bar's line; the page's
-- own lines are at the panel's bottom, under the list)
local function lines_top() return drawn("text", "Filter By Name...")[4] end
local FILTER = lines_top() - (first[4] + 20 + under_names + 2)
check(first[3] == title[3] + 65 + 8 and first[4] == title[4] and FILTER >= 0 and FILTER < 10 and store_buttons()[1].y > lines_top(),
  "in the title bar, right of the title, on its line; the filter box under the bar, the page's own lines (the Store buttons) under the list")
check(hex(shown.color) == "ffffff" and hex(first.color) == "999999", "the one shown white, the others grey")
wide(340)
check(names() == "( ) Mix Potions@0,0 (x) Manage Items@83,0 ( ) Browse Collection@0,10", "a wider panel: still two on the first line: " .. names())
check(lines_top() == first[4] + 10 + under_names + 2 + FILTER, "the filter box under the bar, a line shorter (the count's room is beside the third name)")
-- (all three on one line from a panel 355 wide; the count's room, 103, beside them from 458)
wide(404)
check(names() == "( ) Mix Potions@0,0 (x) Manage Items@83,0 ( ) Browse Collection@171,0"
  and lines_top() == first[4] + 10 + under_names + 2 + FILTER, "a panel wide enough: all three on one line, the count's room on the next")
wide(640)
check(names() == "( ) Mix Potions@0,0 (x) Manage Items@83,0 ( ) Browse Collection@171,0"
  and lines_top() == first[4] + under_names + 2 + FILTER, "wide enough for the count beside the names: the bar one line, the filter box higher")
wide(171)
check(names() == "( ) Mix Potions@0,0 (x) Manage Items@0,10 ( ) Browse Collection@0,20", "a narrow one: one to a line: " .. names())
check(lines_top() == first[4] + 30 + under_names + 2 + FILTER, "and the filter box under them (the count's room on a line of its own)")
PC.panel_parts.usual.w = nil; step(3)

-- Each page --------------------------------------------------------------------------------------
-- (taller than the screen, so that the lists' lines are in view under the Store buttons and the
-- containers)
PC.panel_parts.usual.h = 600
step(2)
local filter = drawn("text", "Filter By Name...")
check(boxes() == 0 and #store_containers() == 0 and #store_buttons() == 4 and filter and filter[4] < store_buttons()[1].y and not drawn("text", "Oil") and drawn("text", "No Items In The Cellar"),
  "Manage Items: the Store buttons and no containers (asked for in play), the filter box and the list above them, no boxes; nothing stored: the list says the cellar has no items")
-- (how high the Store buttons are: the first one's box; across, they are in the middle on the
-- Retrieve page and right of the Mix button on the Mix page, asked for in play)
local function slots_place() local b = store_buttons()[1]; return b.y end
local slots_at = slots_place()
local count_shown = false
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("Displayed") then count_shown = true end end
check(count_shown, "and the count of what is listed")
printed = {}
click = { match = "(x) Manage Items" }; step(3); click = nil
check(#printed == 0 and settings["potion_cellar.page"] == "retrieve", "a click on the name of the page shown does nothing")
click = { match = "( ) Browse Collection" }; step(3); click = nil
check(settings["potion_cellar.page"] == "view" and printed[#printed] == "Potion Cellar: Browse Collection page selected", "a click on another: kept in the mod's setting, with a message: " .. tostring(printed[#printed]))
check(boxes() == 8 and #store_containers() == 0 and #store_buttons() == 0 and drawn("text", "Bone Dust") and drawn("text", "Oil"),
  "Browse Collection: no lines of its own, the eight boxes, and the substances")
-- (asked for in play: "Display Options:" and its two boxes, then "Filter By Type:" and its four, then
-- the filter box)
local options, by_type = drawn("text", "Display Options:"), drawn("text", "Filter By Type:")
filter = drawn("text", "Filter By Name...")
check(options and by_type and filter and options[4] < by_type[4] and by_type[4] < filter[4], "the options first, then the boxes of what is listed, then the filter box")
check(drawn("button", "[x] Show Unowned")[4] == options[4] and drawn("button", "[x] Merge Visual Variants")[4] == options[4] and drawn("button", "[x] Gas")[4] == by_type[4],
  "each group of boxes on the line of its label")
check(options[4] == drawn("button", "(x) Browse Collection")[4] + under_names, "the options right under the bar (one line of names: the panel as wide as the screen)")
-- (asked for in play: no line between the page's own lines and the boxes)
local above_options
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.OPTIONS_DIVIDER then above_options = w end end
check(not above_options, "no line above the options")
click = { match = "( ) Mix Potions" }; step(3); click = nil
check(settings["potion_cellar.page"] == "mix" and printed[#printed] == "Potion Cellar: Mix Potions page selected", "Mix Potions: " .. tostring(printed[#printed]))
check(names():find("(x) Mix Potions", 1, true) and hex(drawn("button", "(x) Mix Potions").color) == "ffffff", "the mark has moved")
check(boxes() == 5 and #store_buttons() == 4 and #store_containers() == 6 and drawn("text", "Empty Potion") and drawn("text", "Oil") and drawn("text", "Water") and drawn("text", "Sand") and not drawn("text", "Whiskey") and not drawn("text", "Bone Dust"),
  "Mix Potions: the five type boxes (tests/mix_types.lua), the six containers, the Store buttons and the Mix button, and every material there is some of, the powders with the liquids (asked for in play)")
check(slots_place() == slots_at and store_containers()[1].picture[3] < store_buttons()[1].x,
  "the Store buttons as high as on the Retrieve page (asked for in play), the containers left of them (the panel as wide as the screen)")
check(drawn("text", "Filter By Name..."), "with the filter box")
PC.set_filter("wa"); step(2)
check(drawn("text", "Water") and not drawn("text", "Oil"), "whose text leaves the lines it names")
PC.set_filter("zz"); step(2)
check(drawn("text", "All Potions Hidden") and not drawn("text", "Water") and not drawn("text", "Sand"), "a text that names nothing there is: the list says all materials are hidden")
PC.set_filter("sa"); step(2)
check(slots_place() == slots_at, "and the Store buttons as high again")
click = { match = "( ) Manage Items" }; step(3); click = nil
check(settings["potion_cellar.page"] == "retrieve" and PC.filter_text == "sa" and printed[#printed] == "Potion Cellar: Manage Items page selected",
  "Manage Items, the filter box's text still there: " .. tostring(printed[#printed]))
PC.set_filter(""); step(2)
check(boxes() == 0 and #store_buttons() == 4 and not drawn("text", "Mix New Potion") and not drawn("text", "Empty Potion") and not drawn("text", "Sand") and not drawn("text", "Oil"),
  "no Mix button, no boxes, no substance")
PC.panel_parts.usual.h = nil; step(2)

-- The page is kept -------------------------------------------------------------------------------
tap(KEY_CELLAR); step(2)
tap(KEY_CELLAR); step(3)
check(drawn("button", "(x) Manage Items") and drawn("text", "No Items In The Cellar"), "the cellar closed and opened: the same page")
check(drawn("text", "Filter By Name..."), "the filter box on the Retrieve page too")
PC.set_page("mix"); step(2)
check(drawn("text", "Empty Potion") and #store_containers() > 0 and drawn("text", "Filter By Name..."), "and on the Mix page, with its container and button")
-- (up to 1.0.0 there were two Mix pages, Mix Potions and Mix Powders)
settings["potion_cellar.page"] = "retrieve"; step(3)
settings["potion_cellar.page"] = "mix_pouch"; step(3)
check(PC.page() == "mix" and drawn("button", "(x) Mix Potions") and drawn("text", "Empty Potion"), "one of the two Mix pages there were, in the setting: Mix Potions")
settings["potion_cellar.page"] = "mix_flask"; step(3)
check(PC.page() == "mix" and drawn("button", "(x) Mix Potions"), "and the other")
settings["potion_cellar.page"] = "cupboard"; step(3)
check(drawn("button", "(x) Browse Collection") and boxes() == 8, "a page the mod hasn't, in the setting: Browse Collection")

-- The settings menu's part ---------------------------------------------------------------------
local f = assert(io.open("settings.lua", "rb")); local menu = f:read("*a"); f:close()
local at, in_order = 0, true
for _, id in ipairs({ "show_unowned", "merge_display", "show_gases", "show_fire", "show_liquids", "show_solids", "show_static", "show_misc" }) do
  local found = menu:find('id = "' .. id .. '"', 1, true)
  if not found or found < at then in_order = false else at = found end
  -- (a type box's name begins with the menu's own word, SHOW, as the mod's with {show})
  local name = PC.text.name[id]
  local rest = name:sub(1, #PC.text.name.show + 1) == PC.text.name.show .. " " and name:sub(#PC.text.name.show + 2)
  local written = id:find("^show_") and id ~= "show_unowned" and ('name = SHOW .. " ' .. tostring(rest) .. '"') or ('name = "' .. name .. '"')
  if not menu:find(written, 1, true) then in_order = false end
end
check(in_order and menu:find('id = "page"', 1, true), "the settings menu has the eight boxes, in the panel's order and by its names, and keeps the page")
check(menu:find('local SHOW = "' .. PC.text.name.show .. '"', 1, true) ~= nil, "and the menu's word before the type boxes' names is the mod's {show}")
io.write("\nall checks passed\n")
