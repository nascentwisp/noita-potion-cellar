-- The name of a carried item on its Store button is the one the game gives it while it is held
-- (asked for in play: "Water Potion (100% Full)", not "Potion Flask"). Read in the game's
-- program (the build of 2025-02-27, the routine at 0xb7fe90): its ItemComponent's item_name
-- when that has always_use_item_name_in_ui; else its AbilityComponent's ui_name with the names
-- of what it holds in it (most first, up to three different names, "+" between), then how
-- full it is, rounded up, while it holds anything.
-- A page with no list has no solid cover under its top part, nothing scrolling under it
-- (asked for in play, of the Store Items page, before storing was on the other pages): every
-- page has a list now, and the cover.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function name(e) return PC.game_item_name(e) end
local function gone(e) EntityKill(e); step() end

local e = make_container("flask", { water = 1000 })
check(name(e) == "Water Potion (100% Full)", "a full flask of water: " .. name(e)); gone(e)
e = make_container("flask", { oil = 401 })
check(name(e) == "Oil Potion (41% Full)", "how full rounded up (401 of 1000: 41), a capital on each word: " .. name(e)); gone(e)
e = make_container("flask", { oil = 200, water = 400 })
check(name(e) == "Water+Oil Potion (60% Full)", "two materials, the most first, '+' between: " .. name(e)); gone(e)
e = make_container("flask", { oil = 100, water = 100, alcohol = 100, sand = 100 })
check(name(e) == "Water+Oil+Whiskey Potion (40% Full)", "four at one amount: the first three in the game's order, the fourth counted in how full only: " .. name(e)); gone(e)
e = make_container("flask", { water = 300, water_temp = 200, oil = 100 })
check(name(e) == "Water+Oil Potion (60% Full)", "two materials of one name: the name once: " .. name(e)); gone(e)
e = make_container("flask", {})
check(name(e) == "Empty Potion", "an empty flask: 'Empty', and no fullness: " .. name(e)); gone(e)
e = make_container("pouch", { sand = 1307, bone = 30 })
check(name(e) == "Sand+Bone Dust Pouch (90% Full)", "a pouch, of its 1500: " .. name(e)); gone(e)
e = make_container("flask", { water = 50 }, { holds = 100, ui_name = "$item_kaljapullo" })
check(name(e) == "Kaljapullo (50% Full)", "a name without the materials in it, the fullness still after it: " .. name(e)); gone(e)
e = make_container("flask", { water = 500 })
local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
ComponentSetValue2(ic, "always_use_item_name_in_ui", true)
check(name(e) == "Potion", "always_use_item_name_in_ui: the item's own name, alone: " .. tostring(name(e))); gone(e)
local stone = make_item("kiuaskivi")
check(name(stone) == "Kiuaskivi", "an item with no AbilityComponent: its item name: " .. tostring(name(stone)))

-- The cover --------------------------------------------------------------------------------------
tap(KEY_CELLAR)
step(3)
local function cover()
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.COVER then return true end end
  return false
end
PC.set_page("view"); step(2)
check(cover(), "View Collection: the top part solid, the list scrolling under it")
PC.set_page("mix_flask"); step(2)
check(cover(), "a Mix page has its list, and the cover")
PC.set_page("retrieve"); step(2)
check(cover(), "Retrieve Misc Items too")
io.write("all checks passed\n")
