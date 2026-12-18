-- The game's jar (asked for in play). A jar is the game's flask with another glass, picture
-- and name: a container. So a stored jar is poured into the cellar as a flask is, and is one
-- more empty jar, kept with the empty flasks and pouches. The cellar says nothing of jars
-- while it has none. While it has one, the Mix Potions page has it beside the flask: a press
-- on it chooses it, and the new potion is then made in a jar, not in a flask.
dofile("tests/support/stubs.lua")
-- (each material has a density of its own, so that none is the same stuff as another by
-- accident)
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellData name="oil" density="2" wang_color="ff3B3B3C" > <Graphics color="00000000" /> </CellData>
  <CellData name="sand" density="3" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
</Materials>
]]
load_mod()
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
local function carried(e) return EntityGetParent(e) == INV_QUICK end
local function hold(e) comps[INV2].f.mActiveItem = e end
local function sprite(e) return comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f.ui_sprite end
local function press_at(x, y)
  mouse_at_ui(x, y); step()
  mouse_down = true; step(); mouse_down = false; step()
  mouse_at_ui(20, 300); step()
end
-- the line "Containers:": each picture and number on it, with where it is from the label,
-- and a number's colour when it isn't white
local function empties_drawn()
  local label = drawn("text", "Containers:")
  local found, y = {}, label[4] + 2 - 5
  for _, w in ipairs(gui_log) do
    if w[4] == y and w[1] == "image" and not w[2]:find("hit_area", 1, true) then found[#found + 1] = w[2]:match("([%w_]+)%.png$") .. "@" .. w[3] - label[3]
    elseif w[4] == y - 2 + 5 and w[1] == "text" and w[2] ~= "Containers:" then found[#found + 1] = w[2] .. "@" .. w[3] - label[3] .. (hex(w.color) ~= "ffffff" and ("#" .. hex(w.color)) or "") end
  end
  return table.concat(found, " ")
end
-- the large picture of a Mix page: whose outline it is, and how many of whose rows
local function large()
  local outline, rows, whose = nil, 0, nil
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w.sy == 3 and w[2]:find("_outline", 1, true) then outline = w end
    local kind = w[1] == "image" and w[2]:match("rows/(%a+)_%d+%.png$")
    if kind then rows, whose = rows + 1, kind end
  end
  return outline, outline and outline[2]:match("([%w_]+)%.png$"), whose, rows
end
local GREY = hex(PC.widgets.DIM)

PC.panel_parts.usual.w = 420
globals["potion_cellar_amounts"] = "oil=1000;water=658"
globals["potion_cellar_empties"] = "2,1"
settings["potion_cellar.page"] = "store"
tap(KEY_CELLAR)
step(2)

-- No jar: a grey 0 -------------------------------------------------------------------------------
-- (every container is on the line, also the ones there is none of: asked for in play. After
-- the jars the beer bottles, the alchemist's flasks and the cocktails: tests/containers.lua.
-- On the Store Items page each keeps room after its number for what storing would add, so
-- they are 52 apart there, 38 on the Mix pages)
local REST = " bottle_outline@215 bottle@215 x0@235#" .. GREY .. " alchemist_outline@267 potion_alchemist@267 x0@287#" .. GREY .. " flask_outline@319 potion@319 x0@339#" .. GREY
local MIX_REST = " bottle_outline@135 bottle@135 x0@155#" .. GREY .. " alchemist_outline@173 potion_alchemist@173 x0@193#" .. GREY .. " flask_outline@211 potion@211 x0@231#" .. GREY
check(empties_drawn() == "flask_outline@59 potion@59 x2@79 pouch_outline@111 pouch@111 x1@131 jar_outline@163 jar@163 x0@183#" .. GREY .. REST, "the Store Items page, no jar in the cellar: the flasks and the pouches, and the jars with a grey x0: " .. empties_drawn())
check(PC.empties.jar == 0, "(a run saved before there were jars has none)")

-- A jar stored -------------------------------------------------------------------------------------
-- (as the game makes one: its flask with the jar's picture, here holding oil)
local jar = make_container("flask", { oil = 250 }, { sprite = "data/ui_gfx/items/jar.png" })
local potion = make_container("flask", { water = 100 })
step(2)
printed = {}
press_store("Store All Items")
check(not EntityGetIsAlive(jar) and not EntityGetIsAlive(potion), "Store All Items: the jar is taken as the flask is, not kept whole")
check(PC.amounts.oil == 1250 and PC.amounts.water == 758, "what it held is added to the amounts")
check(PC.empties.jar == 1 and PC.empties.flask == 3, "and it is one more empty jar, not one more empty flask")
check(globals["potion_cellar_empties"] == "3,1,1", "saved with the run, after the flasks and the pouches: " .. tostring(globals["potion_cellar_empties"]))
check(printed[#printed] == "Potion Cellar: 2 items stored", "(with the message of several items)")
step(2)
check(empties_drawn() == "flask_outline@59 potion@59 x3@79 pouch_outline@111 pouch@111 x1@131 jar_outline@163 jar@163 x1@183" .. REST, "the count has the jars now, after the pouches, with the jar's picture: " .. empties_drawn())
local held_jar = make_container("flask", {}, { sprite = "data/ui_gfx/items/jar.png" })
hold(held_jar); step(2)
printed = {}
press_store("Store Jar")
check(PC.empties.jar == 2 and printed[#printed] == "Potion Cellar: jar stored", "Store Jar, an empty jar held: one more, with a message of its own: " .. tostring(printed[#printed]))
-- a jar holding a material the list hasn't is kept whole, as such a flask is
local odd = make_container("flask", { fire = 5 }, { sprite = "data/ui_gfx/items/jar.png" })
step(2); press_store("Store All Items")
check(EntityGetIsAlive(odd) and not carried(odd) and PC.empties.jar == 2 and PC.amounts.fire == nil, "a jar holding a material the list hasn't: kept whole, as such a flask is")

-- The Mix Potions page -----------------------------------------------------------------------------
PC.set_page("mix_flask"); step(3)
check(empties_drawn() == "flask_outline@59 potion@59 x3@79 jar_outline@97 jar@97 x2@117#" .. GREY .. MIX_REST, "Mix Potions: the flasks and the jars; the flask is what a new potion is made in, the jars' number grey: " .. empties_drawn())
local outline, whose, rows_of, rows = large()
check(whose == "flask_outline" and rows_of == "flask", "the large picture is the flask")
PC.set_picked(PC.substance_of("water"), 300); step(2)
-- the mouse on the jar
local label = drawn("text", "Containers:")
local jar_x, jar_y = label[3] + 97 + 8, label[4] + 3
mouse_at_ui(jar_x, jar_y); step(2)
check(empties_drawn():find("x2@117#" .. hex(PC.widgets.VIEW), 1, true), "the mouse on the jar: its number is lit")
press_at(jar_x, jar_y)
check(empties_drawn() == "flask_outline@59 potion@59 x3@79#" .. GREY .. " jar_outline@97 jar@97 x2@117" .. MIX_REST, "a press on it: the jar is chosen, the flasks' number grey now: " .. empties_drawn())
outline, whose, rows_of, rows = large()
check(whose == "jar_outline" and rows_of == "jar" and rows >= 12, "the large picture is the jar, in its rows: " .. tostring(whose) .. ", " .. tostring(rows) .. " of " .. tostring(rows_of))
mouse_at_ui(outline[3] + 20, outline[4] + 20); step(2)
local tooltip
for _, w in ipairs(gui_log) do if w[1] == "tooltip" then tooltip = w end end
check(tooltip and tooltip[2] == "New jar", "its tooltip says a new jar: " .. tostring(tooltip and tooltip[2]))
-- made
printed = {}
local loaded = #entities_loaded
press_at(outline[3] + 20, outline[4] + 20)
local made = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(#entities_loaded == loaded + 1 and entities_loaded[#entities_loaded] == "mods/potion_cellar/files/entities/jar_empty.xml", "a press on the picture: the mod's empty jar is made, once")
check(carried(made) and sprite(made) == "data/ui_gfx/items/jar.png" and contents(made) == "water=300", "and given to the player: a jar, holding what was picked: " .. contents(made))
check(PC.empties.jar == 1 and PC.empties.flask == 3 and PC.amounts.water == 458, "the cellar has one empty jar fewer, the same flasks, and that much less water")
check(printed[#printed] == "Potion Cellar: jar made" and globals["potion_cellar_empties"] == "3,1,1", "with a message, and saved: " .. tostring(printed[#printed]))
-- the last jar
press_at(outline[3] + 20, outline[4] + 20)
local last = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(last ~= made and sprite(last) == "data/ui_gfx/items/jar.png" and PC.empties.jar == 0, "a second press: the last jar")
check(globals["potion_cellar_empties"] == "3,1", "no jar left: the run's value is as it was before there were jars: " .. tostring(globals["potion_cellar_empties"]))
step(2)
check(empties_drawn() == "flask_outline@59 potion@59 x3@79 jar_outline@97 jar@97 x0@117#" .. GREY .. MIX_REST, "the jars have a grey 0 again, and the flask is what a new potion is made in: " .. empties_drawn())
outline, whose, rows_of = large()
check(whose == "flask_outline" and rows_of == "flask", "the large picture is the flask again")
loaded = #entities_loaded
press_at(outline[3] + 20, outline[4] + 20)
check(entities_loaded[#entities_loaded] == "data/entities/items/pickup/potion_empty.xml" and PC.empties.flask == 2, "and a press makes a flask")

-- A choice only where there is one -------------------------------------------------------------------
-- (the flask chosen again by a press on it, with a jar there)
EntityKill(made); EntityKill(last); step(2)
PC.empties.jar = 1; PC.choose_container("flask", "jar"); step(2)
check(large() and select(2, large()) == "jar_outline", "(a jar in the cellar and chosen)")
label = drawn("text", "Containers:")
press_at(label[3] + 59 + 8, label[4] + 3)
check(select(2, large()) == "flask_outline" and empties_drawn():find("x1@117#" .. GREY, 1, true), "a press on the flask: the flask again")
-- with no empty flask the jar isn't used unless it is chosen
PC.empties.flask = 0; step(2)
check(select(2, large()) == "flask_outline" and PC.can_make(PLAYER, "flask") == nil, "no empty flask and the jar not chosen: nothing is made in the jar by itself")
PC.set_page("mix_pouch"); step(3)
check(empties_drawn() == "pouch_outline@59 pouch@59 x1@79", "Mix Powders: the pouches alone: " .. empties_drawn())
PC.set_page("store"); step(3)
check(empties_drawn():find("jar@163 x1@183 bottle", 1, true) and empties_drawn():find("pouch@111 x1@131 jar", 1, true), "the Store Items page: the jars counted, the number of every one there is some of white, nothing to choose: " .. empties_drawn())
local before = PC.chosen_container.flask
label = drawn("text", "Containers:")
press_at(label[3] + 125 + 8, label[4] + 3)
check(PC.chosen_container.flask == before, "and a press on the jar there chooses nothing")

-- A run saved with jars ------------------------------------------------------------------------------
globals["potion_cellar_empties"] = "4,2,3"
PC.load_cellar()
check(PC.empties.flask == 4 and PC.empties.pouch == 2 and PC.empties.jar == 3, "the run's value with a third number: so many jars")
io.write("\nall checks passed\n")
