-- What a flask can come to hold that nothing takes up from the world (asked for in play, when
-- a flask of lava and Greed Cursed Liquid had turned to cursed rock): the game runs its
-- reactions inside a flask, so the list has every material those can make of the liquids,
-- powders and gases, by the game's files: the solids, as rock, under the box "Solids", and
-- the fires under "Fire", both unticked to begin with. They are substances as the others
-- are: stored from a flask, told apart with the dash, the ones alike as one line, and picked
-- on Mix Potions (not on Mix Powders: a pouch runs no reactions). A material that neither the
-- game's lists nor the reactions give gets a line once a carried flask is read holding it (a
-- page with the Store buttons, or a store), so no flask of the game's own look is kept whole
-- for what it holds.
-- (The materials and the reactions are this test's own.)
dofile("tests/support/stubs.lua")
game_material("lava", "lava", "liquids")
game_material("ice", "ice", "sands")
game_material("steam", "steam", "gases")
-- (none of the game's three lists gives these)
game_material("rock_static", "rock")
game_material("ice_static", "ice")
game_material("rock_poison", "poisonous rock")
game_material("rock_toxic", "toxic rock")
game_material("rock_hard", "dense rock")
game_material("wood", "wood")
game_material("fire_blue", "fire")
game_material("spark", "spark")
game_material("goo", "mystery goo")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" tags="[water]" density="1" />
  <CellData name="oil" density="2" />
  <CellData name="lava" tags="[lava]" density="3" />
  <CellData name="ice" liquid_sand="1" density="4" />
  <CellData name="steam" cell_type="gas" density="5" />
  <CellData name="rock_static" liquid_static="1" density="6" />
  <CellData name="ice_static" liquid_static="1" density="7" />
  <CellData name="rock_poison" liquid_static="1" density="8" > <Graphics color="ff00ff00" /> </CellData>
  <CellDataChild _parent="rock_poison" name="rock_toxic" > <Graphics color="ff00ee00" /> </CellDataChild>
  <CellData name="rock_hard" liquid_static="1" density="9" />
  <CellData name="wood" cell_type="solid" density="10" />
  <CellData name="fire" cell_type="fire" tags="[fire]" density="11" />
  <CellDataChild _parent="fire" name="fire_blue" > <Graphics color="ff0000ff" /> </CellDataChild>
  <CellData name="spark" cell_type="fire" tags="[fire]" density="12" />
  <!-- lava and anything with the water tag: rock and steam -->
  <Reaction probability="80" input_cell1="lava" input_cell2="[water]" output_cell1="rock_static" output_cell2="steam" />
  <!-- what was made reacts on -->
  <Reaction probability="10" input_cell1="rock_static" input_cell2="water" output_cell1="ice_static" output_cell2="rock_poison" />
  <Reaction probability="10" input_cell1="ice_static" input_cell2="oil" output_cell1="rock_toxic" output_cell2="oil" />
  <!-- a tag coming out that didn't go in: every material with it -->
  <Reaction probability="50" input_cell1="oil" input_cell2="lava" output_cell1="[fire]" output_cell2="lava" />
  <!-- one that needs air: a flask has none -->
  <Reaction probability="50" input_cell1="lava" input_cell2="air" output_cell1="rock_hard" output_cell2="air" />
  <!-- one that needs a material no flask comes to hold -->
  <Reaction probability="50" input_cell1="wood" input_cell2="water" output_cell1="rock_hard" output_cell2="water" />
</Materials>
]]
GlobalsSetValue("potion_cellar_amounts", "oil=300")
GlobalsSetValue("potion_cellar_empties", "1,0")
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
-- (the lines the boxes and the page leave, by name)
local function lines()
  local t = {}
  for _, s in ipairs(PC.substances_shown()) do if PC.listed(s) then t[#t + 1] = s.name end end
  return ", " .. table.concat(t, ", ") .. ","
end
local function has(name) return lines():find(", " .. name .. ",", 1, true) ~= nil end
local function contents(e)
  local c = comps[EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")].f.count_per_material_type
  local parts = {}
  for i, n in ipairs(c) do if n > 0 then parts[#parts + 1] = CellFactory_GetName(i - 1) .. "=" .. n end end
  table.sort(parts)
  return table.concat(parts, ";")
end
local function log() PC.flush_log(); return globals["potion_cellar_debug_log"] or "" end

tap(KEY_CELLAR)
step(2)

-- What the reactions make ------------------------------------------------------------------------
local made = table.concat(PC.reaction_products({ "water", "oil", "lava" }), ", ")
check(made == "fire, fire_blue, ice_static, rock_poison, rock_static, rock_toxic, spark, steam",
  "of water, oil and lava: rock and steam, what those react on to, and every fire; not what needs air or a material no flask holds: " .. made)
check(table.concat(PC.reaction_products({ "water", "oil" }), ", ") == "", "of water and oil alone: nothing")
check(PC.substance_of("rock_static") and PC.substance_of("rock_toxic") and PC.substance_of("spark") and not PC.substance_of("rock_hard") and not PC.substance_of("wood") and not PC.substance_of("goo"),
  "the list has them besides the game's liquids, powders and gases, and no other material")
local rock, fire = PC.substance_of("rock_static"), PC.substance_of("fire")
check(rock.kind == "solid" and rock.icon == "flask" and rock.name == "Rock" and PC.substance_of("rock_poison").kind == "solid", "a solid: what stays where it is in the world, drawn with the flask")
check(fire.kind == "fire" and fire.icon == "flask" and PC.substance_of("spark").kind == "fire" and PC.substance_of("fire_blue").kind == "fire", "a fire: what the game's files call one, drawn with the flask")
check(PC.substance_of("steam").kind == "gas" and PC.substance_of("lava").kind == "liquid" and PC.substance_of("ice").kind == "powder", "(what the game's lists give is as they say)")
check(log():find("7 of them solids and fires, which a flask can come to hold", 1, true), "the log says how many there are")

-- Their boxes --------------------------------------------------------------------------------------
check(PC.box("show_static") == false and PC.box("show_fire") == false and drawn("button", "[ ] Solids") and drawn("button", "[ ] Fire"),
  "the boxes Solids and Fire, unticked to begin with")
check(has("Lava") and has("Steam") and has("Ice") and not has("Rock") and not has("Ice - Static") and not has("Fire") and not has("Spark"), "unticked: no solid and no fire in the list: " .. lines())
click = { match = "[ ] Solids" }; step(2); click = nil
check(settings["potion_cellar.show_static"] == true and drawn("button", "[x] Solids") and has("Rock") and has("Ice - Static") and not has("Fire"), "Solids ticked: the solids: " .. lines())
check(drawn("text", "Rock") ~= nil, "(drawn in the list)")
click = { match = "[ ] Fire" }; step(2); click = nil
check(settings["potion_cellar.show_fire"] == true and has("Fire") and has("Spark"), "Fire ticked: the fires: " .. lines())
PC.set_box("show_liquids", false); PC.set_box("show_gases", false); PC.set_box("show_solids", false); PC.set_box("show_static", false); step(2)
check(lines() == ", Fire, Spark,", "Fire alone: only the fires, the ones alike as one line: " .. lines())
PC.set_box("show_static", true); PC.set_box("show_fire", false); step(2)
check(lines() == ", Ice - Static, Rock, Toxic Rock,", "Solids alone: only the solids, the ones alike as one line: " .. lines())

-- Told apart, and alike ------------------------------------------------------------------------------
PC.set_box("merge_display", false); PC.set_box("show_fire", true); step(2)
check(lines() == ", Fire, Fire - Blue, Ice - Static, Poisonous Rock, Rock, Spark, Toxic Rock,",
  "Merge Visual Variants unticked: each material a line; a name another has is told apart with the dash (the powder is Ice, the solid Ice - Static): " .. lines())
PC.set_box("merge_display", true); PC.set_box("show_liquids", true); PC.set_box("show_gases", true); PC.set_box("show_solids", true); step(2)

-- Stored from a flask ----------------------------------------------------------------------------------
local flask = make_container("flask", { lava = 300, rock_static = 200, fire = 5 })
step(2)
store_all()
check(not EntityGetIsAlive(flask) and PC.amounts.rock_static == 200 and PC.amounts.lava == 300 and PC.amounts.fire == 5 and PC.empties.flask == 2,
  "a flask holding rock and fire is poured in as any other: what it held in the amounts, and an empty flask more")

-- Picked on Mix Potions ----------------------------------------------------------------------------------
PC.set_page("mix_flask"); step(3)
check(has("Rock") and has("Fire") and has("Lava") and not has("Ice"), "Mix Potions: the solids and fires there is some of, with the liquids and gases, whatever the boxes say: " .. lines())
PC.set_picked(PC.substance_of("rock_static"), 200); PC.set_picked(PC.substance_of("fire"), 5)
local before = #ents[INV_QUICK].children
PC.make(PLAYER, "flask"); step(2)
local new = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(#ents[INV_QUICK].children == before + 1 and contents(new) == "fire=5;rock_static=200" and PC.amounts.rock_static == nil and PC.empties.flask == 1,
  "the new flask holds the rock and the fire picked: " .. contents(new))
PC.set_page("mix_pouch"); step(3)
check(not has("Rock") and not has("Fire") and not has("Lava"), "Mix Powders: none of them (a pouch runs no reactions): " .. lines())
PC.set_page("view"); step(3)
store_all()
check(PC.amounts.rock_static == 200 and PC.amounts.fire == 5, "(stored again)")

-- A material nothing here gave ---------------------------------------------------------------------------
local odd = make_container("flask", { water = 100, goo = 50 })
step(2)
check(not PC.substance_of("goo"), "(nothing reads what is carried on the Browse Cellar page)")
PC.set_page("retrieve"); step(3)
check(PC.substance_of("goo") and PC.substance_of("goo").name == "Mystery Goo" and PC.substance_of("goo").kind == "solid" and log():find("a material the list hadn't, given a line: goo", 1, true),
  "a carried flask holding a material neither the lists nor the reactions gave, once its Store button is drawn: the material has a line from then on, and the log says so")
check(PC.substance_of("rock_static") and PC.amounts.rock_static == 200 and PC.substance_of("rock_static").name == "Rock", "(the others are as they were)")
store_all()
check(not EntityGetIsAlive(odd) and PC.amounts.goo == 50, "and the flask is poured in as any other")
PC.set_page("view"); step(3)
check(has("Mystery Goo"), "its line is with the solids: " .. lines())
io.write("\nall checks passed\n")
