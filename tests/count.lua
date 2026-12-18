-- The count (asked for in play): how many things the list has, "36 Items Displayed", counted
-- anew whenever the page, a box, the filter box's text or what the cellar holds makes the
-- list another. It is at the right end of the pages' names' line (asked for in play: it had
-- a line of its own above the list, which took the list's room): of the first of their
-- lines that has room for it, or under them where none has. It is on every page, and still
-- there while the panel's options are hidden. The list's lines themselves have no numbers
-- (they had: taken out in play).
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
local function liquid(n) return drawn("text", string.format("Liquid %02d", n)) end
-- the count: the one text that ends "Items Displayed" or "Item Displayed"
local function count()
  local found
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and (w[2]:match("^%d+ Items Displayed$") or w[2]:match("^%d+ Item Displayed$")) then
      if found then error("FAIL: two counts") end
      found = w
    end
  end
  return found
end
local function box(name) return drawn("button", "[x] " .. name) or drawn("button", "[ ] " .. name) end
local function divider() for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.DIVIDER then return w end end end

globals["potion_cellar_amounts"] = "m03=500;m12=1000"
tap(KEY_CELLAR)
step(2)

-- Store Items. (The panel here is 270 wide, its parts 264: three of the pages' names are on
-- the first line, 241 of it, and the fourth, 115 wide, on the second. The count is given
-- the room of a number of three figures, 95 here, and the padding twice before it, as the
-- names have between them: the second line has that. The right end is the panel's, 3 inside
-- its area, the scroll bar's gutter with it.)
local function name(page) return drawn("button", "(x) " .. page) or drawn("button", "( ) " .. page) end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
local function right_end() return panel()[2] + panel()[4] - 3 end
local c = count()
check(c and c[2] == "60 Items Displayed", "the Store Items page: how many lines the list has: " .. tostring(c and c[2]))
check(name("Retrieve Misc Items")[4] == name("Store Items")[4] + 10, "(the pages' names are on two lines here)")
check(c[4] == name("Retrieve Misc Items")[4] and c[3] + 5 * #c[2] == right_end(), "it is on the names' second line, the first with room for it, its end at the line's right end")
-- (the list's divider is the padding under the last line of boxes, whose letters are 6
-- tall and 2 under where the text is drawn: nothing is between the boxes and the list)
check(divider()[4] == box("Merge Functionally Identical Items")[4] + 2 + 6 + 4 and liquid(1)[4] > divider()[4], "the list's divider is the padding under the boxes: the count has no line of its own")
check(math.abs(c.color[1] - 0.8) < 0.001, "in the grey of the panel's other labels")
-- a wider panel: the four names are one line, with room after them
local names_h = name("Retrieve Misc Items")[4] - name("Store Items")[4]
settings["potion_cellar.panel_width"] = "500"; step(3)
c = count()
check(name("Retrieve Misc Items")[4] == name("Store Items")[4] and c[4] == name("Store Items")[4] and c[3] + 5 * #c[2] == right_end(),
  "a wider panel: on the line of Store Items, at its right end")
-- the panel at its least width (its widest box's, 190 for the parts): the names are on three
-- lines, and the second, with one name, is the first with room for the count
settings["potion_cellar.panel_width"] = "151"; step(3)
c = count()
check(name("Retrieve Misc Items")[4] == name("Store Items")[4] + 20 and c[4] == name("Mix Powders")[4] and name("Mix Powders")[4] == name("Store Items")[4] + 10 and c[3] + 5 * #c[2] == right_end(),
  "a narrow panel: on the names' second line, the first with room for it, at its right end")
-- a count too wide for any of the names' lines has a line of its own under them
local count_text = PC.text.panel.count
PC.text.panel.count = "{n} Items Displayed In The List"
step(3)
c = drawn("text", "60 Items Displayed In The List")
check(c and c[4] == name("Retrieve Misc Items")[4] + 10 and c[3] + 5 * #c[2] == right_end(), "a count no line of the names has room for: on a line of its own under them, at its right end")
check(drawn("text", "Store:")[4] > c[4], "the page's own lines are under it")
PC.text.panel.count = count_text
settings["potion_cellar.panel_width"] = nil; step(3)
local numbered = false
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:match("^%d+%.$") and w.color and w.color[1] == 0.6 then numbered = true end end
check(not numbered, "the list's lines have no numbers")

-- Counted anew with the filter box's text, a box, and what the cellar holds.
PC.set_filter("liquid 0"); step(2)
check(count()[2] == "9 Items Displayed", "the filter box's text: the lines it leaves: " .. count()[2])
check(count()[3] + 5 * #count()[2] == right_end(), "a shorter number: its end is still at the right end")
PC.set_filter("liquid 05"); step(2)
check(count()[2] == "1 Item Displayed", "one line: " .. count()[2])
PC.set_filter("zzz"); step(2)
check(count()[2] == "0 Items Displayed" and drawn("text", "All Items Hidden"), "none: " .. count()[2])
PC.set_filter(""); step(2)
PC.set_box("show_unowned", false); step(2)
check(count()[2] == "2 Items Displayed", "Show Unowned unticked: what there is some of: " .. count()[2])
PC.amounts.m07 = 300; step(2)
check(count()[2] == "3 Items Displayed", "something more in the cellar: " .. count()[2])
PC.set_box("show_unowned", true); step(2)

-- The other pages have it too, in the same place.
PC.set_page("mix_flask"); step(3)
c = count()
check(c and c[2] == "3 Items Displayed" and c[4] == name("Retrieve Misc Items")[4] and c[3] + 5 * #c[2] == right_end(), "the Mix Potions page: its three lines, the count on the names' line")
PC.set_page("retrieve"); step(3)
check(count() and count()[2] == "0 Items Displayed" and count()[4] == name("Retrieve Misc Items")[4], "the Retrieve page, nothing stored: " .. tostring(count() and count()[2]))

-- The panel's options hidden: the count is still there.
PC.set_page("store"); step(3)
PC.set_show_options(PLAYER, false); step(3)
c = count()
check(c and c[2] == "60 Items Displayed" and not drawn("text", "Filter By Name...") and not box("Show Unowned"), "the options hidden: the count is still there")
check(c[4] == name("Retrieve Misc Items")[4] and c[4] < drawn("text", "Store:")[4] and liquid(1)[4] > divider()[4], "on the names' line, above the page's own lines")
PC.set_show_options(PLAYER, true)
io.write("\nall checks passed\n")
