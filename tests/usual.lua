-- How the panel is until the player changes it (chosen in play): over the screen, its border
-- the same way from the screen's left, right and bottom edges and its top under what the game
-- has at the top of the screen; of the Store Items page's boxes the gases and the liquids are
-- listed (the gases since asked for in play), with the ones there is none of, variants merged. Showing the panel's options leaves it as
-- tall: the list is shorter by them (asked for in play). The other tests run in a small panel
-- of their own with every box ticked (the stand-in's load_mod).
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
check(drawn("button", "[x] Gases") and drawn("button", "[x] Liquids") and drawn("button", "[ ] Powders") and drawn("button", "[ ] Misc Items")
  and drawn("button", "[x] Show Unowned") and drawn("button", "[x] Merge Functionally Identical Items"), "the boxes are drawn so")
check(drawn("text", "Water") and drawn("text", "Oil") and drawn("text", "Healium") and not drawn("text", "Sand"), "and the list has the gases and the liquids, no powder")

-- Its place and size ------------------------------------------------------------------------------
-- (the border is 2 outside the panel's area; the screen here is the game's 640 x 360)
local p = panel()
check(settings["potion_cellar.panel_pos"] == nil and settings["potion_cellar.panel_width"] == nil and settings["potion_cellar.panel_height"] == nil, "(the panel was not moved or resized)")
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
settings["potion_cellar.panel_height"] = "170"
step(3)
local scrolled = panel()
check(PC.list_view.gutter() > 0 and 640 - (scrolled[2] + scrolled[4] + 2) == 10 and scrolled[2] == p[2], "with a list that scrolls its right end is the same: the scroll bar is inside it")
settings["potion_cellar.panel_height"] = nil
PC.set_box("show_solids", false); PC.set_box("show_misc", false); PC.set_box("merge_display", true)
step(3)
-- another screen (the game's interface is wider on a wider screen, and can be taller)
screen_ui = { 960, 405 }
step(3)
p = panel()
check(p[2] - 2 == 10 and 960 - (p[2] + p[4] + 2) == 10 and 405 - (p[3] + p[5] + 2) == 10 and p[3] == 69, "on a screen 960 x 405: the same borders, the same top: " .. p[4] .. " x " .. p[5])
screen_ui = { 640, 360 }
step(3)

-- The options -------------------------------------------------------------------------------------
p = panel()
local water_y = drawn("text", "Water")[4]
local filter_y = drawn("text", "Filter By Name...")[4]
-- (shown until the player hides them: chosen in play)
check(settings["potion_cellar.show_options"] == nil and PC.show_options() == true and drawn("button", "[x] Liquids") ~= nil
  and menu:match('id = "show_options",.-value_default = (%a+),') == "true",
  "no setting set: the panel's options are shown, and settings.lua begins the setting ticked")
PC.set_show_options(PLAYER, false); step(3)
local hidden = panel()
check(not drawn("text", "Filter By Name...") and not drawn("button", "[x] Liquids"), "(the options hidden)")
check(hidden[5] == p[5] and hidden[3] == p[3], "the options hidden: the panel is as tall as with them, and where it was")
check(drawn("text", "Water")[4] >= filter_y and drawn("text", "Water")[4] <= water_y - 20, "the list begins higher, by the room they had: its first line at " .. drawn("text", "Water")[4] .. " for " .. water_y)
PC.set_show_options(PLAYER, true); step(3)
check(panel()[5] == p[5] and drawn("text", "Water")[4] == water_y, "shown again: the panel as tall, the list under them as before")
-- (and a height the player chose is the panel's with the options shown and hidden)
settings["potion_cellar.panel_height"] = "240"; step(3)
local set_h = panel()[5]
PC.set_show_options(PLAYER, false); step(3)
check(set_h == 240 and panel()[5] == 240, "a height that was chosen is the panel's either way")
io.write("\nall checks passed\n")
