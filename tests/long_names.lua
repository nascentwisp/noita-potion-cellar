-- A Store button's title has room for three lines, whatever the item is called (asked for in
-- play: a potion with a long name pushed everything under the buttons down). A longer name is
-- cut short with "...", the part in brackets at its end ("(100% Full)") kept whole; a name the
-- game joins with "+" is broken after a "+" where it doesn't fit on a line. The whole name is
-- in the button's tooltip.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end

PC.panel_parts.usual.w = 600
settings["potion_cellar.page"] = "mix_flask"
globals["potion_cellar_empties"] = "2,1"
tap(KEY_CELLAR)
step(2)
local function places()
  local t = {}
  for _, c in ipairs((store_containers())) do t[#t + 1] = c.picture[4] end
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == "Filter By Name..." then t[#t + 1] = w[4] end end
  return table.concat(t, ",")
end
local before = places()

-- three materials with long names: the game's name for it takes more than three lines
local potion = make_container("flask", { magic_liquid_unstable_teleportation = 400, magic_liquid_teleportation = 300, cursed_liquid = 300 })
step(2)
local b = store_buttons()[1]
local lines = {}
for _, t in ipairs(b.lines or {}) do lines[#lines + 1] = t[2] end
check(places() == before, "the containers and the list under the buttons where they were: " .. places() .. " for " .. before)
check(#lines == 3 and lines[2] == "Exceedingly U..." and lines[3] == "(100% Full)", "the title on three lines, cut short with as much as fits, its fullness kept: " .. table.concat(lines, " / "))
local widest = 0
for _, t in ipairs(b.lines) do widest = math.max(widest, GuiGetTextDimensions(nil, t[2])) end
check(widest <= 80, "each line no wider than the button: " .. widest)

-- a name joined with "+" too wide for a line: broken after a "+"
EntityKill(potion); end_of_frame()
potion = make_container("flask", { water = 400, oil = 300, alcohol = 200 })
step(2)
lines = {}
for _, t in ipairs(store_buttons()[1].lines) do lines[#lines + 1] = t[2] end
check(PC.game_item_name(potion) == "Water+Oil+Whiskey Potion (90% Full)" and table.concat(lines, " / ") == "Store / Water+Oil+Whi... / (90% Full)",
  "Water+Oil+Whiskey: broken after a \"+\", then cut short: " .. table.concat(lines, " / "))
check(places() == before, "nothing under the buttons moved")
EntityKill(potion); end_of_frame()
potion = make_container("flask", { water = 400, oil = 300 })
step(2)
lines = {}
for _, t in ipairs(store_buttons()[1].lines) do lines[#lines + 1] = t[2] end
check(table.concat(lines, " / ") == "Store Water+Oil / Potion (70% / Full)", "a name that fits: as it wraps: " .. table.concat(lines, " / "))
io.write("\nall checks passed\n")
