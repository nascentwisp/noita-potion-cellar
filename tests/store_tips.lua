-- A Store button with an item in its slot says "Item Slot", on one line at the game's size
-- (asked for in play: the item's name had three lines kept for it, too much room under the
-- buttons), and the buttons' row is as tall whatever the slots hold. What the item is and
-- holds is in the button's tooltip (asked for in play): a flask or a pouch "Potion
-- 66% Full", "Contains:" and a line for each material, the most first; an empty one its name
-- and "Empty"; any other item the name the game gives it.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
-- (the mod's own tooltip: its lines at the game's tooltips' layer)
local function tip_lines()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.z == -10100 then t[#t + 1] = w[2] end end
  return table.concat(t, " / ")
end

PC.panel_parts.usual.w = 600
settings["potion_cellar.page"] = "mix"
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

-- three materials with long names
local potion = make_container("flask", { magic_liquid_unstable_teleportation = 400, magic_liquid_teleportation = 300, cursed_liquid = 300 })
step(2)
local b = store_buttons()[1]
check(b.text == "Item Slot" and #b.lines == 1, "the button says Item Slot: " .. b.text)
check(places() == before, "the containers and the list under the buttons where they were: " .. places() .. " for " .. before)
hover_store("Store Exceedingly Unstable Teleportatium+Teleportatium+Greed Cursed Liquid Potion (100% Full)")
check(tip_lines() == "Potion 100% Full / Contains: /     Exceedingly Unstable Teleportatium 40% /     Teleportatium 30% /     Greed Cursed Liquid 30%",
  "its tooltip: the container and how full, Contains:, then the materials, the most first: " .. tip_lines())
mouse_at_ui(20, 300); step(2)

-- an empty flask
EntityKill(potion); end_of_frame()
local empty = make_container("flask", {})
step(2)
hover_store("Store Empty Potion")
check(tip_lines() == "Potion /     Empty", "an empty flask: its name, and Empty: " .. tip_lines())
mouse_at_ui(20, 300); step(2)
EntityKill(empty); end_of_frame()

-- a little of a material (reported from play: a cocktail made of water and the least there can
-- be of another material read 0% of that one, and the Mix page had said 1%): what is there
-- is never 0%, and the numbers add up to how full the flask is, as the Mix page's do
-- (PC.shares: tests/picked_numbers.lua)
local cocktail = make_container("flask", { water = 400, oil = 1 }, { name = "$item_cocktail", no_tag = true, ui_name = "$item_cocktail", holds = 401 })
step(2)
hover_item(cocktail)
check(tip_lines() == "Cocktail 100% Full / Contains: /     Water 99% /     Oil 1%", "a cocktail of 400 water and 1 oil, of its 401: 1% of oil, not 0%, and 99% of water: 100 together: " .. tip_lines())
mouse_at_ui(20, 300); step(2)
EntityKill(cocktail); end_of_frame()
local pouch = make_container("pouch", { sand = 1307, bone = 31 })
step(2)
hover_item(pouch)
check(tip_lines() == "Powder pouch 90% Full / Contains: /     Sand 88% /     Bone Dust 2%", "a pouch: its materials' numbers its 90 together: " .. tip_lines())
mouse_at_ui(20, 300); step(2)
EntityKill(pouch); end_of_frame()

-- any other item
make_item("Kiuaskivi", { sprite = "data/ui_gfx/items/kiuaskivi.png" })
step(2)
check(store_buttons()[1].text == "Item Slot", "any other item: Item Slot too")
hover_store("Store Kiuaskivi")
check(tip_lines():find("^Kiuaskivi") ~= nil, "its tooltip begins with the name the game gives it: " .. tip_lines())
io.write("\nall checks passed\n")
