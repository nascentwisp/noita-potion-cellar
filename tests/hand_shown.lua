-- An item given back is shown in the player's hand. Reported from play: after an item was
-- taken back out of the cellar the hand looked empty. Seen in the game: it named the item as
-- the one held, and none of the item's parts tagged for the hand were switched on (items
-- kept since before the game was started; one the game had taken in hand itself since, by a
-- turn of the wheel, was switched on as usual). So once the game names the item, the mod
-- switches the parts itself when the game hasn't: on what is tagged for the hand, off what is
-- tagged only for the world or the inventory.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function logged(text) return GlobalsGetValue("potion_cellar_debug_log", ""):find(text, 1, true) ~= nil end
local hand = comps[INV2].f

-- A stone as the game has one in the inventory: its parts for the hand and the world off.
local function stone(name)
  local e = make_item(name)
  local parts = {
    sprite = add_comp(e, "SpriteComponent", {}), light = add_comp(e, "LightComponent", {}),
    body = add_comp(e, "PhysicsBodyComponent", {}), ui = add_comp(e, "UIInfoComponent", {}),
    icon = add_comp(e, "SpriteComponent", {}), plain = add_comp(e, "AbilityComponent", {}),
  }
  comps[parts.sprite].tags, comps[parts.sprite].enabled = { "enabled_in_hand" }, false
  comps[parts.light].tags, comps[parts.light].enabled = { "enabled_in_hand", "enabled_in_world" }, false
  comps[parts.body].tags, comps[parts.body].enabled = { "enabled_in_world" }, false
  comps[parts.ui].tags, comps[parts.ui].enabled = { "enabled_in_world" }, false
  comps[parts.icon].tags, comps[parts.icon].enabled = { "enabled_in_inventory" }, true
  return e, parts
end
local function on(c) return ComponentGetIsEnabled(c) end
local function give_back(e)
  for _, g in ipairs(PC.kept_items(PLAYER)) do
    for _, kept in ipairs(g.entities) do if kept == e then PC.retrieve(PLAYER, g.key) return end end
  end
  error("not kept: " .. e)
end

-- The game switches the parts itself: the mod leaves them alone ------------------------------------
hand.mActiveItem, hand.mActualActiveItem = WAND, WAND
local a, pa = stone("kiuaskivi")
step(2)
PC.store(PLAYER, a); step(2)
tag_switches = {}
give_back(a); step(4)
check(hand.mActualActiveItem == a and on(pa.sprite) and on(pa.light), "an item given back that the game takes in hand as usual: its parts for the hand are on")
check(#tag_switches == 0 and not logged("the mod switched"), "and the mod switched nothing")
check(logged("item " .. a .. " taken in hand (in-hand parts on: 2 of 2, after "), "the log has it taken in hand with its parts on")

-- The game names it and leaves its parts -----------------------------------------------------------
hand.mActiveItem = WAND; step(2)
PC.store(PLAYER, a); step(2)
ents[a].hand_parts_left = true
check(not on(pa.sprite) and not on(pa.light), "(kept: its parts for the hand are off)")
give_back(a); step(4)
check(hand.mActualActiveItem == a and hand.mActiveItem == a, "(an item given back that the game names as held without switching its parts)")
check(on(pa.sprite) and on(pa.light), "its parts for the hand are on: the mod switched them")
check(not on(pa.body) and not on(pa.ui) and not on(pa.icon), "what is tagged only for the world or the inventory is off, as the game has it in the hand")
check(on(pa.plain), "a part with none of the tags is left as it was")
check(logged("item " .. a .. ": the game named it as held with 0 of 2 in-hand parts on: the mod switched its parts for the hand"), "the log says so")
check(logged("item " .. a .. " taken in hand (in-hand parts on: 2 of 2, after "), "and has it taken in hand with its parts on")

-- The game puts it away as usual afterwards
ents[a].hand_parts_left = nil
hand.mActiveItem = WAND; step(2)
check(not on(pa.sprite) and not on(pa.light), "(the game holds the wand again: the item's parts for the hand are off)")

-- A part the game also switches by another of its tags is left to the game ------------------------
local b, pb = stone("ukkoskivi")
local hidden = add_comp(b, "SpriteComponent", {})
comps[hidden].tags, comps[hidden].enabled = { "enabled_in_hand", "item_unidentified" }, false
step(2)
PC.store(PLAYER, b); step(2)
ents[b].hand_parts_left = true
give_back(b); step(4)
check(on(pb.sprite) and on(pb.light) and not on(hidden), "a part for the hand that the game switches by another tag too is not switched by the mod")
check(logged("item " .. b .. ": the game named it as held with 0 of 2 in-hand parts on"), "nor counted")
io.write("\nall checks passed\n")
