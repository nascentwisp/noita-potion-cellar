-- The camera while the cellar is open (seen in play: the world moved behind the panel as the
-- mouse did, which it doesn't with the inventory open). The mod has the player's
-- move_camera_with_aim off meanwhile; it adds what the aim added to the smoothed place as
-- the switch goes off, and makes the aiming vector nothing as it goes on again, so that the
-- camera glides and never jumps.
--
-- The game's side is written here as it was read in the game's program: each frame the
-- smoothed place goes a tenth of the way to the player; with move_camera_with_aim set the
-- aiming vector goes an eighth of the way to where the mouse points and the distance an
-- eighth of the way to its most, and the camera is the smoothed place plus the vector times
-- the distance (with a gamepad: plus the vector); with it off the camera is the smoothed
-- place, and the vector and the distance stand still. With the inventory open the vector
-- stands still too.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local f = comps[CAMERA].f
local player_at = { 100, 50 }   -- where the player is
local mouse = { 0.8, -0.5 }     -- where the mouse points, as the game's aiming vector has it
local MOST = 50                 -- the distance's most (a wand's)
local shown = { 0, 0 }          -- the camera's place
local function game_camera()
  local p, v = f.mSmoothedCameraPosition, f.mSmoothedAimingVector
  p = { p[1] + (player_at[1] - p[1]) * 0.1, p[2] + (player_at[2] - p[2]) * 0.1 }
  f.mSmoothedCameraPosition = p
  if f.move_camera_with_aim then
    local d = f.mHasGamepadControlsPrev and 1 or nil
    local aim = d and { mouse[1] * 75, mouse[2] * 75 } or mouse
    if not inventory_open then v = { v[1] + (aim[1] - v[1]) * 0.125, v[2] + (aim[2] - v[2]) * 0.125 } end
    f.mSmoothedAimingVector = v
    if not d then
      f.mCameraDistanceLerped = f.mCameraDistanceLerped + (MOST - f.mCameraDistanceLerped) * 0.125
      d = f.mCameraDistanceLerped
    end
    shown = { p[1] + v[1] * d, p[2] + v[2] * d }
  else
    shown = { p[1], p[2] }
  end
end
local most_step = 0             -- the camera's largest move in one frame since it was set to 0
local function step(n)
  for _ = 1, n or 1 do
    local before = { shown[1], shown[2] }
    frame_num = frame_num + 1; game_camera(); OnWorldPostUpdate(); end_of_frame()
    most_step = math.max(most_step, math.abs(shown[1] - before[1]), math.abs(shown[2] - before[2]))
  end
end
local function near(a, b, by) return math.abs(a - b) <= (by or 0.01) end
local function at(x, y, by) return near(shown[1], x, by) and near(shown[2], y, by) end
local function log() return globals["potion_cellar_debug_log"] or "" end
local function held() return globals["potion_cellar_camera_held"] or "" end

-- The cellar closed: the game's own camera -----------------------------------------------------------
step(200)
check(at(100 + 0.8 * 50, 50 - 0.5 * 50), "the cellar closed: the camera is the player's place and what the aim adds (40 right, 25 up)")
check(f.move_camera_with_aim == true and held() == "", "and the mod has written nothing")
mouse = { -0.6, 0.4 }; step(200)
check(at(100 - 30, 50 + 20), "the mouse moved: the camera follows it")

-- Opened -------------------------------------------------------------------------------------------
tap(KEY_CELLAR); most_step = 0; step()
check(PC.cellar_open and f.move_camera_with_aim == false and held() == "1", "the cellar opened: the camera is kept from following the aim, and the run has it written down")
step(10)
check(most_step <= 30 * 0.1 + 0.01, "the camera doesn't jump as it opens: its largest move in a frame is a tenth of what the aim added (" .. most_step .. ")")
step(200)
check(at(100, 50), "it settles on the player")
mouse = { 1, 1 }; most_step = 0; step(60)
check(most_step < 1e-6 and at(100, 50, 1e-6), "the mouse moved with the cellar open: the camera doesn't move at all")
player_at = { 160, 50 }; step(200)
check(at(160, 50), "the player walked: the camera follows the player")
check(log():find("camera: kept from following the aim (what the aim added: -30.0, 20.0)", 1, true), "the log says what was done, with what the aim added")

-- Closed -------------------------------------------------------------------------------------------
mouse = { -0.6, 0.4 }
tap(KEY_CELLAR); most_step = 0; step()
check(PC.cellar_open == false and f.move_camera_with_aim == true and held() == "", "the cellar closed: the camera follows the aim again, nothing left written down")
step(10)
check(most_step <= 36 * 0.125 + 0.01, "and doesn't jump: the aim starts from nothing, so the camera goes on from where it was (" .. most_step .. ")")
step(200)
check(at(160 - 30, 50 + 20), "then it is the game's own again")

