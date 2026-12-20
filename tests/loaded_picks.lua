-- What is picked for a new mixture is saved with the run, and what is read back is only what can
-- still be made: a material the game no longer has (a run carried on after a mod that added it
-- was switched off) isn't picked, and without "Infinite Cellar" no more of a material is
-- picked than the cellar holds (a run saved with the setting on, read with it off). What the
-- cellar holds of a material the game no longer has is kept as it is, never shown or used.
-- A run saved up to 1.0.0, when there were two mixtures (one for a new flask, one for a new
-- pouch, "flask:oil=100;pouch:sand=50"), is read as one, the flask's first, and no more of it
-- than the container chosen holds (the choice isn't saved: a flask's worth).
dofile("tests/support/stubs.lua")
GlobalsSetValue("potion_cellar_amounts", "gone_stuff=700;oil=300")
GlobalsSetValue("potion_cellar_empties", "2,1")
GlobalsSetValue("potion_cellar_picked", "flask:gone_stuff=500;flask:water=800;flask:oil=100")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
step(2)
check(not PC.infinite(), "(the setting is off)")
check(PC.picked.gone_stuff == nil, "a material the game no longer has isn't picked: " .. tostring(PC.picked.gone_stuff))
check(PC.amounts.gone_stuff == 700, "what the cellar holds of it is kept")
check(PC.picked.water == nil, "a material the cellar has none of isn't picked: " .. tostring(PC.picked.water))
check(PC.picked.oil == 100 and PC.picked_total() == 100, "what the cellar holds enough of is picked as saved: " .. tostring(PC.picked.oil) .. ", in all " .. PC.picked_total())
settings["potion_cellar.page"] = "mix"
tap(KEY_CELLAR); step(3)
local made = PC.make(PLAYER)
step(2)
check(PC.empties.flask == 1 and PC.amounts.oil == 200 and PC.amounts.gone_stuff == 700, "Mix gives a flask of what is picked: one empty flask and 100 oil fewer, the rest as it was")
check(globals["potion_cellar_picked"] == "oil=100", "and it is saved as one mixture, with no container before a material: " .. tostring(globals["potion_cellar_picked"]))

-- Two mixtures, as they were saved up to 1.0.0 -------------------------------------------------------
PC.add_amount("sand", 2000); PC.add_amount("water", 900); PC.save_cellar()
GlobalsSetValue("potion_cellar_picked", "flask:water=800;flask:oil=100;pouch:sand=1500;pouch:oil=50")
PC.load_cellar()
local order = {}
for i, p in ipairs(PC.picked_list()) do order[i] = p.id .. "=" .. p.amount end
check(table.concat(order, ";") == "water=800;oil=100;sand=100", "read as one mixture, the flask's first, a material once, cut to the flask's 1000: " .. table.concat(order, ";"))
GlobalsSetValue("potion_cellar_picked", "water=300;sand=200")
PC.load_cellar()
check(PC.picked.water == 300 and PC.picked.sand == 200 and PC.picked_total() == 500, "the value as it is saved now: read as it is")
io.write("\nall checks passed\n")
