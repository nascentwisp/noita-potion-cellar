-- The gases have a box of their own, "Show gases" (asked for in play), though a gas has the
-- flask for its picture as a liquid has. A name that both a gas and a liquid have (the game's
-- Smoke) is one line with "Merge functional variants" ticked: that line is listed while the
-- box of any of its materials is ticked.
-- (The materials are this test's own.)
dofile("tests/support/stubs.lua")
local LIQUIDS = { { "oil", "oil" }, { "smoke_liquid", "smoke" } }
local GASES = { { "smoke", "smoke" }, { "steam", "steam" } }
local SANDS = { { "sand", "sand" } }
local ALL = {}
for _, t in ipairs({ LIQUIDS, GASES, SANDS }) do for _, m in ipairs(t) do ALL[#ALL + 1] = m end end
local function ids(t) local o = {}; for i, m in ipairs(t) do o[i] = m[1] end; return o end
function CellFactory_GetAllLiquids() return ids(LIQUIDS) end
function CellFactory_GetAllGases() return ids(GASES) end
function CellFactory_GetAllSands() return ids(SANDS) end
function CellFactory_GetType(id) for n, m in ipairs(ALL) do if m[1] == id then return n end end end
function CellFactory_GetUIName(n) return ALL[n][2] end
dofile(MOD_ROOT .. "init.lua")
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function names()
  local t = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w.color and w.color[1] == 0.6 and w[2] ~= "Filter by name..." and w[2] ~= "Held substance" and w[2] ~= "All substances" and not w[2]:match("^Po[tu][ic][oh]n?") then t[#t + 1] = w[2] end
  end
  return table.concat(t, ", ")
end
local function boxes(potions, gases, powders)
  PC.set_box("show_potions", potions); PC.set_box("show_gases", gases); PC.set_box("show_powders", powders); step(2)
end

settings["potion_cellar.merge_variants"] = false
inventory_open = true
step(2)
check(names() == "Oil, Sand, Smoke, Smoke - Liquid, Steam", "all three ticked: every material: " .. names())
boxes(true, false, true)
check(names() == "Oil, Sand, Smoke - Liquid", "Show gases unticked: no gas: " .. names())
boxes(false, true, false)
check(names() == "Smoke, Steam", "Show gases alone: the gases: " .. names())
boxes(true, false, false)
check(names() == "Oil, Smoke - Liquid", "Show potions alone: the liquids: " .. names())

-- one line for a name's gas and liquid
PC.set_box("merge_variants", true)
boxes(true, true, true)
check(names() == "Oil, Sand, Smoke, Steam", "Merge functional variants ticked: one Smoke: " .. names())
boxes(false, true, false)
check(names() == "Smoke, Steam", "Show gases alone: Smoke's line is listed, for its gas: " .. names())
boxes(true, false, false)
check(names() == "Oil, Smoke", "Show potions alone: Smoke's line is listed, for its liquid: " .. names())
boxes(false, false, true)
check(names() == "Sand", "Show powders alone: neither: " .. names())
boxes(false, false, false)
check(names() == "All substances hidden", "none of the three: the list says all are hidden")
io.write("\nall checks passed\n")
