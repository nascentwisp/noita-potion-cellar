-- The game's other flasks (asked for in play): the beer bottle it makes at midsummer, the flask
-- an alchemist throws and the cocktail a fire Hiisi throws are containers as the jar is
-- (tests/jar.lua): a stored one is poured into the cellar and is one more empty one of its
-- own, the cellar says nothing of them while it has none, and on Mix Potions one can be
-- chosen for the new potion. They don't all hold what a flask holds: an alchemist's flask
-- holds half, a cocktail 401, and with one of them chosen a full one is what that one holds.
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
local function item(e) return comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f end
local function press_at(x, y)
  mouse_at_ui(x, y); step()
  mouse_down = true; step(); mouse_down = false; step()
  mouse_at_ui(20, 300); step()
end
-- the line "Containers:": each picture and number on it, and a number's colour when it
-- isn't white; where each number is, by the picture before it
local function empties_drawn()
  local label = drawn("text", "Containers:")
  local found, places, y, last = {}, {}, label[4] + 2 - 5, nil
  for _, w in ipairs(gui_log) do
    if w[4] == y and w[1] == "image" and not w[2]:find("hit_area", 1, true) then
      last = w[2]:match("([%w_]+)%.png$")
      if not last:find("_outline", 1, true) then found[#found + 1] = last end
    elseif w[4] == y - 2 + 5 and w[1] == "text" and w[2] ~= "Containers:" then
      found[#found] = found[#found] .. " " .. w[2] .. (hex(w.color) ~= "ffffff" and ("#" .. hex(w.color)) or "")
      places[#found] = { w[3] - 10, w[4] + 1 }
    end
  end
  return table.concat(found, ", "), places
end
-- the containers on that line whose picture is faded
local function faded()
  local found, y = {}, drawn("text", "Containers:")[4] + 2 - 5
  for _, w in ipairs(gui_log) do
    if w[4] == y and w[1] == "image" and not w[2]:find("hit_area", 1, true) and not w[2]:find("_outline", 1, true) and w[5] < 1 then found[#found + 1] = w[2]:match("([%w_]+)%.png$") end
  end
  return table.concat(found, ", ")
end
-- the tooltips on that line: each one's two parts, once
local function tips()
  local found, has = {}, {}
  for _, w in ipairs(gui_log) do
    if w[1] == "tooltip" and not has[w[2]] and not w[2]:find("^New ") and not w[2]:find("^The cellar") and not w[2]:find("^You") then
      has[w[2]] = true
      found[#found + 1] = w[2] .. (w[3] ~= "" and (" / " .. w[3]) or "")
    end
  end
  return table.concat(found, ", ")
end
local function large()
  local outline, whose = nil, nil
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w.sy == 3 and w[2]:find("_outline", 1, true) then outline = w end
    whose = w[1] == "image" and w[2]:match("rows/(%a+)_%d+%.png$") or whose
  end
  return outline, outline and outline[2]:match("([%w_]+)%.png$"), whose
end
local function mix_percent()
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^%d+%%$") and w.z and w.z <= -1100 then return w[2] end end
end
local GREY = hex(PC.widgets.DIM)

PC.panel_parts.usual.w = 420
globals["potion_cellar_amounts"] = "oil=1000;water=2000"
globals["potion_cellar_empties"] = "2,1"
settings["potion_cellar.page"] = "store"
tap(KEY_CELLAR)
step(2)

-- Stored -------------------------------------------------------------------------------------------
-- (as the game makes them: the bottle with no tag of the flask's; the alchemist's flask
-- holding twice what its size says; the cocktail with the flask's picture and a name of its own)
local bottle = make_container("flask", { water = 500 }, { sprite = "data/items_gfx/beer_bottle.png", no_tag = true })
local thrown = make_container("flask", { water = 1000 }, { sprite = "data/ui_gfx/items/potion_alchemist.png" })
local cocktail = make_container("flask", { oil = 200 }, { name = "$item_cocktail", no_tag = true })
check(empties_drawn() == "potion x2, pouch x1, jar x0#" .. GREY .. ", bottle x0#" .. GREY .. ", potion_alchemist x0#" .. GREY .. ", potion x0#" .. GREY, "none of them in the cellar: every container is on the line all the same, the ones there is none of with a grey x0: " .. empties_drawn())
check(faded() == "jar, bottle, potion_alchemist, potion", "and their pictures faded: " .. faded())
check(tips() == "Potion Flask, Powder Pouch, Jar, Beer Bottle, Alchemist's Flask / Holds 50% of a potion, Cocktail Flask / Holds 40% of a potion", "each with a tooltip, its name, and how much it holds when that isn't a flask's: " .. tips())
step(2)

-- What storing would add (asked for in play) -----------------------------------------------------
-- The mouse on a Store button: after each container's number, in green, how many more empty
-- ones storing would give; the line doesn't move for it (its room is always kept).
local GREEN = "73ff73"
local before_line, before_places = empties_drawn()
check(not before_line:find("+", 1, true), "the mouse elsewhere: no green numbers")
hover_store("Store Beer Bottle")
local line, places = empties_drawn()
check(line == "potion x2, pouch x1, jar x0#" .. GREY .. ", bottle x0#" .. GREY .. " +1#" .. GREEN .. ", potion_alchemist x0#" .. GREY .. ", potion x0#" .. GREY,
  "the mouse on the beer bottle's button: +1 after the beer bottles' number, in green: " .. line)
local plus, number
for _, w in ipairs(gui_log) do
  if w[1] == "text" and w[2] == "+1" then plus = w elseif w[1] == "text" and not plus then number = w end
end
check(number[2] == "x0" and plus[3] == number[3] + 10 + 4 and plus[4] == number[4], "right after the beer bottles' number, the padding between")
check(places[5][1] == before_places[5][1], "the containers after it where they were")
hover_store("Store All Items")
line = empties_drawn()
check(line == "potion x2, pouch x1, jar x0#" .. GREY .. ", bottle x0#" .. GREY .. " +1#" .. GREEN .. ", potion_alchemist x0#" .. GREY .. " +1#" .. GREEN .. ", potion x0#" .. GREY .. " +1#" .. GREEN,
  "on Store All Items: +1 for each of the three it would take: " .. line)
local flask2 = make_container("flask", { water = 100 })
local flask3 = make_container("flask", {})
step(2)
line = empties_drawn()
check(line:find("^potion x2 %+2#" .. GREEN .. ", pouch x1, ") ~= nil, "two flasks more carried: +2 after the flasks' number: " .. line)
mouse_at_ui(20, 300); step(2)
check(empties_drawn() == before_line, "the mouse off the buttons: as before")
press_store("Store All Items", true)
check(PC.empties.flask == 4 and PC.empties.bottle == 1, "(stored: the two flasks and the others)")
PC.empties.flask = 2; PC.amounts.water = 2000
local bottle = make_container("flask", { water = 500 }, { sprite = "data/items_gfx/beer_bottle.png", no_tag = true })
local thrown = make_container("flask", { water = 1000 }, { sprite = "data/ui_gfx/items/potion_alchemist.png" })
local cocktail = make_container("flask", { oil = 200 }, { name = "$item_cocktail", no_tag = true })
PC.empties.bottle, PC.empties.alchemist, PC.empties.cocktail, PC.amounts.oil = 0, 0, 0, 1000
step(2)

printed = {}
press_store("Store All Items", true)
check(not EntityGetIsAlive(bottle) and not EntityGetIsAlive(thrown) and not EntityGetIsAlive(cocktail), "Store All Items: a beer bottle, an alchemist's flask and a cocktail are taken as the flask is")
check(PC.amounts.water == 3500 and PC.amounts.oil == 1200, "what they held is added to the amounts")
check(PC.empties.bottle == 1 and PC.empties.alchemist == 1 and PC.empties.cocktail == 1 and PC.empties.flask == 2 and PC.empties.jar == 0, "and each is one more empty one of its own")
check(globals["potion_cellar_empties"] == "2,1,0,1,1,1", "saved with the run, in the containers' order: " .. tostring(globals["potion_cellar_empties"]))
step(2)
line = empties_drawn()
check(line == "potion x2, pouch x1, jar x0#" .. GREY .. ", bottle x1, potion_alchemist x1, potion x1", "the count has them now, each with its picture (the cocktail's is the flask's, as in the game): " .. line)
check(faded() == "jar", "only the jar is still faded: " .. faded())
local one = make_container("flask", {}, { name = "$item_cocktail", no_tag = true })
hold(one); step(2)
printed = {}
local its = store_button("Store Cocktail Flask")
check(its and its.picture and its.picture[2]:find("flask_outline", 1, true) and its.picture.sx == 2, "a cocktail's button: Store and the container's name, with its picture twice the list's size")
press_store("Store Cocktail Flask", true)
check(PC.empties.cocktail == 2 and printed[#printed] == "Potion Cellar: cocktail flask stored", "a press on it: one more, with a message of its own: " .. tostring(printed[#printed]))
-- a plain flask without the flask's tag and without the cocktail's name is neither
local odd = make_container("flask", { water = 10 }, { no_tag = true })
step(2); press_store("Store All Items", true)
check(EntityGetIsAlive(odd) and not carried(odd) and PC.empties.flask == 2 and PC.empties.cocktail == 2, "a thing with the flask's picture that is neither the flask nor the cocktail is kept whole")

-- Mix Potions: the alchemist's flask holds half -------------------------------------------------------
-- (the game makes one holding 1000, its 200%; a new one takes its 500 and no more: chosen in play)
PC.set_page("mix_flask"); step(3)
local places
line, places = empties_drawn()
check(line == "potion x2, jar x0#" .. GREY .. ", bottle x1#" .. GREY .. ", potion_alchemist x1#" .. GREY .. ", potion x2#" .. GREY, "Mix Potions: the flask and the four, the flask chosen: " .. line)
press_at(places[2][1], places[2][2])
check(PC.container_for("flask") == "flask" and empties_drawn() == line, "a press on the jar, of which there is none: nothing is chosen")
PC.set_picked(PC.substance_of("water"), 300)
PC.set_picked(PC.substance_of("oil"), 700)
step(2)
check(mix_percent() == "100%", "(water 300 and oil 700 picked: a full flask)")
press_at(places[4][1], places[4][2])
line = empties_drawn()
check(line == "potion x2#" .. GREY .. ", jar x0#" .. GREY .. ", bottle x1#" .. GREY .. ", potion_alchemist x1, potion x2#" .. GREY, "a press on the alchemist's flask: it is chosen: " .. line)
check(select(2, large()) == "alchemist_outline" and select(3, large()) == "alchemist", "the large picture is the alchemist's flask")
check(PC.picked.flask.water == 300 and PC.picked.flask.oil == 200, "what is picked is cut to the 500 it holds, the last added first: water " .. tostring(PC.picked.flask.water) .. ", oil " .. tostring(PC.picked.flask.oil))
check(globals["potion_cellar_picked"] == "flask:water=300;flask:oil=200", "and saved so: " .. tostring(globals["potion_cellar_picked"]))
check(mix_percent() == "100%", "that is a full one: the Mix button says 100%")
check(drawn("text", "60/700%") and drawn("text", "40/240%"), "the list's numbers are of this container: water 60 of 700%, oil 40 of 240%")
check(PC.pick_max(PC.substance_of("oil")) == 200, "no more can be picked than it holds")
local outline = large()
printed = {}
press_at(outline[3] + 20, outline[4] + 20)
local made = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "mods/potion_cellar/files/entities/alchemist_empty.xml" and item(made).ui_sprite == "data/ui_gfx/items/potion_alchemist.png", "a press on the picture: the mod's empty alchemist's flask is made")
check(contents(made) == "oil=200;water=300" and PC.empties.alchemist == 0 and printed[#printed] == "Potion Cellar: alchemist's flask made", "holding the 500 picked, with its message: " .. contents(made))
step(2)
check(select(2, large()) == "flask_outline" and mix_percent() == "50%", "none left: the flask again, and what is picked is half a flask now: " .. tostring(mix_percent()))
check(PC.pick_max(PC.substance_of("oil")) == 700, "(and a flask's worth can be picked again)")
EntityKill(made); step(2)

-- The cocktail: made from the game's own file, which comes holding something --------------------------
line, places = empties_drawn()
check(line == "potion x2, jar x0#" .. GREY .. ", bottle x1#" .. GREY .. ", potion_alchemist x0#" .. GREY .. ", potion x2#" .. GREY, "(the alchemist's flask has a 0 on the line now: " .. line .. ")")
press_at(places[5][1], places[5][2])
check(select(2, large()) == "flask_outline" and select(3, large()) == "flask" and PC.container_for("flask") == "cocktail", "the cocktail chosen: the large picture is the flask's, as the game shows a cocktail")
check(PC.picked.flask.water == 300 and PC.picked.flask.oil == 101, "what is picked is cut to its 401")
outline = large()
printed = {}
press_at(outline[3] + 20, outline[4] + 20)
made = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "data/entities/projectiles/cocktail.xml" and item(made).item_name == "$item_cocktail" and not EntityHasTag(made, "potion"), "a press: the game's cocktail is made")
check(contents(made) == "oil=101;water=300", "what it came holding is taken out, and it holds what was picked: " .. contents(made))
check(PC.empties.cocktail == 1 and printed[#printed] == "Potion Cellar: cocktail flask made" and GlobalsGetValue("potion_cellar_debug_log", ""):find("came holding 401: emptied", 1, true), "one fewer, with its message; the log says what was taken out")
EntityKill(made); step(2)

-- The beer bottle: a flask's worth, in its own picture -------------------------------------------------
line, places = empties_drawn()
press_at(places[3][1], places[3][2])
check(select(2, large()) == "bottle_outline" and select(3, large()) == "bottle" and PC.container_for("flask") == "bottle", "the beer bottle chosen: the large picture is the bottle, in its rows")
PC.set_picked(PC.substance_of("oil"), 700); step(2)
check(PC.picked.flask.oil == 700 and mix_percent() == "100%", "it holds what a flask holds")
outline = large()
press_at(outline[3] + 20, outline[4] + 20)
made = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "mods/potion_cellar/files/entities/bottle_empty.xml" and item(made).ui_sprite == "data/items_gfx/beer_bottle.png" and contents(made) == "oil=700;water=300", "a press: the mod's empty beer bottle, holding what was picked: " .. contents(made))
check(globals["potion_cellar_empties"] == "2,1,0,0,0,1", "saved: the cocktail left is the last of the run's numbers: " .. tostring(globals["potion_cellar_empties"]))

-- Elsewhere a full one is still a flask ----------------------------------------------------------------
PC.empties.alchemist = 1; PC.choose_container("flask", "alchemist"); step(2)
PC.set_page("view"); PC.set_box("show_unowned", false); step(3)
check(PC.amounts.water == 2600 and PC.amounts.oil == 199 and drawn("text", "260%") and drawn("text", "20%") and not drawn("text", "520%"),
  "the View Items page with the alchemist's flask chosen on Mix Potions: the substances' numbers are of a flask (water 2600: 260%, oil 199: 20%)")
check(PC.holds("flask") == 1000 and PC.holds("pouch") == 1500, "(what a flask and a pouch hold, off the Mix pages)")

-- A narrow panel: the containers go on on a next line ----------------------------------------------------
-- (on the Store Items page each is a picture's 16, 4, its number's 10, and the room for what
-- storing would add, 4 and 10; 8 between two; the first 4 after the label's 55)
PC.set_page("store"); step(2)
local function first_button_y()
  local y
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[2] == PC.widgets.WHITE_PIXEL and w[6] >= 2300 and w[6] < 2400 and (w[6] - 2300) % 20 == 0 then y = math.min(y or w[4], w[4]) end
  end
  return y
end
local function pictures()
  local found = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[6] and w[6] >= PC.widgets.ID.EMPTY and w[6] < PC.widgets.ID.EMPTY + 36 and (w[6] - PC.widgets.ID.EMPTY) % 6 == 1 then found[#found + 1] = w end
  end
  return found
end
PC.panel_parts.usual.w = 420; step(3)
local wide = pictures()
check(#wide == 6 and wide[6][4] == wide[1][4], "a wide panel: the six containers on one line")
check(first_button_y() == wide[1][4] + 16 + 4, "and the Store buttons the padding under them")
PC.panel_parts.usual.w = 160; step(3)
local narrow, label_now = pictures(), drawn("text", "Containers:")
local part_w = PC.ui.top_w or 0
local EACH = 44
check(part_w < 59 + 6 * EACH + 5 * 8, "(a panel whose part hasn't room for the six on a line: " .. tostring(part_w) .. ")")
local lines, fits = 1, true
for i = 2, 6 do
  local same_line = narrow[i][4] == narrow[i - 1][4]
  if not same_line then
    lines = lines + 1
    -- a next line begins under the first container, 20 lower, and only where the next one had no room
    fits = fits and narrow[i][3] == narrow[1][3] and narrow[i][4] == narrow[i - 1][4] + 20 and narrow[i - 1][3] + EACH + 8 + EACH > label_now[3] + part_w
  else
    fits = fits and narrow[i][3] == narrow[i - 1][3] + EACH + 8 and narrow[i][3] + EACH <= label_now[3] + part_w
  end
end
check(lines > 1 and fits, "the ones that don't fit go on on a next line, from under the first, each line as full as the width allows: " .. lines .. " lines")
check(first_button_y() == narrow[6][4] + 16 + 4, "and the Store buttons the padding under the last of them")
PC.panel_parts.usual.w = nil; step(3)
io.write("\nall checks passed\n")
