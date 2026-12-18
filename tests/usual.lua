-- How the panel is until the player changes it (chosen in play): over the screen, its border
-- the same way from the screen's left, right and bottom edges and its top under what the game
-- has at the top of the screen; of the Store Items page's boxes the gases and the liquids are
-- listed (the gases since asked for in play), with the ones there is none of, variants merged.
-- The panel is fixed (asked for in play): no title bar, its title above it as the inventory's
-- WANDS and ITEMS are, not moved, resized or collapsed, and its filter box and boxes always
-- shown. The other tests run in a small panel of their own with every box ticked (the
-- stand-in's load_mod).
dofile("tests/support/stubs.lua")
load_mod(true)
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end

-- The boxes ---------------------------------------------------------------------------------------
local USUAL = { show_gases = true, show_liquids = true, show_solids = false, show_misc = false, show_unowned = true, merge_display = true }
local none_set, as_usual = true, true
for id, on in pairs(USUAL) do
  if settings["potion_cellar." .. id] ~= nil then none_set = false end
  if PC.box(id) ~= on then as_usual = false end
end
check(none_set and as_usual, "no setting set: the gases and the liquids are listed, the powders and misc items not; the ones there is none of too, variants merged")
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
check(drawn("button", "[x] Gases") and drawn("button", "[x] Liquids") and drawn("button", "[ ] Powders") and drawn("button", "[ ] Misc")
  and drawn("button", "[x] Show Unowned") and drawn("button", "[x] Merge Functionally Identical Items"), "the boxes are drawn so")
check(drawn("text", "Water") and drawn("text", "Oil") and drawn("text", "Healium") and not drawn("text", "Sand"), "and the list has the gases and the liquids, no powder")

-- Its place and size ------------------------------------------------------------------------------
-- (the border is 2 outside the panel's area; the screen here is the game's 640 x 360)
local p = panel()
check(p[2] - 2 == 10 and 640 - (p[2] + p[4] + 2) == 10 and 360 - (p[3] + p[5] + 2) == 10,
  "its border is 10 from the screen's left, right and bottom edges: the area " .. p[2] .. "," .. p[3] .. ", " .. p[4] .. " x " .. p[5])
-- (the height it was given in play, so that the last line in view is whole there)
check(p[5] == 279, "on the game's screen it is 279 tall: " .. p[5])
check(p[3] == 69, "its top is at 69, under the game's own lines at the top of the screen")
-- (the list in it is 610 wide, 604 beside a scroll bar: four columns at the usual column
-- width, set in play)
check(PC.list.rows(1, p[4] - 6).cols == 4 and PC.list.rows(1, p[4] - 6 - PC.list_view.gutter()).cols == 4, "its list has four columns, with a scroll bar too")
-- a list that scrolls: the scroll bar's gutter is inside that
PC.set_box("show_solids", true); PC.set_box("show_misc", true); PC.set_box("merge_display", false)
PC.panel_parts.usual.h = 150
step(3)
local scrolled = panel()
check(PC.list_view.gutter() > 0 and 640 - (scrolled[2] + scrolled[4] + 2) == 10 and scrolled[2] == p[2], "with a list that scrolls its right end is the same: the scroll bar is inside it")
PC.panel_parts.usual.h = nil
PC.set_box("show_solids", false); PC.set_box("show_misc", false); PC.set_box("merge_display", true)
step(3)
-- another screen (the game's interface is wider on a wider screen, and can be taller)
screen_ui = { 960, 405 }
step(3)
p = panel()
check(p[2] - 2 == 10 and 960 - (p[2] + p[4] + 2) == 10 and 405 - (p[3] + p[5] + 2) == 10 and p[3] == 69, "on a screen 960 x 405: the same borders, the same top: " .. p[4] .. " x " .. p[5])
screen_ui = { 640, 360 }
step(3)

-- Fixed ---------------------------------------------------------------------------------------------
-- Its title above it, where the inventory has WANDS and ITEMS above their boxes: its letters
-- 4 right of the border's outer edge and their foot 2 above it (measured in a screenshot), in
-- the grey of the panel's labels; at the usual top, 59 to 65, under the money's line (which
-- ends at 50 on the game's screen).
p = panel()
local W = PC.widgets
local title = drawn("text", "POTION CELLAR")
local ink_top = title[4] + W.TEXT_TOP
check(title[3] == p[2] - 2 + 4 and ink_top + W.TEXT_INK == p[3] - 2 - 2 and title.color[1] == W.LABEL[1], "its title above it, as the inventory's headings are: " .. title[3] .. "," .. ink_top)
check(ink_top == 59 and ink_top > 50, "its letters at 59 to 65, under the money's line")
local bar
for _, w in ipairs(gui_log) do if w[1] == "image" and (w[6] == W.ID.TITLE_BAR or w[6] == W.ID.TITLE_LINE or w[6] == W.ID.ARROW or w[6] == W.ID.OPTIONS) then bar = w end end
check(not bar and not PC.panel_collapsed() and PC.show_options() and drawn("text", "Filter By Name...") and drawn("button", "[x] Liquids"),
  "no title bar; not collapsed, its filter box and boxes shown")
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
