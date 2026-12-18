-- The list in columns: as many as the panel's width has room for, each with the names 110 wide
-- or wider (the panel's usual width has two). The substances are read down a column and then
-- down the next (asked for in play; it was across, then down): the columns are as long as
-- each other but the last while the list scrolls, and filled down one after the other
-- while it all fits (tests/column_fill.lua). A name is cut to its column; and when the number of columns
-- changes, the list stays at the substance that was at its top left.
dofile("tests/support/stubs.lua")
-- (sixty liquids, m01 to m60, each with its own name; the second one's is long)
function CellFactory_GetAllLiquids() local o = {}; for i = 1, 60 do o[i] = string.format("m%02d", i) end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) return tonumber(id:sub(2)) end
function CellFactory_GetUIName(n) return string.format("Liquid %02d", n) .. (n == 2 and " with a very long name" or "") end
function GameTextGetTranslatedOrNot(s) return s end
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
-- it stays as far under the last box as it was)
local y1, under_box
local function box_y() for _, w in ipairs(gui_log) do if (w[1] == "text" or w[1] == "button") and w[2]:find("Merge Variants", 1, true) then return w[4] end end end
local function wide(w) settings["potion_cellar.panel_width"] = tostring(w); step(3); x1 = nil; left(); y1 = box_y() + under_box end
local FLASK = "data/ui_gfx/items/potion.png"
local function flasks() local n = 0; for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == FLASK and w[6] >= 3000 then n = n + 1 end end; return n end

tap(KEY_CELLAR)
step(2)
local p = panel()
left()
y1 = liquid(1)[4]
under_box = y1 - box_y()
check(liquid(1)[3] == x1, "the first substance is at the list's left")
-- (sixty substances in two columns: thirty lines, the thirty-first substance at the second column's top)
check(second()[3] == x1 and second()[4] == y1 + 20 and liquid(31)[3] == x1 + 134 and liquid(31)[4] == y1 and flasks() == 12,
  "the usual width: two columns, six lines of them in view, the second substance under the first")

-- One column takes a picture's column (16 and 4) and names 110 wide: 130. Two of them, and 4
-- between them, are 264; the panel has 3 more at each side: 270.
wide(269)
check(second()[3] == x1 and second()[4] == y1 + 20 and flasks() == 6 and not liquid(31), "a panel one short of two columns' room: one column")
-- (the names' room there is 263 less the picture's column, 20: 243, the long name 155)
check(second()[2] == "Liquid 02 With A Very Long Name", "in which the long name fits whole")
wide(270)
p = panel()
check(liquid(31)[4] == y1 and liquid(31)[3] == x1 + 134, "room for two columns: the second column begins beside the first substance, a column and the padding further right")
check(second()[3] == x1 and second()[4] == y1 + 20 and liquid(32)[3] == x1 + 134 and liquid(32)[4] == y1 + 20, "read down a column, then down the next: the second substance is under the first")
check(liquid(6) and liquid(36) and not liquid(7) and not liquid(37) and flasks() == 12, "six lines of two in view")
check(p[4] == 276, "thirty lines don't fit: the panel is wider by the scroll bar's gutter: " .. p[4])
-- (the name's room in a column 130 wide is 110 less its number's 10 and the padding: 19 of the
-- stand-in's letters, two of them the dots)
check(second()[2] == "Liquid 02 With A ..", "a name too long for its column is cut to it: " .. second()[2])
local icon2
for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == FLASK and w[4] == y1 + 2 - 5 and w[3] > x1 then icon2 = w end end
check(icon2 and icon2[3] == x1 - 20 + 134, "each column has its pictures left of its names")

-- wider than two columns need: they share the width alike
wide(300)
check(liquid(31)[3] == x1 + 149 and second()[2] == "Liquid 02 With A Ver..", "a wider panel, not yet three columns' room: two wider columns, with more of the long name")
-- (the part above the list is a line shorter in a panel this wide, where the containers are
-- on one line: the pages' names too: the panel is that much shorter here, for six lines in view as before)
settings["potion_cellar.panel_height"] = "232"
wide(404)
settings["potion_cellar.panel_height"] = "272"
check(liquid(21)[4] == y1 and liquid(21)[3] == x1 + 134 and liquid(41)[4] == y1 and liquid(41)[3] == x1 + 268 and second()[3] == x1 and second()[4] == y1 + 20 and flasks() == 18,
  "room for three columns: twenty lines, each column beginning where the one before ends")

-- columns that aren't as long as each other, and a list that fits
wide(270)
PC.set_filter("liquid 0"); step(2)
-- (six lines fit: the first column is filled down before the second begins: tests/column_fill.lua)
check(flasks() == 9 and liquid(6)[3] == x1 and liquid(6)[4] == y1 + 100 and liquid(7)[3] == x1 + 134 and liquid(7)[4] == y1 and liquid(9)[4] == y1 + 40 and not liquid(10),
  "nine left by the filter box, in two columns: six in the first, three in the second")
check(panel()[4] == 270, "they all fit: no scroll bar's gutter")
PC.set_filter("liquid 01"); step(2)
check(flasks() == 1 and liquid(1)[4] == y1, "one left: the first column's one line")
PC.set_filter(""); step(2)

-- The number of columns changing while the list is scrolled: it stays at the substance that
-- was at its top left (that one is in the first column's same line whatever their number).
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
check(liquid(21)[4] == y1 and liquid(21)[3] == x1 and liquid(51)[4] == y1 and liquid(51)[3] == x1 + 134 and not liquid(20) and liquid(26) and not liquid(27),
  "made two columns wide: the twenty-first is still at the top left, at once, the second column's twenty-first line beside it")
wide(151)
check(liquid(21)[4] == y1 and not liquid(20), "and one column again: still there")
wide(270)
wheel = 1; step(); wheel = 0; step(12)
check(liquid(22)[4] == y1 and liquid(22)[3] == x1, "two columns, a notch of the wheel: a line further")
-- (three columns have twenty lines, six in view: the list can't be scrolled past its fifteenth)
settings["potion_cellar.panel_height"] = "232"
wide(404); step(20)
check(liquid(15)[4] == y1 and liquid(15)[3] == x1 and liquid(20) and liquid(60) and not liquid(14),
  "made three columns wide, the list now shorter than it was scrolled: it is at its end")
io.write("\nall checks passed\n")