-- Closed by the inventory opening ---------------------------------------------------------------------
tap(KEY_CELLAR); step(3)
check(f.move_camera_with_aim == false, "(opened)")
step(200)
check(at(160, 50), "(settled on the player)")
inventory_open = true; most_step = 0; step(2)
check(PC.cellar_open == false and f.move_camera_with_aim == true and held() == "", "the inventory opened meanwhile: the cellar closes and the camera is the game's again")
-- (seen in play: the camera went to where the mouse had pointed before the cellar opened)
mouse = { 1, 1 }; step(200)
check(most_step < 1e-6 and at(160, 50, 1e-6), "and stays where it is, on the player, for as long as the inventory is open (its largest move in a frame: " .. most_step .. ")")
mouse = { -0.6, 0.4 }; inventory_open = false; most_step = 0; step(200)
check(at(160 - 30, 50 + 20) and most_step <= 36 * 0.125 + 0.01, "the inventory closed: the camera turns to the mouse at the game's pace, with no jump (" .. most_step .. ")")

-- A switch that is off already ------------------------------------------------------------------------
f.move_camera_with_aim = false; step(200)
local place = { f.mSmoothedCameraPosition[1], f.mSmoothedCameraPosition[2] }
tap(KEY_CELLAR); step(5)
check(PC.cellar_open and held() == "" and f.mSmoothedCameraPosition[1] == place[1], "a camera something else keeps from the aim: opened, the mod writes nothing")
tap(KEY_CELLAR); step(5)
check(PC.cellar_open == false and f.move_camera_with_aim == false, "and closed, it is still off")
f.move_camera_with_aim = true; step(200)

-- A gamepad ---------------------------------------------------------------------------------------------
f.mHasGamepadControlsPrev = true; mouse = { 0.2, 0 }; step(200)
check(at(160 + 15, 50), "(a gamepad: the camera is the player's place and the vector, 15 right)")
tap(KEY_CELLAR); most_step = 0; step(10)
check(most_step <= 15 * 0.1 + 0.01, "a gamepad: what is added is the vector alone, and the camera doesn't jump (" .. most_step .. ")")
tap(KEY_CELLAR); most_step = 0; step(10)
check(most_step <= 15 * 0.1 + 0.01 and f.move_camera_with_aim == true, "nor as the cellar closes")
f.mHasGamepadControlsPrev = false; mouse = { -0.6, 0.4 }; f.mSmoothedAimingVector = { -0.6, 0.4 }; step(200)

-- Another player entity meanwhile ---------------------------------------------------------------------
tap(KEY_CELLAR); step(3)
check(f.move_camera_with_aim == false and held() == "1", "(opened)")
local first, first_camera = PLAYER, CAMERA
local other = new_entity("player")
add_comp(other, "Inventory2Component", { full_inventory_slots_x = 16, full_inventory_slots_y = 1 })
add_comp(other, "ControlsComponent", { enabled = true })
add_comp(other, "InventoryGuiComponent", { mActive = false, mBackgroundOverlayAlpha = 0 })
local other_camera = add_comp(other, "PlatformShooterPlayerComponent", { move_camera_with_aim = true, mSmoothedCameraPosition = { 7, 7 },
  mSmoothedAimingVector = { 0, 0 }, mCameraDistanceLerped = 0, mHasGamepadControlsPrev = false })
PLAYER = other; step(3)
check(comps[other_camera].f.move_camera_with_aim == true and comps[other_camera].f.mSmoothedCameraPosition[1] == 7,
  "the player is another entity (changed into something else): nothing of that one's camera is written")
check(held() == "1", "and the run keeps it written down that the first one's is off")
if PC.cellar_open then tap(KEY_CELLAR); step(3) end
check(held() == "1", "(the cellar closed in the other entity: still written down)")
PLAYER = first; step(2)
check(comps[first_camera].f.move_camera_with_aim == true and held() == "", "the first entity is the player again: its camera follows the aim again")
step(200)

-- A run saved meanwhile -------------------------------------------------------------------------------
tap(KEY_CELLAR); step(3)
check(f.move_camera_with_aim == false and held() == "1", "(opened)")
save_and_reopen()
restart_mod()
print = function() end
step(2)
check(PC.cellar_open == false and f.move_camera_with_aim == true and held() == "", "a run saved with the cellar open: loaded, the camera follows the aim again")

-- No such component -----------------------------------------------------------------------------------
comps[CAMERA].type = "Gone"
tap(KEY_CELLAR); step(3)
check(PC.cellar_open and held() == "", "a player with no such component: the cellar opens and nothing is written")
tap(KEY_CELLAR); step(3)
check(PC.cellar_open == false, "and closes")
io.write("\nall checks passed\n")
