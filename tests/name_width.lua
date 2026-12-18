-- How wide a column's names are, and the tooltip of a name that doesn't fit (both asked for in
-- play). A column at its narrowest is as wide as the name "Unstable Teleportatium", measured
-- in the game's font. Every line has its number after its name (0% for a substance there is
-- none of: asked for in play), which takes its width and the padding from the name's room. A
-- line whose name is cut short has a tooltip while the mouse is on it, the whole name; a
-- line whose name is whole has none.
dofile("tests/support/stubs.lua")
local NAMES = { "Unstable Teleportatium", "Unstable Teleportat", "Water", "Oil" }
function CellFactory_GetAllLiquids() return { "m1", "m2", "m3", "m4" } end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) return tonumber(id:sub(2)) end
function CellFactory_GetUIName(n) return NAMES[n] end
function CellFactory_GetName(n) return "m" .. n end
function GameTextGetTranslatedOrNot(s) return s end
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
-- the tooltips of the list's lines: not the containers' own, a grey Store button's, or the new flask's
local function tips()
  local t, has = {}, {}
  for _, w in ipairs(gui_log) do
    if w[1] == "tooltip" and not has[w[2]] and not ({ ["Potion Flask"] = true, ["Powder Pouch"] = true, ["Jar"] = true, ["Beer Bottle"] = true, ["Alchemist's Flask"] = true, ["Cocktail Flask"] = true })[w[2]] and not w[2]:find("^You have no ") and not w[2]:find("^New ") and not w[2]:find("^The cellar has no ") then
      has[w[2]] = true
      t[#t + 1] = w[2]
    end
  end
  return table.concat(t, ", ")
end
local function mouse_on(w) mouse_at_ui(w[3] + 10, w[4] + 3); mouse_point = { w[3] + 10, w[4] + 3 }; step(2) end

tap(KEY_CELLAR)
step(2)

-- (the stand-in's letters are 5 wide: the name is 110 there, 87 in the game's font)
check(PC.list.COLUMN_TEXT_W == 110, "a column's names are as wide as the name Unstable Teleportatium, measured: " .. PC.list.COLUMN_TEXT_W)
-- (the tests' panel: two columns of a picture's 20 and that, 4 between them, 3 at each side)
check(panel()[4] == 2 * (20 + 110) + 4 + 6, "the panel here is two such columns wide: " .. panel()[4])
-- ("0%" is 10 wide here, and the padding 4: a name has 96 of the column's 110, nineteen letters)
local function cut_name() for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Unstable Tele") and w[2]:find("%.%.$") then return w end end end
check(drawn("text", "Unstable Teleportat"), "a name that fits beside its number is whole")
check(cut_name() and not drawn("text", "Unstable Teleportatium"), "the column's own name, three letters longer, is cut beside its 0%: " .. tostring(cut_name() and cut_name()[2]))
check(tips() == "", "the mouse off the list: no line has a tooltip")

mouse_on(cut_name())
check(tips() == "Unstable Teleportatium", "the mouse on a line whose name is cut: a tooltip, the whole name: " .. tips())
mouse_on(drawn("text", "Unstable Teleportat"))
check(tips() == "", "on a line whose name is whole: none: " .. tips())
mouse_on(drawn("text", "Water"))
check(tips() == "", "nor on a short one")

-- A wider column: the longer name fits, and has no tooltip any more.
settings["potion_cellar.panel_width"] = "300"; step(3)
check(drawn("text", "Unstable Teleportatium"), "a wider panel: the longer name is whole")
mouse_on(drawn("text", "Unstable Teleportatium"))
check(tips() == "", "and has no tooltip")
settings["potion_cellar.panel_width"] = "270"; step(3)

-- One there is some of: how full it is takes some of the name's room, so its name is cut
-- sooner, and the tooltip is still the name alone.
local cut
local was = cut_name()[2]
PC.amounts.m1 = 500; step(2)
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Unstable Tele") and w[2]:find("%.%.$") and w.color[1] == 1 then cut = w end end
check(cut and drawn("text", "50%") and #cut[2] < #was, "one there is some of: its name is cut sooner, for its longer number: " .. tostring(cut and cut[2]) .. " for " .. was)
mouse_on(cut)
check(tips() == "Unstable Teleportatium", "its tooltip: the whole name: " .. tips())

-- The other pages' lines have it too.
PC.set_page("mix_flask"); step(3)
cut = nil
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Unstable Tele") and w[2]:find("%.%.$") then cut = w end end
mouse_on(cut)
check(tips() == "Unstable Teleportatium", "a Mix page's line: the same: " .. tips())
io.write("\nall checks passed\n")
