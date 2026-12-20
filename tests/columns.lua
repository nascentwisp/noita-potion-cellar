-- The list in columns: as many as the panel's width has room for, each with the names 110 wide
-- or wider (the panel's usual width has two). The substances are read across a line and
-- then across the next (chosen in play: read down the columns, a list that scrolls up and
-- down had to be scrolled to its end and back for each column). A name is cut to its column; and when the number of columns
-- changes, the list stays at the substance that was at its top left.
dofile("tests/support/stubs.lua")
-- (sixty liquids, m01 to m60, each with its own name; the second one's is long)
function CellFactory_GetAllLiquids() local o = {}; for i = 1, 60 do o[i] = string.format("m%02d", i) end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) return tonumber(id:sub(2)) end
function CellFactory_GetUIName(n) return string.format("Liquid %02d", n) .. (n == 2 and " with a very long name" or "") end
function GameTextGetTranslatedOrNot(s) return s end
-- (Show Misc Items unticked: the empty containers' lines, which it also lists, are
-- tests/flask_lines.lua's)
settings["potion_cellar.show_misc"] = false
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
local function liquid(n) return drawn("text", string.format("Liquid %02d", n)) end
-- the second one, whose name may be cut
local function second() for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Liquid 02") then return w end end end
-- (the panel's usual place is said by its right end, so its left end, and the first column's
-- names with it, x1, move as it is made wider)
local x1
local function left() for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Liquid %d") then x1 = math.min(x1 or w[3], w[3]) end end end
-- (and the list's top, y1, moves with the lines the pages' names take above it at that width:
-- it stays as far under the filter box, the last of the options, as it was)
local y1, under_box
local function box_y() for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == "Filter By Name..." then return w[4] end end end
local function wide(w) PC.panel_parts.usual.w = w; step(3); x1 = nil; left(); y1 = box_y() + under_box end
local FLASK = "data/ui_gfx/items/potion.png"
local function flasks() local n = 0; for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == FLASK and w[6] >= 3000 then n = n + 1 end end; return n end

-- (a panel 40 shorter than the tests' usual one, for six lines in view at the usual width: the
-- Browse Collection page has nothing of its own above the boxes)
PC.panel_parts.usual.h = 227
tap(KEY_CELLAR)
step(2)
local p = panel()
left()
y1 = liquid(1)[4]
under_box = y1 - box_y()
check(liquid(1)[3] == x1, "the first substance is at the list's left")
check(second()[3] == x1 + 134 and second()[4] == y1 and liquid(3)[3] == x1 and liquid(3)[4] == y1 + 20 and flasks() == 12,
  "the usual width: two columns, six lines of them in view")

-- One column takes a picture's column (16 and 4) and names 110 wide: 130. Two of them, and 4
-- between them, are 264; the panel has 3 more at each side: 270.
wide(269)
check(second()[3] == x1 and second()[4] == y1 + 20 and flasks() == 6, "a panel one short of two columns' room: one column")
-- (the names' room there is 263 less the picture's column, 20: 243, the long name 155)
check(second()[2] == "Liquid 02 With A Very Long Name", "in which the long name fits whole")
wide(270)
p = panel()
check(second()[4] == y1 and second()[3] == x1 + 134, "room for two columns: the second substance is beside the first, a column and the padding further right")
check(liquid(3)[3] == x1 and liquid(3)[4] == y1 + 20 and liquid(4)[3] == x1 + 134 and liquid(4)[4] == y1 + 20, "the third and fourth are the next line: read across, then down")
check(liquid(12) and not liquid(13) and flasks() == 12, "six lines of two in view")
check(p[4] == 276, "thirty lines don't fit: the panel is wider by the scroll bar's gutter: " .. p[4])
-- (the name's room in a column 130 wide is 110 less its number's 10 and the padding: 19 of the
-- stand-in's letters, two of them the dots)
check(second()[2] == "Liquid 02 With A ..", "a name too long for its column is cut to it: " .. second()[2])
local icon2
for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == FLASK and w[4] == y1 + 2 - 5 and w[3] > x1 then icon2 = w end end   -- (the second column's first picture)
check(icon2 and icon2[3] == x1 - 20 + 134, "each column has its pictures left of its names")

-- wider than two columns need: they share the width alike
wide(300)
check(liquid(4)[3] == x1 + 149 and second()[2] == "Liquid 02 With A Ver..", "a wider panel, not yet three columns' room: two wider columns, with more of the long name")
-- (the part above the list is two lines shorter in a panel this wide, where the pages' names
-- take two lines with the count, not four: the panel is that much shorter here, for six lines
-- in view as before)
PC.panel_parts.usual.h = 197
wide(404)
PC.panel_parts.usual.h = 227
check(liquid(3)[4] == y1 and liquid(3)[3] == x1 + 268 and liquid(4)[3] == x1 and liquid(4)[4] == y1 + 20 and flasks() == 18,
  "room for three columns: three to a line")

-- a last line that isn't full, and a list that fits
wide(270)
PC.set_filter("liquid 0"); step(2)
check(flasks() == 9 and liquid(9)[3] == x1 and liquid(9)[4] == y1 + 80 and liquid(8)[3] == x1 + 134 and liquid(8)[4] == y1 + 60 and not liquid(10),
  "nine left by the filter box, in two columns: five lines, the last with one")
check(panel()[4] == 270, "they all fit: no scroll bar's gutter")
PC.set_filter("liquid 01"); step(2)
check(flasks() == 1 and liquid(1)[4] == y1 and liquid(1)[3] == x1, "one left: at the list's top left")
PC.set_filter(""); step(2)

-- The number of columns changing while the list is scrolled: it stays at the substance that
-- was at its top left (the line that one is in now is the top one).
wide(151)
local mx, my = panel()[2] + 30, y1 + 30
mouse_at_ui(mx, my); mouse_point = { mx, my }; step()
mouse_down = true; step(); mouse_down = false; step()
check(PC.ui.panel_focus == true, "a press on the panel: it has focus")
local inv2 = EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")
comps[inv2].f.mActiveItem = WAND
step()
for _ = 1, 20 do wheel = 1; step(); wheel = 0; step() end
step(20)
check(liquid(21)[4] == y1 and not liquid(20), "one column, scrolled twenty lines: the twenty-first substance is at the top")
wide(270)
check(liquid(21)[4] == y1 and liquid(21)[3] == x1 and liquid(22)[4] == y1 and not liquid(20) and liquid(32) and not liquid(33),
  "made two columns wide: the twenty-first is still at the top left, at once")
wide(151)
check(liquid(21)[4] == y1 and not liquid(20), "and one column again: still there")
wide(270)
wheel = 1; step(); wheel = 0; step(12)
check(liquid(23)[4] == y1 and liquid(23)[3] == x1, "two columns, a notch of the wheel: a line of two further")
PC.panel_parts.usual.h = 197
wide(404)
check(liquid(22)[4] == y1 and liquid(22)[3] == x1 and liquid(23)[4] == y1 and liquid(24)[4] == y1 and not liquid(21),
  "made three columns wide: the line the twenty-third is in now is the top one")

-- The mod setting "Column Width" (asked for in play): the least width of a column, its
-- picture and names. The list has as many columns as fit at that width, and they share the
-- list's width as before. Not set, a column is 130 wide. The list here is 398 wide, the
-- padding 4.
-- (how many names the list's top line has; in a narrow column a name is cut short)
local function columns()
  local top, n = math.huge, 0
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Liq") then top = math.min(top, w[4]) end end
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Liq") and w[4] == top then n = n + 1 end end
  return n
end
local function column_width(v) settings["potion_cellar.column_width"] = v; step(3); x1 = nil; left() end
check(columns() == 3, "(not set: three columns of 130)")
column_width(97)
check(columns() == 3, "97: three columns still (four would need 400)")
column_width(96)
local top = math.huge
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Liquid %d") then top = math.min(top, w[4]) end end
local xs = {}
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Liquid %d") and w[4] == top then xs[#xs + 1] = w[3] end end
table.sort(xs)
check(columns() == 4 and xs[2] - xs[1] == 100 and xs[4] - xs[1] == 300, "96: four columns, each 96 wide with the padding between them")
column_width(197)
check(columns() == 2, "197: two columns")
column_width(199)
check(columns() == 1, "199: one")
column_width(96.4)
check(columns() == 4, "a fraction, as the menu's slider gives: the nearest whole number")
column_width(10)
check(columns() == 5, "less than the least, 70: as 70, five columns")
column_width(1000)
check(columns() == 1, "more than the most, 320: one column")
column_width("")
check(columns() == 3, "nothing in the setting: the usual three")
column_width(nil)
-- (the settings menu: the game gives a setting its value there, so it has the usual width
-- too: 130, set in play, where the usual panel then has four columns and the names of the
-- gases, liquids and solids are whole)
local menu = io.open("settings.lua", "rb"):read("*a")
local entry = menu:match('id = "column_width",(.-)\n\t},')
check(entry and entry:match("value_default = (%d+),") == "130" and entry:match("value_min = (%d+),") == "70" and entry:match("value_max = (%d+),") == "320",
  "settings.lua has the setting: 130 to begin with, from 70 to 320")
check(PC.list.COLUMN_USUAL == 130, "and the list has the same for a setting that holds no number: " .. tostring(PC.list.COLUMN_USUAL))
check(PC.list.measure == nil and PC.list.COLUMN_TEXT_W == nil, "a column is no longer measured by a name")
check(menu:find('id = "panel_pad"', 1, true) < menu:find('id = "column_width"', 1, true) and menu:find('id = "column_width"', 1, true) < menu:find('id = "keep_log"', 1, true),
  "under Panel Padding, above Keep A Log")
io.write("\nall checks passed\n")
