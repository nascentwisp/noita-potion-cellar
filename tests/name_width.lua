-- How wide a column's names are, and the tooltip of a name that doesn't fit (both asked for in
-- play). A column at its narrowest has room for the name "Unstable Teleportatium" whole, and
-- for nothing longer: its width is that name's, measured in the game's font. A line whose
-- name is cut short has a tooltip while the mouse is on it, the whole name; a line whose name
-- is whole has none.
dofile("tests/support/stubs.lua")
local NAMES = { "Unstable Teleportatium", "Unstable Teleportatiums", "Water", "Oil" }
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
-- (two columns of a picture's 20 and that, 4 between them, 3 at each side)
check(panel()[4] == 2 * (20 + 110) + 4 + 6, "the panel's usual width is two such columns: " .. panel()[4])
check(drawn("text", "Unstable Teleportatium"), "that name is whole in a column")
check(drawn("text", "Unstable Teleportati..") and not drawn("text", "Unstable Teleportatiums"), "a name one letter longer is cut")
check(tips() == "", "the mouse off the list: no line has a tooltip")

mouse_on(drawn("text", "Unstable Teleportati.."))
check(tips() == "Unstable Teleportatiums", "the mouse on a line whose name is cut: a tooltip, the whole name: " .. tips())
mouse_on(drawn("text", "Unstable Teleportatium"))
check(tips() == "", "on a line whose name is whole: none: " .. tips())
mouse_on(drawn("text", "Water"))
check(tips() == "", "nor on a short one")

-- A wider column: the longer name fits, and has no tooltip any more.
settings["potion_cellar.panel_width"] = "290"; step(3)
check(drawn("text", "Unstable Teleportatiums"), "a wider panel: the longer name is whole")
mouse_on(drawn("text", "Unstable Teleportatiums"))
check(tips() == "", "and has no tooltip")
settings["potion_cellar.panel_width"] = nil; step(3)

-- One there is some of: how full it is takes some of the name's room, so its name is cut
-- sooner, and the tooltip is still the name alone.
PC.amounts.m1 = 500; step(2)
local cut
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Unstable Tele") and w[2]:find("%.%.$") and w.color[1] == 1 then cut = w end end
check(cut and drawn("text", "50%"), "one there is some of: its name is cut to leave its number room: " .. tostring(cut and cut[2]))
mouse_on(cut)
check(tips() == "Unstable Teleportatium", "its tooltip: the whole name: " .. tips())

-- The other pages' lines have it too.
PC.set_page("mix_flask"); step(3)
cut = nil
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^Unstable Tele") and w[2]:find("%.%.$") then cut = w end end
mouse_on(cut)
check(tips() == "Unstable Teleportatium", "a Mix page's line: the same: " .. tips())
io.write("\nall checks passed\n")
