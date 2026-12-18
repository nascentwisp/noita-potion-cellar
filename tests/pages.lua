-- The panel's pages (asked for in play): in the title bar, the five pages' names, "View Items",
-- "Store Items", "Mix Potions", "Mix Powders" and "Retrieve Misc Items", the one shown marked;
-- a click on another shows that page, and each page has its own lines, boxes and list (the
-- Store Items page has no boxes and no list).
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
local PAGES = { "View Items", "Store Items", "Mix Potions", "Mix Powders", "Retrieve Misc Items" }
-- the names as they are drawn: "(x) View Items@0,0 ( ) Store Items@78,0 ...", each with its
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
-- (the names' lines measured on the Store Items page, whose first line is the containers')
settings["potion_cellar.page"] = "store"
tap(KEY_CELLAR)
step(3)

-- The names ------------------------------------------------------------------------------------
-- (the stand-in's letters are 5 wide: a name with its mark is 70 or 75, the last one 115; twice
-- the padding, 8, between two on a line. They are in the title bar, after the title, 65 wide
-- here, and twice the padding: the usual panel, 264 for its parts, has 191 for them: two, then
-- two, then the fifth; the count's room, 103, is on a line of its own under them, tests/count.lua)
check(names() == "( ) View Items@0,0 (x) Store Items@78,0 ( ) Mix Potions@0,10 ( ) Mix Powders@83,10 ( ) Retrieve Misc Items@0,20",
  "the usual width: the names on three lines, the one shown marked: " .. names())
local store, title = drawn("button", "(x) Store Items"), drawn("text", "POTION CELLAR")
local first = drawn("button", "( ) View Items")
-- (under the names' last line: the title bar's line 5 under their letters, then the padding)
local under_names = 10 + 1 + 4
check(first[3] == title[3] + 65 + 8 and first[4] == title[4] and drawn("text", "Containers:")[4] == first[4] + 30 + under_names + 8,
  "in the title bar, right of the title, on its line; the page's own lines under the bar (the first has the containers' pictures, 32 tall, a name and a number beside each in their middle)")
check(hex(store.color) == "ffffff" and hex(first.color) == "999999", "the one shown white, the others grey")
wide(404)
check(names() == "( ) View Items@0,0 (x) Store Items@78,0 ( ) Mix Potions@161,0 ( ) Mix Powders@244,0 ( ) Retrieve Misc Items@0,10", "a wider panel: four on the first line: " .. names())
check(drawn("text", "Containers:")[4] == first[4] + 10 + under_names + 8, "the page's lines under the bar, a line shorter")
-- (all five on one line from a panel 521 wide; the count's room, 103, beside them from 632)
wide(560)
check(names() == "( ) View Items@0,0 (x) Store Items@78,0 ( ) Mix Potions@161,0 ( ) Mix Powders@244,0 ( ) Retrieve Misc Items@327,0"
  and drawn("text", "Containers:")[4] == first[4] + 10 + under_names + 8, "a panel wide enough: all five on one line, the count's room on the next")
wide(640)
check(names() == "( ) View Items@0,0 (x) Store Items@78,0 ( ) Mix Potions@161,0 ( ) Mix Powders@244,0 ( ) Retrieve Misc Items@327,0"
  and drawn("text", "Containers:")[4] == first[4] + under_names + 8, "wide enough for the count beside the names: the bar one line, the page's lines higher")
wide(171)
check(names() == "( ) View Items@0,0 (x) Store Items@0,10 ( ) Mix Potions@0,20 ( ) Mix Powders@0,30 ( ) Retrieve Misc Items@0,40", "a narrow one: one to a line: " .. names())
check(drawn("text", "Containers:")[4] == first[4] + 50 + under_names + 8, "and the page's lines under them (the count's room on a line of its own)")
PC.panel_parts.usual.w = nil; step(3)

-- Each page --------------------------------------------------------------------------------------
check(boxes() == 0 and drawn("text", "Containers:") and drawn("text", "Store All") and not drawn("text", "Filter By Name...") and not drawn("text", "Oil") and not drawn("text", "All Items Hidden"),
  "Store Items: the empty ones and the Store buttons; no boxes, no filter box, no list")
local containers_at = drawn("text", "Containers:")
-- (where the containers' pictures begin: the first one's top)
local function pictures_top()
  local top
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[2]:find("_outline.png", 1, true) and w.sx ~= 3 then top = math.min(top or w[4], w[4]) end end
  return top
end
local pictures_at = pictures_top()
check(containers_at[4] < drawn("text", "Store All")[4], "the containers' line is above the Store buttons")
local count_shown = false
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("Displayed") then count_shown = true end end
check(not count_shown, "and no count of what is listed")
printed = {}
click = { match = "(x) Store Items" }; step(3); click = nil
check(#printed == 0 and settings["potion_cellar.page"] == "store", "a click on the name of the page shown does nothing")
click = { match = "( ) View Items" }; step(3); click = nil
check(settings["potion_cellar.page"] == "view" and printed[#printed] == "Potion Cellar: View Items selected", "a click on another: kept in the mod's setting, with a message: " .. tostring(printed[#printed]))
check(boxes() == 6 and not drawn("text", "Containers:") and not drawn("text", "Store All") and drawn("text", "Bone Dust") and drawn("text", "Oil"),
  "View Items: no lines of its own, the six boxes, and the substances")
-- (asked for in play: "Display Options:" and its two boxes, then "Filter By Type:" and its four, then
-- the filter box)
local options, by_type, filter = drawn("text", "Display Options:"), drawn("text", "Filter By Type:"), drawn("text", "Filter By Name...")
check(options and by_type and filter and options[4] < by_type[4] and by_type[4] < filter[4], "the options first, then the boxes of what is listed, then the filter box")
check(drawn("button", "[x] Show Unowned")[4] == options[4] and drawn("button", "[x] Merge Visual Variants")[4] == options[4] and drawn("button", "[x] Gases")[4] == by_type[4],
  "each group of boxes on the line of its label")
check(options[4] == drawn("button", "(x) View Items")[4] + under_names, "the options right under the bar (one line of names: the panel as wide as the screen)")
-- (asked for in play: no line between the page's own lines and the boxes)
local above_options
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.OPTIONS_DIVIDER then above_options = w end end
check(not above_options, "no line above the options")
click = { match = "( ) Mix Potions" }; step(3); click = nil
check(settings["potion_cellar.page"] == "mix_flask" and printed[#printed] == "Potion Cellar: Mix Potions selected", "Mix Potions: " .. tostring(printed[#printed]))
check(names():find("(x) Mix Potions", 1, true) and hex(drawn("button", "(x) Mix Potions").color) == "ffffff", "the mark has moved")
check(boxes() == 0 and not drawn("text", "Store All") and drawn("text", "Containers:") and drawn("text", "Mix") and drawn("text", "Oil") and drawn("text", "Water") and not drawn("text", "Sand") and not drawn("text", "Whiskey"),
  "Mix Potions: no boxes, the Mix button, and the liquids there is some of")
check(drawn("text", "Containers:")[3] == containers_at[3] and pictures_top() == pictures_at, "the containers' line begins where the containers do on the Store Items page (its pictures smaller)")
check(drawn("text", "Filter By Name..."), "with the filter box")
PC.set_filter("wa"); step(2)
check(drawn("text", "Water") and not drawn("text", "Oil"), "whose text leaves the lines it names")
click = { match = "( ) Mix Powders" }; step(3); click = nil
check(settings["potion_cellar.page"] == "mix_pouch" and PC.filter_text == "wa" and drawn("text", "All Items Hidden") and not drawn("text", "Sand"),
  "Mix Powders: the filter box's text is still there, and leaves no powder: the list says all are hidden")
PC.set_filter(""); step(2)
check(boxes() == 0 and drawn("text", "Mix") and drawn("text", "Sand") and not drawn("text", "Oil") and not drawn("text", "Bone Dust"), "emptied: the powders there is some of")
check(drawn("text", "Containers:")[3] == containers_at[3] and pictures_top() == pictures_at, "and the containers' line in the same place again")
click = { match = "( ) Retrieve Misc Items" }; step(3); click = nil
check(settings["potion_cellar.page"] == "retrieve" and printed[#printed] == "Potion Cellar: Retrieve Misc Items selected", "Retrieve Misc Items: " .. tostring(printed[#printed]))
check(boxes() == 0 and not drawn("text", "Store All") and not drawn("text", "Containers:") and not drawn("text", "Mix") and drawn("text", "Filter By Name...") and not drawn("text", "Sand") and not drawn("text", "Oil"),
  "no lines of its own, no boxes, no substance; the filter box")
check(drawn("text", "All Items Hidden"), "nothing stored: the list says all are hidden")
local filter_y = drawn("text", "Filter By Name...")[4]
check(filter_y < drawn("button", "(x) Retrieve Misc Items")[4] + 30, "the filter box right under the names")
-- (the filter box has the keyboard, then the Store Items page is shown: no filter box there,
-- so the keyboard is given back)
PC.focus_search(PLAYER); step()
check(PC.ui.search_focus == true, "(the filter box has the keyboard)")
PC.set_page("store"); step(2)
check(PC.ui.search_focus == false and comps[CONTROLS].f.enabled == true, "the Store Items page shown: the filter box gives the keyboard back")
PC.set_page("retrieve"); step(2)

-- The page is kept -------------------------------------------------------------------------------
tap(KEY_CELLAR); step(2)
tap(KEY_CELLAR); step(3)
check(drawn("button", "(x) Retrieve Misc Items") and drawn("text", "All Items Hidden"), "the cellar closed and opened: the same page")
check(drawn("text", "Filter By Name..."), "the filter box on the Retrieve page too")
PC.set_page("mix_flask"); step(2)
check(drawn("text", "Mix") and drawn("text", "Containers:") and drawn("text", "Filter By Name..."), "and on a Mix page, with its flask and button")
settings["potion_cellar.page"] = "cupboard"; step(3)
check(drawn("button", "(x) View Items") and boxes() == 6, "a page the mod hasn't, in the setting: View Items")

-- The settings menu's part ---------------------------------------------------------------------
local f = assert(io.open("settings.lua", "rb")); local menu = f:read("*a"); f:close()
local at, in_order = 0, true
for _, id in ipairs({ "show_unowned", "merge_display", "show_gases", "show_liquids", "show_solids", "show_misc" }) do
  local found = menu:find('id = "' .. id .. '"', 1, true)
  if not found or found < at then in_order = false else at = found end
  if not menu:find('name = "' .. PC.text.name[id] .. '"', 1, true) then in_order = false end
end
check(in_order and menu:find('id = "page"', 1, true), "the settings menu has the seven boxes, in the panel's order and by its names, and keeps the page")
io.write("\nall checks passed\n")
