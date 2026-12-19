-- What is picked for a new flask is saved with the run, and what is read back is only what can
-- still be made: a material the game no longer has (a run carried on after a mod that added it
-- was switched off) isn't picked, and without "Infinite Cellar" no more of a material is
-- picked than the cellar holds (a run saved with the setting on, read with it off). What the
-- cellar holds of a material the game no longer has is kept as it is, never shown or used.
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
check(PC.picked.flask.gone_stuff == nil, "a material the game no longer has isn't picked: " .. tostring(PC.picked.flask.gone_stuff))
check(PC.amounts.gone_stuff == 700, "what the cellar holds of it is kept")
check(PC.picked.flask.water == nil, "a material the cellar has none of isn't picked: " .. tostring(PC.picked.flask.water))
check(PC.picked.flask.oil == 100 and PC.picked_total("flask") == 100, "what the cellar holds enough of is picked as saved: " .. tostring(PC.picked.flask.oil) .. ", in all " .. PC.picked_total("flask"))
settings["potion_cellar.page"] = "mix_flask"
tap(KEY_CELLAR); step(3)
local made = PC.make(PLAYER, "flask")
step(2)
check(PC.empties.flask == 1 and PC.amounts.oil == 200 and PC.amounts.gone_stuff == 700, "Mix gives a flask of what is picked: one empty flask and 100 oil fewer, the rest as it was")
io.write("\nall checks passed\n")
