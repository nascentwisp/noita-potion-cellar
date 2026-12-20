-- An item the cellar has the game hold is shown in the player's hand, and put away again.
-- Reported from play: after an item was taken back out of the cellar the hand looked empty.
-- Seen in the game: it named the item as the one held and switched none of its parts tagged
-- for the hand on (items kept since before the game was started). Read in the game's
-- program: told an item's number, the game finds the entity in a table of its own, which
-- only its own taking in hand fills; one not in it is named and never switched, on or off.
-- (A first fix switched the parts on from the mod: the game then never switched them off
-- again, and the item stayed in the hand beside the wand. Reported from play too.) So the
-- cellar has the game run its own start-up routine, which takes the item at
-- mSavedActiveItemIndex in hand itself. tests/support/stubs.lua has the game's side.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function logged(text) return GlobalsGetValue("potion_cellar_debug_log", ""):find(text, 1, true) ~= nil end
local hand = comps[INV2].f

-- Parts as the game's items have them: for the hand, for the hand and the world, for the
-- world, for the inventory, and one with no tag.
local function with_parts(e)
  local p = { sprite = add_comp(e, "SpriteComponent", {}), light = add_comp(e, "LightComponent", {}),
    body = add_comp(e, "PhysicsBodyComponent", {}), icon = add_comp(e, "SpriteComponent", {}), plain = add_comp(e, "AbilityComponent", {}) }
  comps[p.sprite].tags, comps[p.sprite].enabled = { "enabled_in_hand" }, false
  comps[p.light].tags, comps[p.light].enabled = { "enabled_in_hand", "enabled_in_world" }, false
  comps[p.body].tags, comps[p.body].enabled = { "enabled_in_world" }, false
  comps[p.icon].tags, comps[p.icon].enabled = { "enabled_in_inventory" }, true
  return p
end
local function shown(p) return ComponentGetIsEnabled(p.sprite) and ComponentGetIsEnabled(p.light) and not ComponentGetIsEnabled(p.icon) and not ComponentGetIsEnabled(p.body) end
local function away(p) return not ComponentGetIsEnabled(p.sprite) and not ComponentGetIsEnabled(p.light) and ComponentGetIsEnabled(p.icon) and not ComponentGetIsEnabled(p.body) end
local function give_back(e)
  for _, g in ipairs(PC.kept_items(PLAYER)) do
    for _, kept in ipairs(g.entities) do if kept == e then PC.retrieve(PLAYER, g.key) return end end
  end
  error("not kept: " .. e)
end
local function holds(e) return hand.mActiveItem == e and hand.mActualActiveItem == e end

-- The wand in hand, as the game has it after it started; two stones carried, never in hand.
local wand = with_parts(WAND)
hand.mActiveItem, hand.mActualActiveItem = WAND, WAND
hand_known = { [WAND] = true }
comps[wand.sprite].enabled, comps[wand.light].enabled, comps[wand.icon].enabled = true, true, false
local a, b = make_item("kiuaskivi"), make_item("ukkoskivi")
local pa, pb = with_parts(a), with_parts(b)
step(2)
check(shown(wand) and away(pa) and away(pb), "(the wand is in hand, two stones are carried)")

-- (the game's side, as seen in play: told the plain way to hold an item it hasn't had in hand,
-- it names the item and switches nothing of it)
hand.mActiveItem = a; step(1)
check(holds(a) and away(pa) and away(wand), "(the game told an item's number alone: named as held, its parts left off, the hand empty)")
hand.mActiveItem = WAND; step(1)
check(shown(wand), "(the wand again)")

-- Kept before the game was started, given back -----------------------------------------------------
PC.store(PLAYER, a); step(2)
PC.store(PLAYER, b); step(2)
hand_known = { [WAND] = true }
give_back(a); step(4)
check(holds(a), "an item kept since before the game was started is given back: the game holds it")
check(shown(pa), "and it is shown in the hand: its parts for the hand on, for the inventory and the world off")
check(away(wand), "the wand is put away")
check(logged("item " .. a .. " taken in hand (in-hand parts on: 2 of 2, after 1 tellings)"), "the log has it taken in hand with its parts on")
check(ComponentGetIsEnabled(pa.plain), "(a part with none of the tags is left as it was)")

-- The game puts it away itself when another is held (the first fix left it in the hand)
hand.mActiveItem = WAND; step(1)
check(holds(WAND) and away(pa) and shown(wand), "the game told to hold the wand: the item is put away by the game, the wand shown")

-- A second one given back while the first is carried: the index is the item's place among the carried
give_back(b); step(4)
check(holds(b) and shown(pb) and away(pa) and away(wand), "a second item given back, with another carried before it: that one is taken in hand, not the other")
check(hand.mSavedActiveItemIndex == 2, "(the game's index of the held item is its place among the carried: " .. tostring(hand.mSavedActiveItemIndex) .. ")")

-- The held item stored: the wand the game is to hold instead -----------------------------------------
-- (the game started with the item in hand: it hasn't had the wand in hand since)
hand_known = { [b] = true }
comps[wand.sprite].enabled, comps[wand.light].enabled, comps[wand.icon].enabled = false, false, true
PC.store(PLAYER, b); step(3)
check(holds(WAND) and shown(wand), "the held item stored, the wand not in hand since the game started: the wand is shown in the hand")
check(EntityGetParent(b) ~= INV_QUICK, "(and the item is kept)")
check(logged("item " .. WAND .. " taken in hand (in-hand parts on: 2 of 2, after "), "the log has the wand taken in hand")

-- A held flask poured in: the same
local flask = make_container("flask", { water = 100 })
local pf = with_parts(flask)
step(2)
hand_known = {}
hand.mActiveItem, hand.mActualActiveItem = flask, flask
comps[wand.sprite].enabled, comps[wand.light].enabled, comps[wand.icon].enabled = false, false, true
PC.store(PLAYER, flask); step(3)
check(not EntityGetIsAlive(flask) and holds(WAND) and shown(wand), "a held flask poured in: the wand is shown in the hand")
check(away(pa), "(the stone still carried is as it was)")

-- A flask made is shown, as before
PC.empties.flask = 1
PC.make(PLAYER, "flask"); step(4)
local made = hand.mActiveItem
check(made ~= WAND and holds(made) and away(wand), "an empty flask taken out of the cellar is held, the wand put away")
io.write("\nall checks passed\n")
