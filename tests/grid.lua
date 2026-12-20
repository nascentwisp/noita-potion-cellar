-- The list has a grid (asked for in play: lines that mark its rows and columns): a faint line one wide, in the tan of the panel's border, in the space between each
-- two rows and between each two columns, behind the list's pictures and text. The rows' lines
-- are as long as the list's lines are wide; the columns' go from the list's top to its end,
-- or to its bottom edge when it goes on past it. Every page's list has it (asked for in play).
dofile("tests/support/stubs.lua")
-- (sixty liquids, m01 to m60, each with its own name)
function CellFactory_GetAllLiquids() local o = {}; for i = 1, 60 do o[i] = string.format("m%02d", i) end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) return tonumber(id:sub(2)) end
function CellFactory_GetUIName(n) return string.format("Liquid %02d", n) end
function CellFactory_GetName(n) return string.format("m%02d", n) end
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
-- a line's picture: the flask's outline on the name's line (the name is 5 under the
-- picture's top and 2 above its own place, the picture its 16 and the padding left of it)
local function picture(n, pad)
  local name, left_of = liquid(n), 16 + (pad or 4)
  for _, w in ipairs(gui_log) do
    if name and w[1] == "image" and w[2]:find("flask_outline", 1, true) and w[3] == name[3] - left_of and w[4] == name[4] + 2 - 5 then return w end
  end
end
-- the grid's lines, as rectangles { x, y, w, h, widget }: the white picture (20 x 20 in the
-- stand-in) scaled; the columns' have IDs from 7901, the rows' from 8001
local function lines(from, to)
  local t = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[2] == "data/debug/whitebox.png" and w[6] > from and w[6] < to then
      t[#t + 1] = { x = w[3], y = w[4], w = math.floor(w.sx * 20 + 0.5), h = math.floor(w.sy * 20 + 0.5), widget = w }
    end
  end
  return t
end
local function columns() return lines(7900, 8000) end
local function rows() return lines(8000, 9000) end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end
local function wide(w) PC.panel_parts.usual.w = w; step(3) end

globals["potion_cellar_amounts"] = "m03=500;m12=1000"
-- (a panel 50 shorter than the tests' usual one, for six lines in view: the Browse Collection page
-- has nothing of its own above the boxes, and the title bar's count is on its pages' second
-- line)
PC.panel_parts.usual.h = 217
tap(KEY_CELLAR)
step(2)

-- The usual width has two columns, 130 wide each and the padding, 4, between them; six lines
-- of them in view, 20 from one to the next, the first the padding under the list's top.
local left = panel()[2] + 3
local top = picture(1)[4] - 4
local c, r = columns(), rows()
check(#c == 1 and c[1].x == left + 130 + 1 and c[1].w == 1, "two columns: one line between them, one wide, in the space between the two: " .. #c)
check(c[1].y == top and c[1].h == 6 * 20 + 4, "from the list's top to its bottom edge, the list going on past it: " .. c[1].h)
check(#r == 6, "a line under each row in view: " .. #r)
local all_under = true
for i, l in ipairs(r) do
  if not (l.x == left and l.w == 264 and l.h == 1 and l.y == top + 4 + (i - 1) * 20 + 16 + 1) then all_under = false end
end
check(all_under, "each as long as the list's lines are wide, one wide, in the space under its row's pictures")
check(hex(c[1].widget.color) == "948064" and hex(r[1].widget.color) == "948064" and c[1].widget[5] == 0.5 and r[1].widget[5] == 0.5, "in the tan of the panel's border, faint")
local p = picture(1)
check(r[1].widget.z > p.z and c[1].widget.z > p.z and liquid(1).z <= p.z and r[1].widget.z ~= c[1].widget.z, "behind the pictures and the names, the two kinds on a layer each")

-- A list that ends in the panel: no line under its last row, and the columns' line ends with the list.
PC.set_filter("liquid 0"); step(2)
top = picture(1)[4] - 4
c, r = columns(), rows()
check(#r == 4 and r[4].y == top + 4 + 3 * 20 + 16 + 1, "nine lines in five rows: a line under each row but the last: " .. #r)
check(#c == 1 and c[1].y == top and c[1].h == 5 * 20 + 4, "the columns' line goes to the list's end: " .. c[1].h)
PC.set_filter("liquid 05"); step(2)
check(#rows() == 0, "one row: no line under it")
PC.set_filter(""); step(2)

-- As many lines as there are spaces between columns.
-- (taller here: the pages' names and the boxes take more lines in a panel this narrow)
PC.panel_parts.usual.h = 247
wide(151)
check(#columns() == 0 and #rows() == 6, "one column: no line beside it, the rows' lines as before")
PC.panel_parts.usual.h = 217
wide(404)
left = panel()[2] + 3
c = columns()
check(#c == 2 and c[1].x == left + 130 + 1 and c[2].x == left + 2 * 134 - 4 + 1, "three columns: a line in each of the two spaces")
wide(270)

-- Another padding: the lines are in the middle of the space, or one short of it.
settings["potion_cellar.panel_pad"] = "7"; step(3)
top = picture(1, 7)[4] - 7
r = rows()
check(r[1].y == top + 7 + 16 + 3 and r[2].y - r[1].y == 23, "at padding 7 a row's line has 3 above it and 3 below")
settings["potion_cellar.panel_pad"] = "2"; step(3)
top = picture(1, 2)[4] - 2
r = rows()
check(r[1].y == top + 2 + 16 and r[2].y - r[1].y == 18, "at padding 2 it is the first of the two")
settings["potion_cellar.panel_pad"] = "4"; step(3)

-- The other pages have the same grid.
-- (taller than the screen: they have the containers and the Store buttons above their list)
PC.panel_parts.usual.h = 600
PC.set_page("mix"); step(3)
check(liquid(3) and liquid(12) and #columns() == 1 and #rows() == 0, "the Mix Potions page, its two lines side by side: the line between the two columns")
PC.amounts.m07 = 300; step(2)
check(#columns() == 1 and #rows() == 1, "a third line there: a line under the first row too")
PC.set_page("retrieve"); step(3)
check(#columns() == 0 and #rows() == 0, "the Retrieve page, nothing stored: no line to mark")
PC.panel_parts.usual.h = 217
PC.set_page("view"); step(3)
check(#columns() == 1 and #rows() == 6, "the Browse Collection page again: the grid")
io.write("\nall checks passed\n")
