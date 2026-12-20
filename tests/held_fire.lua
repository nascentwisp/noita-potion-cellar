-- A fire button held as the cellar opens (seen in play: the wand, or the flask, went on
-- firing with the cellar open, where the inventory opening stops it). The unseen square
-- under the mouse takes only a click that begins on it. So while that button stays held the
-- mod keeps it from the game, and only it: the player's controls stay on and the other
-- buttons reach the game. It ends when the button is let go or the cellar closes.
--
-- The game's side is written here as it was read in the game's program: each frame the
-- controls shift what a button is into its delay line (mButtonDownDelayLineFire and the
-- others) and give the button's field the bit that is input_latency_frames old.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local f = comps[CONTROLS].f
f.input_latency_frames = 0
local LINES = { Fire = "mButtonDownDelayLineFire", Fire2 = "mButtonDownDelayLineFire2", Right = "mButtonDownDelayLineRight" }
for _, line in pairs(LINES) do f[line] = 0 end
local held = {}            -- the buttons the player holds: Fire, Fire2, Right
local fired, walked = 0, 0 -- the frames the game had the fire button, and the walking one, as down
local function game_controls()
  if not f.enabled then return end
  for button, line in pairs(LINES) do
    f[line] = (f[line] * 2 + (held[button] and 1 or 0)) % 2 ^ 32
    f["mButtonDown" .. button] = math.floor(f[line] / 2 ^ f.input_latency_frames) % 2 == 1
  end
  if f.mButtonDownFire or f.mButtonDownFire2 then fired = fired + 1 end
  if f.mButtonDownRight then walked = walked + 1 end
end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; game_controls(); OnWorldPostUpdate(); end_of_frame() end end
local function log() return globals["potion_cellar_debug_log"] or "" end
local function hold_value() return globals["potion_cellar_fire_held"] or "" end

-- Held as the cellar opens ------------------------------------------------------------------------
step(2)
held.Fire, held.Right = true, true; step(5)
check(fired == 5 and walked == 5 and f.input_latency_frames == 0, "the cellar closed: a held fire button fires, and the mod has written nothing")
tap(KEY_CELLAR); step()
check(PC.cellar_open, "(the cellar's key, the fire button still held)")
fired, walked = 0, 0; step(30)
check(fired == 0, "the cellar open: the fire button held since before reaches the game in no frame (it did in " .. fired .. " of 30)")
check(walked >= 29 and f.enabled == true, "the walking button held with it goes on reaching the game, the controls on (" .. walked .. " of 30 frames)")
check(hold_value() == "1", "the run has it written down that the mod holds the button back")
check(log():find("the game's input delay reads 1, its fire button not down", 1, true), "and the log says what the game made of it")
-- (let go: the game has the button again, but the square is under the mouse for a new click)
held.Fire = nil; step(2)
check(f.input_latency_frames == 0 and hold_value() == "", "the button let go: the game's input delay is as it was, nothing left written down")
local line_before = f.mButtonDownDelayLineFire
held.Fire = true; fired = 0; step(3)
check(fired == 3 and f.mButtonDownDelayLineFire ~= 0 and line_before == 0, "after that the mod writes none of it (a fire button on a key fires, as with the inventory open)")
held.Fire = nil; step(2)
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and f.input_latency_frames == 0, "(closed)")

-- Not held ----------------------------------------------------------------------------------------
held.Right = true
tap(KEY_CELLAR); step(5)
check(PC.cellar_open and f.input_latency_frames == 0 and hold_value() == "", "opened with no fire button held: nothing of the controls is written")
tap(KEY_CELLAR); step(2)

-- The cellar closed while it is held ----------------------------------------------------------------
held.Fire = true; step(2)
tap(KEY_CELLAR); step(3)
check(PC.cellar_open and f.input_latency_frames == 1, "(opened with the fire button held)")
tap(KEY_CELLAR); step()
fired = 0; step(3)
check(PC.cellar_open == false and f.input_latency_frames == 0 and hold_value() == "" and fired == 3, "the cellar closed with the button still held: the game has it again, as when the inventory closes")
held.Fire = nil; step(2)

-- The second fire button ----------------------------------------------------------------------------
held.Fire2 = true; step(2)
tap(KEY_CELLAR); step()
fired = 0; step(10)
check(fired == 0, "the second fire button, held as the cellar opens, is held back the same")
held.Fire2 = nil; step(2)
check(f.input_latency_frames == 0, "(let go)")
tap(KEY_CELLAR); step(2)

-- The inventory opened while it is held -------------------------------------------------------------
held.Fire = true; step(2)
tap(KEY_CELLAR); step(3)
inventory_open = true; step(2)
check(PC.cellar_open == false and f.input_latency_frames == 0 and hold_value() == "", "the inventory opened meanwhile: the cellar closes and the mod holds nothing back")
inventory_open = false; held.Fire = nil; step(2)

-- An input delay that is not the mod's ----------------------------------------------------------------
f.input_latency_frames = 5
held.Fire = true; step(8)
tap(KEY_CELLAR); step(4)
check(PC.cellar_open and f.input_latency_frames == 5 and hold_value() == "", "an input delay something else has set is left as it is")
held.Fire = nil; step(8)
tap(KEY_CELLAR); step(2)
f.input_latency_frames = 0
for _, line in pairs(LINES) do f[line] = 0 end

-- A run saved meanwhile -------------------------------------------------------------------------------
held.Fire = true; step(2)
tap(KEY_CELLAR); step(3)
check(f.input_latency_frames == 1 and hold_value() == "1", "(held back)")
-- (the game saved and started again on that run: the player's controls are as they were saved)
save_and_reopen()
restart_mod()
print = function() end
held = {}
step(2)
check(f.input_latency_frames == 0 and hold_value() == "", "a run saved while the button was held back: loaded, the game's input delay is 0 again")
io.write("\nall checks passed\n")
