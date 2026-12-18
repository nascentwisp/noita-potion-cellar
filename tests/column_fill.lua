-- How the columns fill when the list is short (seen in play, with the filter box leaving a
-- few lines: they were spread over the columns' tops, so the list read as filled across
-- though it is read down, and the last column could be empty with the others half full). A
-- column is filled down to the list's bottom before the next one begins; only when the lines
-- don't all fit are the columns as long as each other, and the list scrolls.
dofile("tests/support/stubs.lua")
-- (sixty liquids, m01 to m60, each with its own name)
function CellFactory_GetAllLiquids() local o = {}; for i = 1, 60 do o[i] = string.format("m%02d", i) end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) return tonumber(id:sub(2)) end
function CellFactory_GetUIName(n) return string.format("Liquid %02d", n) end
function GameTextGetTranslatedOrNot(s) return s end
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
local function liquid(n) for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == string.format("Liquid %02d", n) then return w end end end
-- where a liquid's name is: its column (1 or 2) and its line in it (from 1), or nil when it isn't drawn
local x1, y1
local function at(n)
  local w = liquid(n)
  if not w then return nil end
  return (w[3] - x1) / 134 + 1, (w[4] - y1) / 20 + 1
end
local function is_at(n, column, line) local c, l = at(n); return c == column and l == line end

tap(KEY_CELLAR)
step(2)
x1, y1 = liquid(1)[3], liquid(1)[4]
-- (the tests' panel: two columns, six lines in view)
check(is_at(1, 1, 1) and is_at(6, 1, 6) and is_at(31, 2, 1) and not liquid(7) and panel()[4] == 276,
  "sixty lines, more than the twelve that fit: the columns are as long as each other, thirty each, and the list scrolls")

-- six lines left: one column's worth
PC.set_filter("9"); step(3)
check(is_at(9, 1, 1) and is_at(19, 1, 2) and is_at(29, 1, 3) and is_at(39, 1, 4) and is_at(49, 1, 5) and is_at(59, 1, 6),
  "six left, and six fit in a column: all in the first column, none beside the first")
check(panel()[4] == 270, "and the list doesn't scroll: " .. panel()[4])

-- nine: the first column full, the rest in the second
PC.set_filter("liquid 0"); step(3)
check(is_at(1, 1, 1) and is_at(6, 1, 6) and is_at(7, 2, 1) and is_at(9, 2, 3),
  "nine left: the first column is filled to the list's bottom, the other three begin the second")
check(panel()[4] == 270, "and the list doesn't scroll")

-- one
PC.set_filter("liquid 42"); step(3)
check(is_at(42, 1, 1), "one left: at the first column's top")

-- fifteen: more than fit
PC.set_filter("3"); step(3)
-- (03, 13, 23, 30 to 39, 43, 53: eight lines, eight in the first column and seven in the second)
check(is_at(3, 1, 1) and is_at(13, 1, 2) and is_at(32, 1, 6) and not liquid(33) and is_at(35, 2, 1) and is_at(36, 2, 2) and is_at(39, 2, 5) and panel()[4] == 276,
  "fifteen left, three more than fit: the columns are as long as each other again, eight and seven, and the list scrolls")

-- the filter emptied: as at first
PC.set_filter(""); step(3)
check(is_at(1, 1, 1) and is_at(31, 2, 1) and panel()[4] == 276, "the filter emptied: thirty lines of two again")

-- a taller panel fits more in a column
PC.set_filter("liquid 0")
settings["potion_cellar.panel_height"] = "332"; step(3)
check(is_at(1, 1, 1) and is_at(9, 1, 9) and not liquid(10), "a panel three lines taller: the nine fit in the first column")
io.write("\nall checks passed\n")
