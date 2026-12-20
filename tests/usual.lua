-- How the panel is until a setting is changed: the settings in use in play when they were
-- made the usual ones (asked for in play): the panel 10 in from each of the screen's edges,
-- every one of the Browse Collection page's boxes ticked, the cellar opened first on Mix
-- Potions (asked for in play). The panel is fixed (asked
-- for in play): not moved, resized or collapsed, its title bar with no buttons but the
-- pages' names and the count, and its filter box and boxes always shown. The other tests
-- run in a small panel of their own with every box ticked (the stand-in's load_mod).
dofile("tests/support/stubs.lua")
load_mod(true)
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end

-- The boxes ---------------------------------------------------------------------------------------
local USUAL = { show_gases = true, show_fire = true, show_liquids = true, show_solids = true, show_static = true, show_misc = true, show_unowned = true, merge_display = true }
local none_set, as_usual = true, true
for id, on in pairs(USUAL) do
  if settings["potion_cellar." .. id] ~= nil then none_set = false end
  if PC.box(id) ~= on then as_usual = false end
end
check(none_set and as_usual, "no setting set: every box is ticked: all six types listed, the ones there is none of too, variants merged")
-- (the settings menu has the same: it is the game that gives a setting its value there)
local menu = io.open("settings.lua", "rb"):read("*a")
local same = true
for id, on in pairs(USUAL) do
  local value = menu:match('id = "' .. id .. '",.-value_default = (%a+),')
  if value ~= tostring(on) then same = false; io.write("     ", id, " is ", tostring(value), " in settings.lua\n") end
end
check(same, "settings.lua gives each box the same value to begin with")
tap(KEY_CELLAR)
step(3)
check(PC.page() == "mix" and drawn("button", "(x) Mix Potions") and settings["potion_cellar.page"] == nil and menu:find('id = "page",%s*value_default = "mix",') ~= nil,
  "the first page shown is Mix Potions, here and in settings.lua")
PC.set_page("view"); step(3)
check(drawn("button", "[x] Gas") and drawn("button", "[x] Fire") and drawn("button", "[x] Liquid") and drawn("button", "[x] Powder") and drawn("button", "[x] Solid") and drawn("button", "[x] Item")
  and drawn("button", "[x] Show Unowned") and drawn("button", "[x] Merge Visual Variants"), "the boxes are drawn so")
local all_listed, n = true, 0
for _, s in ipairs(PC.substances()) do n = n + 1; all_listed = all_listed and PC.listed(s) end
check(all_listed and n > 0 and drawn("text", "Water") ~= nil, "and the list has every substance: " .. n)

-- Its place and size ------------------------------------------------------------------------------
-- (the screen here is the game's 640 x 360)
local p = panel()
check(p[2] == 10 and p[3] == 10 and p[4] == 620 and p[5] == 340,
  "the area 10 in from each of the screen's edges: " .. p[2] .. "," .. p[3] .. ", " .. p[4] .. " x " .. p[5])
-- (the list in it is 614 wide, 608 beside a scroll bar: four columns at the usual column
-- width, set in play)
check(PC.list.rows(1, p[4] - 6).cols == 4 and PC.list.rows(1, p[4] - 6 - PC.list_view.gutter()).cols == 4, "its list has four columns, with a scroll bar too")
-- a list that scrolls: the scroll bar's gutter is inside that
PC.set_box("merge_display", false)
step(3)
local scrolled = panel()
check(PC.list_view.gutter() > 0 and scrolled[2] + scrolled[4] == 630 and scrolled[2] == p[2], "with a list that scrolls its right end is the same: the scroll bar is inside it")
PC.set_box("merge_display", true)
step(3)
-- another screen (the game's interface is wider on a wider screen, and can be taller)
screen_ui = { 960, 405 }
step(3)
p = panel()
check(p[2] == 10 and p[3] == 10 and p[4] == 940 and p[5] == 385, "on a screen 960 x 405: 10 in from each edge too: " .. p[4] .. " x " .. p[5])
screen_ui = { 640, 360 }
step(3)
-- the mod setting Screen Edge Padding (asked for in play): that far in from all four edges
check(menu:match('id = "screen_pad",.-value_default = (%d+),') == "10", "Screen Edge Padding is 10 to begin with: as above")
settings["potion_cellar.screen_pad"] = "0"; step(3)
p = panel()
check(p[2] == 0 and p[3] == 0 and p[4] == 640 and p[5] == 360, "at 0: the whole screen, the border just off it (it is 2 outside the panel's area): " .. p[2] .. "," .. p[3] .. ", " .. p[4] .. " x " .. p[5])
settings["potion_cellar.screen_pad"] = "2.4"; step(3)
p = panel()
check(p[2] == 2 and p[3] == 2 and p[4] == 636 and p[5] == 356, "at 2.4 (the slider gives fractions): 2, the border then touching the screen's edges")
settings["potion_cellar.screen_pad"] = nil; step(3)
p = panel()
check(p[2] == 10 and p[3] == 10 and p[4] == 620 and p[5] == 340, "unset again: 10 in from each edge")

-- Fixed ---------------------------------------------------------------------------------------------
-- Its title bar, with no arrow and no button for the options: the title, then the pages'
-- names on its line (all on one line on the game's screen), and the count at its right end.
p = panel()
local W = PC.widgets
local title, view = drawn("text", "POTION CELLAR"), drawn("button", "(x) Browse Collection")
local count
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:match("^%d+ Items Displayed$") then count = w end end
local bar, buttons
for _, w in ipairs(gui_log) do
  if w[1] == "image" and w[6] == W.ID.TITLE_BAR then bar = w end
  if w[1] == "image" and (w[6] == W.ID.ARROW or w[6] == W.ID.OPTIONS) then buttons = w end
end
check(bar and not buttons and title[3] == p[2] + 3 and title[4] + W.TEXT_TOP == p[3] - 1 + 4, "its title bar, its title in it, and no buttons on it")
check(view[4] == title[4] and drawn("button", "( ) Manage Items")[4] == title[4], "the pages' names on the title's line")
-- (the stand-in's letters are 5 wide; the right end is 3 inside the area)
check(count and count[4] == title[4] and count[3] + 5 * #count[2] == p[2] + p[4] - 3, "the count on it too, at its right end: " .. tostring(count and count[3]))
check(not PC.panel_collapsed() and PC.show_options() and drawn("text", "Filter By Name...") and drawn("button", "[x] Liquid"),
  "not collapsed, its filter box and boxes shown")
-- (a place, a size, collapsing or hidden options kept in the settings by an earlier version
-- of the mod: none is read)
for id, value in pairs({ panel_pos = "40,80", panel_width = "300", panel_height = "200", panel_collapsed = true, show_options = false }) do settings["potion_cellar." .. id] = value end
step(3)
local q = panel()
check(q[2] == p[2] and q[3] == p[3] and q[4] == p[4] and q[5] == p[5] and drawn("text", "Filter By Name..."), "a place and size kept from before: the panel as it is")
for _, id in ipairs({ "panel_pos", "panel_width", "panel_height", "panel_collapsed", "show_options" }) do settings["potion_cellar." .. id] = nil end
for _, id in ipairs({ "panel_pos", "panel_width", "panel_height", "panel_collapsed", "show_options", "reset_panel" }) do
  check(not menu:find('id = "' .. id .. '"', 1, true), "settings.lua has no " .. id)
end
io.write("\nall checks passed\n")
