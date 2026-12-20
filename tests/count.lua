-- The count (asked for in play): how many things the list has, "36 Items Displayed", counted
-- anew whenever the page, a box, the filter box's text or what the cellar holds makes the
-- list another. It is at the right end of the pages' names' line (asked for in play: it had
-- a line of its own above the list, which took the list's room): of the first of their
-- lines that has room for it, or under them where none has. It is on every page but Store
-- Items (which has no list), and still there while the panel's options are hidden. The list's lines themselves have no numbers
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
-- (Show Misc Items unticked: the empty containers' lines, which it also lists, are
-- tests/flask_lines.lua's)
settings["potion_cellar.show_misc"] = false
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

-- Browse Collection. (The panel here is 270 wide, its parts 264. The pages' names and the count
-- are in the title bar, after the title, 65 wide here, and twice the padding: 191 for them.
-- Two names are on the first line, 163 of it (Mix Potions and Manage Items), and Browse
-- Collection, 105 wide, on the second. The count is given the room of a number of three figures, 95 here, and the padding
-- twice before it, as the names have between them: neither line has that room, so it is on a
-- line of its own under them. The right end is the panel's, 3 inside its area, the scroll
-- bar's gutter with it.)
local function name(page) return drawn("button", "(x) " .. page) or drawn("button", "( ) " .. page) end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
local function right_end() return panel()[2] + panel()[4] - 3 end
local c = count()
check(c and c[2] == "60 Items Displayed", "the Browse Collection page: how many lines the list has: " .. tostring(c and c[2]))
check(name("Manage Items")[4] == name("Mix Potions")[4] and name("Browse Collection")[4] == name("Mix Potions")[4] + 10, "(the pages' names are on two lines here)")
check(c[4] == name("Browse Collection")[4] + 10 and c[3] + 5 * #c[2] == right_end(), "neither of the names' lines has room for it: on a line of its own under them, its end at the right end")
check(name("Mix Potions")[3] == drawn("text", "POTION CELLAR")[3] + 65 + 8 and name("Mix Potions")[4] == drawn("text", "POTION CELLAR")[4] and drawn("text", "Display Options:")[4] > c[4] + 10,
  "the names and the count in the title bar, right of the title, the page's boxes under them")
-- (the list's divider is the padding under the filter box, the last of the options: nothing
-- is between them and the list: the box's line, 11 from where its text is drawn, and the padding)
local filter_at = drawn("text", "Filter By Name...")
local divider_under_filter = divider()[4] - filter_at[4]
check(divider_under_filter == 11 + 4 and liquid(1)[4] > divider()[4], "the list's divider is under the filter box: the count has no line of its own there")
check(math.abs(c.color[1] - 0.8) < 0.001, "in the grey of the panel's other labels")
-- (340 wide: 261 for them. Two names on the first line, 163 of it, with no room for the
-- count's 103; the third on the second, 105: the count has room after it)
PC.panel_parts.usual.w = 340; step(3)
c = count()
check(name("Browse Collection")[4] == name("Mix Potions")[4] + 10 and c[4] == name("Browse Collection")[4] and c[3] + 5 * #c[2] == right_end(),
  "it is on the names' second line, the first with room for it, its end at the line's right end")
check(divider()[4] - drawn("text", "Filter By Name...")[4] == divider_under_filter, "the list's divider as far under the filter box")
-- a count too wide for any of the names' lines has a line of its own under them
local count_text = PC.text.panel.count
PC.text.panel.count = "{n} Items Displayed In The List Below The Options"
step(3)
c = drawn("text", "60 Items Displayed In The List Below The Options")
check(c and c[4] == name("Browse Collection")[4] + 10 and c[3] + 5 * #c[2] == right_end(), "a count no line of the names has room for: on a line of its own under them, at its right end")
check(drawn("text", "Display Options:")[4] > c[4], "the page's boxes are under it")
PC.text.panel.count = count_text
-- a wide panel: the three names are one line, with room after them
PC.panel_parts.usual.w = 640; step(3)
c = count()
check(name("Browse Collection")[4] == name("Mix Potions")[4] and c[4] == name("Mix Potions")[4] and c[3] + 5 * #c[2] == right_end(),
  "a wide panel: on the names' line, at its right end")
-- the panel at its least width: the names are one to a line, and none has room for the
-- count: it has a line of its own under them
PC.panel_parts.usual.w = 151; step(3)
c = count()
check(name("Manage Items")[4] == name("Mix Potions")[4] + 10 and name("Browse Collection")[4] == name("Mix Potions")[4] + 20 and c[4] == name("Browse Collection")[4] + 10 and c[3] + 5 * #c[2] == right_end(),
  "a narrow panel: the names one to a line, the count under them, at its right end")
PC.panel_parts.usual.w = nil; step(3)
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
PC.set_page("mix"); step(3)
c = count()
check(c and c[2] == "3 Items Displayed" and c[4] == name("Browse Collection")[4] and c[3] + 5 * #c[2] == right_end(), "the Mix Potions page (wider: its row under the list needs it): its three lines, the count on the names' line, at its right end")
PC.set_page("retrieve"); step(3)
check(count() and count()[2] == "0 Items Displayed" and count()[4] == name("Browse Collection")[4], "the Retrieve page, nothing stored: " .. tostring(count() and count()[2]))
io.write("\nall checks passed\n")
