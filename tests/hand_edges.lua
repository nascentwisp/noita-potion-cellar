-- Two cases of the item in the player's hand (found by reading, not seen in play).
--   * An item given back is taken in hand by telling the game to hold it; that the game says
--     it still holds it (an item stored from the hand that the game never let go of) isn't
--     enough: the game is told too.
--   * With no wand carried, an item stored from the hand has the game hold another carried
--     item in its place: never one that is itself on its way into the cellar.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function holder() for _, c in ipairs(ents[PLAYER].children) do if ents[c].name == "potion_cellar_items" then return c end end end
local hand = comps[INV2].f
EntityRemoveFromParent(WAND); EntityKill(WAND)

-- The game never lets go ------------------------------------------------------------------------
local a = make_item("kiuaskivi")
hand.mActiveItem, hand.mActualActiveItem = a, a
step(2)
hand_stuck = true
PC.store(PLAYER, a)
step(35)
check(EntityGetParent(a) == holder() and hand.mActiveItem == 0 and hand.mActualActiveItem == a,
  "(an item stored from the hand that the game didn't let go of: kept after the wait, the game still naming it as held)")
PC.retrieve(PLAYER, PC.kept_items(PLAYER)[1].key)
step(3)
check(EntityGetParent(a) == INV_QUICK and hand.mActiveItem == a, "given back: the game is told to hold it: " .. tostring(hand.mActiveItem) .. " for " .. a)
hand_stuck = nil
step(2)
check(hand.mActualActiveItem == a, "and it is in hand")
-- (for the log: what the hand's parts are as it is taken, and the frame another is held)
local function logged(text) return GlobalsGetValue("potion_cellar_debug_log", ""):find(text, 1, true) ~= nil end
check(logged("item " .. a .. " taken in hand (in-hand parts on: 0 of 0, after "), "the log has it taken in hand, with how many of its in-hand parts are on")
local other = make_item("ukkoskivi")
step(5)
hand.mActiveItem = other
step(2)
-- (how many frames after: counted from when the game had run its routine for it, which the
-- game that didn't get to it above did late)
check(logged("item " .. a .. " no longer in hand 6 frames after it was taken: the game is told to hold " .. other .. " and holds " .. a), "and the frame the game is first told to hold another")
hand.mActiveItem = a; step(2)
EntityRemoveFromParent(other); EntityKill(other); step(2)

-- Two stored one after the other ------------------------------------------------------------------
local b = make_item("ukkoskivi")
step(2)
PC.store(PLAYER, a)
check(hand.mActiveItem == b, "(the held one stored: the game is told to hold the other carried item)")
PC.store(PLAYER, b)
check(hand.mActiveItem ~= a, "the other stored before the first has gone: the game isn't told to hold the first, which is going: " .. tostring(hand.mActiveItem))
step(40)
check(EntityGetParent(a) == holder() and EntityGetParent(b) == holder() and hand.mActiveItem == 0, "both are kept, and the game is told to hold nothing")
io.write("\nall checks passed\n")
