-- The Store Items page's list is numbered (asked for in play): each line has, just left of its
-- picture, its place among the lines listed now, from 1, read as the list is (down a column,
-- then down the next), with a dot after it. The numbers are counted anew whenever the list is another: with the filter box's
-- text, with a box, with what the cellar holds. They have a column of their own, as wide as the
-- last number, their right ends in one line. The other pages' lists have none.
dofile("tests/support/stubs.lua")
-- (sixty liquids, m01 to m60, each with its own name)
function CellFactory_GetAllLiquids() local o = {}; for i = 1, 60 do o[i] = string.format("m%02d", i) end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) return tonumber(id:sub(2)) end
function CellFactory_GetUIName(n) return string.format("Liquid %02d", n) end
function CellFactory_GetName(n) return string.format("m%02d", n) end
function GameTextGetTranslatedOrNot(s) return s end
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
local function liquid(n) return drawn("text", string.format("Liquid %02d", n)) end
-- the list's numbers, as the list is read (down a column, then the next): grey texts of
-- digits and a dot (the counts of empty flasks and pouches above the list are white)
local function numbers()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:match("^%d+%.$") and w.color and w.color[1] == 0.6 then t[#t + 1] = w end end
  -- (a column's numbers end in one line: by where they end, then down)
  table.sort(t, function(a, b)
    local ea, eb = a[3] + 5 * #a[2], b[3] + 5 * #b[2]
    if ea ~= eb then return ea < eb end
    return a[4] < b[4]
  end)
  return t
end
local function read(t) local s = {}; for i, w in ipairs(t) do s[i] = w[2]:sub(1, -2) end; return table.concat(s, " ") end
-- the number on a liquid's line: the one at its name's height, nearest left of the name
local function number_of(n)
  local name, best = liquid(n), nil
  for _, w in ipairs(numbers()) do
    if name and w[4] == name[4] and w[3] < name[3] and (not best or w[3] > best[3]) then best = w end
  end
  return best
end
-- (the stand-in's letters and digits are 5 wide; a line's picture is 16 and the padding, 4,
-- left of its name, and the number's right end the padding left of the picture)
local function right_end(w) return w[3] + 5 * #w[2] end

globals["potion_cellar_amounts"] = "m03=500;m12=1000"
tap(KEY_CELLAR)
step(2)

-- The usual width has two columns of thirty lines, six lines of them in view.
check(read(numbers()) == "1 2 3 4 5 6 31 32 33 34 35 36", "the lines in view are numbered from 1, down a column and then down the next: " .. read(numbers()))
local all_beside = true
for _, n in ipairs({ 1, 2, 3, 4, 5, 6, 31, 32, 33, 34, 35, 36 }) do
  local num = number_of(n)
  if not (num and num[2] == n .. "." and right_end(num) == liquid(n)[3] - 20 - 4) then all_beside = false end
end
check(all_beside, "each line's number is its place in the list, its right end the padding left of its picture")
check(number_of(3)[2] == "3." and liquid(3).color[1] == 1, "a line there is some of is numbered as the others are")
-- (sixty lines: the numbers' column is two digits, the dot and the padding, 19, at the list's
-- left, which is 3 inside the panel's)
check(liquid(1)[3] == panel()[2] + 3 + 19 + 20, "the numbers' column is as wide as the list's last number, left of the pictures")

-- The filter box's text: the lines it leaves are numbered from 1.
PC.set_filter("liquid 1"); step(2)
check(read(numbers()) == "1 2 3 4 5 6 7 8 9 10" and number_of(10)[2] == "1." and number_of(19)[2] == "10.", "filtered: the ten lines left are numbered anew, 1 to 10: " .. read(numbers()))
check(right_end(number_of(18)) == right_end(number_of(19)) and number_of(18)[3] == number_of(19)[3] + 5, "a column's numbers end in one line, whatever their length")
PC.set_filter("liquid 2"); step(2)
check(read(numbers()) == "1 2 3 4 5 6 7 8 9 10" and number_of(20)[2] == "1.", "another text: anew again")
PC.set_filter("liquid 05"); step(2)
check(read(numbers()) == "1" and number_of(5)[2] == "1." and liquid(5)[3] == panel()[2] + 3 + 14 + 20, "one line left: it is 1, and the numbers' column one digit and the dot wide")
PC.set_filter(""); step(2)

-- A box: the lines it leaves are numbered from 1.
PC.set_box("show_unowned", false); step(2)
check(read(numbers()) == "1 2" and number_of(3)[2] == "1." and number_of(12)[2] == "2.", "Show Unowned unticked: the two there is some of are 1 and 2")
-- What the cellar holds changing: the same.
PC.amounts.m07 = 300; step(2)
check(read(numbers()) == "1 2 3" and number_of(3)[2] == "1." and number_of(7)[2] == "2." and number_of(12)[2] == "3.", "something more in the cellar: its line takes its place and the ones after it count on")

-- The other pages have no numbers, and their pictures are at the list's left.
PC.set_page("mix_flask"); step(3)
check(liquid(3) and liquid(7) and liquid(12) and #numbers() == 0, "the Mix Potions page: the same lines, no numbers")
check(liquid(3)[3] == panel()[2] + 3 + 20, "and no column for them")
PC.set_page("retrieve"); step(3)
check(#numbers() == 0, "the Retrieve page: none")
PC.set_page("store"); step(3)
check(read(numbers()) == "1 2 3", "the Store Items page again: numbered")
io.write("\nall checks passed\n")
