-- The count (asked for in play): a line just above the list that says how many things the list
-- has, "36 Items:", counted anew whenever the page, a box, the filter box's text or what the
-- cellar holds makes the list another. It is on every page, and still there while the panel's
-- options are hidden. The list's lines themselves have no numbers (they had: taken out in play).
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
-- the count's line: the one text that ends "Items:" or "Item:"
local function count()
  local found
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and (w[2]:match("^%d+ Items:$") or w[2]:match("^%d+ Item:$")) then
      if found then error("FAIL: two count lines") end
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

-- Store Items: under the boxes, above the list.
local c = count()
check(c and c[2] == "60 Items:", "the Store Items page: how many lines the list has: " .. tostring(c and c[2]))
-- (the lines of text are 10 apart at the usual padding; the list's divider is the padding
-- under the count's letters, which are 6 tall and 2 under where the text is drawn)
check(c[3] == box("Show Unowned")[3] and c[4] == box("Show Unowned")[4] + 10, "where the next line of boxes would be, at the panel's left")
check(divider()[4] == c[4] + 2 + 6 + 4 and liquid(1)[4] > divider()[4], "the list's divider the padding under it, and the list under that")
check(math.abs(c.color[1] - 0.8) < 0.001, "in the grey of the panel's other labels")
local numbered = false
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:match("^%d+%.?$") and w.color and w.color[1] == 0.6 then numbered = true end end
check(not numbered, "the list's lines have no numbers")

-- Counted anew with the filter box's text, a box, and what the cellar holds.
PC.set_filter("liquid 0"); step(2)
check(count()[2] == "9 Items:", "the filter box's text: the lines it leaves: " .. count()[2])
PC.set_filter("liquid 05"); step(2)
check(count()[2] == "1 Item:", "one line: " .. count()[2])
PC.set_filter("zzz"); step(2)
check(count()[2] == "0 Items:" and drawn("text", "All items hidden"), "none: " .. count()[2])
PC.set_filter(""); step(2)
PC.set_box("show_unowned", false); step(2)
check(count()[2] == "2 Items:", "Show Unowned unticked: what there is some of: " .. count()[2])
PC.amounts.m07 = 300; step(2)
check(count()[2] == "3 Items:", "something more in the cellar: " .. count()[2])
PC.set_box("show_unowned", true); step(2)

-- The other pages have it too, under their filter box.
PC.set_page("mix_flask"); step(3)
c = count()
check(c and c[2] == "3 Items:" and c[4] > drawn("text", "Filter By Name...")[4] and c[4] < liquid(3)[4], "the Mix Potions page: its three lines, the count between the filter box and the list")
PC.set_page("retrieve"); step(3)
check(count() and count()[2] == "0 Items:", "the Retrieve page, nothing stored: " .. tostring(count() and count()[2]))

-- The panel's options hidden: the count is still there.
PC.set_page("store"); step(3)
PC.set_show_options(PLAYER, false); step(3)
c = count()
check(c and c[2] == "60 Items:" and not drawn("text", "Filter By Name...") and not box("Show Unowned"), "the options hidden: the count is still there")
check(c[4] > drawn("text", "Store:")[4] and divider()[4] == c[4] + 2 + 6 + 4 and liquid(1)[4] > divider()[4], "under the page's own lines, above the list")
PC.set_show_options(PLAYER, true)
io.write("\nall checks passed\n")
