-- The mod setting "Infinite Cellar" (asked for in play): while it is on the cellar has every
-- substance, every container and every item of the game's without end. Their numbers read
-- as the sign for that, a new flask or pouch is made of nothing the cellar holds, and an
-- item is given new, from the game's file for it. What the cellar really holds is kept all
-- the while, still grows by what is stored, and is what it has again once the setting is off.
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellData name="oil" density="2" wang_color="ff3B3B3C" > <Graphics color="00000000" /> </CellData>
  <CellData name="sand" density="3" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
</Materials>
]]
-- (three materials, so that every line is in view)
function CellFactory_GetAllLiquids() return { "water", "oil" } end
function CellFactory_GetAllSands() return { "sand" } end
function CellFactory_GetAllGases() return {} end
-- The game's files of two items, and of the stone tablet the anvil makes.
local BRIMSTONE, TABLET, FORGED = "data/entities/items/pickup/brimstone.xml", "data/entities/items/books/book_02.xml", "data/entities/items/books/base_forged.xml"
GAME_FILES[BRIMSTONE] = [[<Entity tags="hittable"><ItemComponent item_name="$item_brimstone" ui_sprite="data/ui_gfx/items/brimstone.png" preferred_inventory="QUICK" /></Entity>]]
GAME_FILES[TABLET] = [[<Entity tags="tablet,forgeable"><ItemComponent item_name="$booktitle02" ui_sprite="data/ui_gfx/items/emerald_tablet.png" preferred_inventory="QUICK" /></Entity>]]
GAME_FILES[FORGED] = [[<Entity tags="tablet,forged_tablet"><ItemComponent item_name="$booktitle01" ui_sprite="data/ui_gfx/items/laboratory_tablet.png" preferred_inventory="QUICK" /><UIInfoComponent name="$booktitle01" /></Entity>]]
local NAMES = { ["$item_brimstone"] = "Kiuaskivi", ["$booktitle02"] = "Emerald Tablet - volume II" }
local translate = GameTextGetTranslatedOrNot
function GameTextGetTranslatedOrNot(s) return NAMES[s] or translate(s) end
load_mod()
PC.item_files = { BRIMSTONE, TABLET }
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end
local function contents(e)
  local c = comps[EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")].f.count_per_material_type
  local parts = {}
  for i, n in ipairs(c) do if n > 0 then parts[#parts + 1] = CellFactory_GetName(i - 1) .. "=" .. n end end
  table.sort(parts)
  return table.concat(parts, ";")
end
local function item(e) return comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f end
local function carried(e) return EntityGetParent(e) == INV_QUICK end
local function holder() for _, c in ipairs(ents[PLAYER].children) do if ents[c].name == "potion_cellar_items" then return c end end end
local function kept(e) return holder() ~= nil and EntityGetParent(e) == holder() and EntityGetIsAlive(e) end
-- (the item given last: the newest entity carried, whatever slot it went in)
local function newest() local n = 0; for _, e in ipairs(ents[INV_QUICK].children) do n = math.max(n, e) end; return n end
local function press_at(x, y)
  mouse_at_ui(x, y); step()
  mouse_down = true; step(); mouse_down = false; step()
  mouse_at_ui(20, 300); step()
end
-- (a name on the list's layer: a carried item's name is on its Store button too)
local function in_list(name)
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == name and w.z and w.z > -1100 then return w end end
end
local function press_on(name) local w = in_list(name); press_at(w[3] + 5, w[4] + 3) end
-- what the list has right after a line's name (how full, how many), or nil (a column and
-- the space after it are 179 wide here)
local function after(name)
  local n, best = in_list(name), nil
  if not n then return "(not listed)" end
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w ~= n and w[4] == n[4] and w[3] > n[3] and w[3] < n[3] + 175 and (not best or w[3] < best[3]) then best = w end
  end
  return best and best[2]
end
-- the containers (store_containers: "potion x 2#ffd966, jar x 0#999999 faded"), as Mix
-- Materials has them, the page shown again after
local function empties_drawn()
  local was = PC.page()
  PC.set_page("mix"); step(2)
  local _, text = store_containers()
  PC.set_page(was); step(2)
  return text
end
-- (a place in the Mix button's body: the arrow's top edge, 5 in and 5 down)
local function arrow_at()
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.MIX_ARROW + 1 then return w[3] + 5, w[4] + 5 end end
end

local INF = "\226\136\158"   -- the sign, as the game's font has it
local GREY = hex(PC.widgets.DIM)

PC.panel_parts.usual.w = 360
-- (taller than the screen: the pages with Store buttons have them and the containers above
-- their list, and every line is to be in view)
PC.panel_parts.usual.h = 600
settings["potion_cellar.merge_display"] = false
globals["potion_cellar_amounts"] = "water=500"
globals["potion_cellar_empties"] = "1,0"
tap(KEY_CELLAR)
step(2)

-- Off ----------------------------------------------------------------------------------------------
check(PC.text.panel.infinite == INF, "(the sign is the infinity sign)")
check(not PC.infinite() and settings["potion_cellar.infinite"] == nil, "the setting is off unless it is set")
check(after("Water") == "50%" and hex(drawn("text", "Oil").color) == GREY and after("Oil") == "0%", "off: the list has what the cellar holds: Water 50%, Oil none, 0%")
check(empties_drawn() == "potion x 1#ffd966, pouch x 0#" .. GREY .. " faded, potion_alchemist x 0#" .. GREY .. " faded, jar x 0#" .. GREY .. " faded, bottle x 0#" .. GREY .. " faded, potion x 0#" .. GREY .. " faded",
  "and the containers it has: " .. empties_drawn())

-- On -----------------------------------------------------------------------------------------------
PC.INFINITE_SETTING = true -- (switched off in the mod: tests/infinite_off.lua)
settings["potion_cellar.infinite"] = true
step(2)
local H = "#cccccc faded"
check(empties_drawn() == "potion x " .. INF .. "#ffd966, pouch x " .. INF .. H .. ", potion_alchemist x " .. INF .. H .. ", jar x " .. INF .. H .. ", bottle x " .. INF .. H .. ", potion x " .. INF .. H,
  "on: every container's number is the sign; none dimmed more than one a click would choose on Mix Potions is: " .. empties_drawn())
local INF_PERCENT, INF_TIMES = INF .. "%", "x " .. INF
check(after("Water") == INF_PERCENT and after("Oil") == INF_PERCENT and after("Sand") == INF_PERCENT, "every substance has the sign as its percentage after its name, not how full it is: " .. tostring(after("Water")))
check(hex(drawn("text", "Oil").color) == "ffffff" and hex(drawn("text", "Sand").color) == "ffffff", "the ones the cellar really has none of are white as the others")
check(after("Kiuaskivi") == INF_TIMES and hex(drawn("text", "Kiuaskivi").color) == "ffffff" and after("Emerald Tablet - Vol. II") == INF_TIMES and after("Stone Tablet - Vol. II") == INF_TIMES,
  "the game's items too, none of which is stored: " .. tostring(after("Kiuaskivi")) .. ", " .. tostring(after("Emerald Tablet - Vol. II")) .. ", " .. tostring(after("Stone Tablet - Vol. II")))
check(PC.amounts.water == 500 and PC.amounts.oil == nil and PC.empties.flask == 1 and PC.empties.jar == 0, "what the cellar really holds is as it was")
check(not drawn("button", "[x] Show Unowned") and drawn("text", "[x] Show Unowned"), "the Show Unowned box can't be changed meanwhile (nothing is unowned), and keeps its tick")
settings["potion_cellar.show_unowned"] = false; step(2)
check(drawn("text", "Oil") and drawn("text", "Kiuaskivi") and drawn("text", "[ ] Show Unowned"), "unticked in the settings: everything is listed all the same")
settings["potion_cellar.show_unowned"] = nil; step(2)
local spare = make_container("flask", { water = 10 })
PC.set_page("mix"); hover_item(spare)
check(select(2, store_containers()):find("^potion x " .. INF .. "<%+1>#ffd966, pouch ") ~= nil,
  "the mouse on a flask's Store button: the green number of what storing would add, in the sign's number too (asked for in play): " .. select(2, store_containers()))
mouse_at_ui(20, 300); PC.set_page("view"); step(2)
EntityKill(spare); end_of_frame(); step(2)

-- Mix Potions: made of nothing the cellar holds ------------------------------------------------------
PC.set_page("mix"); step(3)
check(after("Oil") == INF_PERCENT and after("Water") == INF_PERCENT and after("Sand") == INF_PERCENT, "Mix Potions: every material has a line, the powders too")
local oil, water = PC.substance_of("oil"), PC.substance_of("water")
check(PC.pick_max(oil) == 1000, "as much of one as a flask holds can be picked, of what the cellar has none of too")
PC.set_picked(oil, 700); step(2)
check(PC.picked.oil == 700 and line_number("Oil") == INF .. "<-70>%", "700 of Oil picked: its line says so, in red after the sign: " .. tostring(line_number("Oil")))
mouse_at_ui(arrow_at()); step(2)
check(select(2, store_containers()):find("^potion x " .. INF .. "<%-1>#ffd966, pouch ") ~= nil, "the mouse on the Mix button: -1 in red after the sign all the same (asked for in play): " .. select(2, store_containers()))
printed = {}
press_at(arrow_at())
local flask = newest()
check(carried(flask) and contents(flask) == "oil=700" and printed[#printed] == "Potion Cellar: New Potion created", "a press on the Mix button: a flask of it is made: " .. contents(flask))
check(PC.amounts.oil == nil and PC.amounts.water == 500 and PC.empties.flask == 1, "nothing is taken from the cellar: neither the oil nor the empty flask")
check(globals["potion_cellar_amounts"] == "water=500" and globals["potion_cellar_empties"] == "1,0", "and the run's values are as they were: " .. globals["potion_cellar_amounts"] .. " / " .. globals["potion_cellar_empties"])
check(PC.picked.oil == 700, "what is picked stays picked")
-- (a container the cellar has none of can be chosen)
local jar_picture
for _, w in ipairs(gui_log) do if w[1] == "image" and w[2]:find("/jar.png", 1, true) then jar_picture = w end end
press_at(jar_picture[3] + 8, jar_picture[4] + 8)
check(PC.container() == "jar", "a press on the jar, of which the cellar really has none: it is chosen")
press_at(arrow_at())
local jar = newest()
check(jar ~= flask and entities_loaded[#entities_loaded] == "mods/potion_cellar/files/entities/jar_empty.xml" and contents(jar) == "oil=700" and PC.empties.jar == 0, "and a jar is made, with none taken")
check(GlobalsGetValue("potion_cellar_debug_log", ""):find("everything unlimited: nothing taken from the cellar", 1, true), "the log says so")

-- What is stored is still counted -----------------------------------------------------------------------
local odd = make_item("Odd Thing")
PC.set_page("view"); step(3)
store_all()
check(not EntityGetIsAlive(flask) and not EntityGetIsAlive(jar) and kept(odd), "each stored: the flask and the jar are poured in, another item kept")
check(PC.amounts.oil == 1400 and PC.amounts.water == 500 and PC.empties.flask == 2 and PC.empties.jar == 1, "what they held is added to what the cellar really holds, and they to its empty ones")
check(globals["potion_cellar_amounts"] == "oil=1400;water=500" and globals["potion_cellar_empties"] == "2,0,1", "saved: " .. globals["potion_cellar_amounts"] .. " / " .. globals["potion_cellar_empties"])
step(2)
check(after("Oil") == INF_PERCENT and empties_drawn():find("^potion x " .. INF), "the panel still reads the sign")

-- Manage Items: given new ------------------------------------------------------------------------
PC.set_page("retrieve"); step(3)
check(after("Kiuaskivi") == INF_TIMES and after("Stone Tablet - Vol. II") == INF_TIMES and drawn("text", "Odd Thing") and after("Odd Thing") == "x 1",
  "Manage Items: the game's items, each with the sign; an item the game's files here don't have is as it is, the one that is kept")
printed = {}
local sounds_before = #sounds
press_on("Kiuaskivi")
local brimstone = newest()
check(sounds_since(sounds_before) == "data/audio/Desktop/event_cues.bank event_cues/potion/create", "with the sound of one given back, as when it isn't made new (asked for in play: more pronounced): " .. sounds_since(sounds_before))
check(entities_loaded[#entities_loaded] == BRIMSTONE and carried(brimstone) and item(brimstone).item_name == "$item_brimstone", "a press on one: a new one is made from the game's file and given")
check(printed[#printed] == "Potion Cellar: Kiuaskivi retrieved from the Cellar", "with the message of one retrieved: " .. tostring(printed[#printed]))
press_on("Stone Tablet - Vol. II")
local stone = newest()
check(entities_loaded[#entities_loaded] == FORGED and item(stone).item_name == "$booktitle02" and item(stone).ui_description == "$bookdesc02_forged",
  "a stone tablet is made as the anvil makes it: its file, given the tablet's name and the anvil's text for it")
check(comps[EntityGetFirstComponentIncludingDisabled(stone, "UIInfoComponent")].f.name == "$booktitle02", "(its other name too)")
local loaded = #entities_loaded
press_on("Odd Thing")
check(carried(odd) and #entities_loaded == loaded, "a press on the other item: the kept one itself is given back, nothing is made")
-- a kept one of the game's stays kept
store_all(true); step(3)
check(kept(brimstone) and kept(stone) and kept(odd), "(the three stored)")
check(after("Kiuaskivi") == INF_TIMES, "a kept one of the game's items: its line still has the sign")
press_on("Kiuaskivi")
check(newest() ~= brimstone and carried(newest()) and kept(brimstone) and entities_loaded[#entities_loaded] == BRIMSTONE, "a press: a new one again, and the kept one stays kept")

-- Off again: what the cellar really holds ----------------------------------------------------------------
PC.reset_picked()
PC.set_picked(water, 600)
check(PC.picked.water == 600, "(600 of Water picked, of which the cellar really has 500)")
settings["potion_cellar.infinite"] = false
step(3)
check(PC.picked.water == 500 and globals["potion_cellar_picked"] == "water=500", "off: what is picked is cut to what the cellar really holds: " .. tostring(globals["potion_cellar_picked"]))
check(drawn("text", "Kiuaskivi") and after("Kiuaskivi") == "x 1" and not drawn("text", "Emerald Tablet - Vol. II"), "the Retrieve page lists the kept items alone again, with how many there really are: " .. tostring(after("Kiuaskivi")))
PC.set_page("view"); step(3)
check(after("Water") == "50%" and after("Oil") == "140%" and hex(drawn("text", "Sand").color) == GREY, "the list has what the cellar really holds: Water 50%, Oil 140%, Sand none")
check(empties_drawn() == "potion x 2#cccccc faded, pouch x 0#" .. GREY .. " faded, potion_alchemist x 0#" .. GREY .. " faded, jar x 1#ffd966, bottle x 0#" .. GREY .. " faded, potion x 0#" .. GREY .. " faded",
  "and the containers it really has (the jar chosen still, as there is one): " .. empties_drawn())
check(drawn("button", "[x] Show Unowned"), "the Show Unowned box can be changed again")
check(GlobalsGetValue("potion_cellar_debug_log", ""):find("everything unlimited: off", 1, true), "the log has the setting going off")
local signs = 0
for _, v in pairs(globals) do if type(v) == "string" and v:find(INF, 1, true) then signs = signs + 1 end end
check(signs == 0, "no value of the run ever held the sign")
io.write("\nall checks passed\n")
