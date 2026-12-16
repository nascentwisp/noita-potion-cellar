-- A flask or a pouch that is made goes into a slot for items that nothing is in. Seen in
-- play: with an item in the fourth slot, two potions made went into the first and second,
-- and a pouch made then went into the second as well, under the potion. The game gives an
-- item that is picked up no slot of its own choosing (it keeps the one it comes with, and one
-- that comes with a taken slot is moved one along, whatever is there), so the mod gives the
-- new one its slot before it hands it over.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function slots()
  local parts = {}
  for _, e in ipairs(ents[INV_QUICK].children) do
    if not EntityHasTag(e, "wand") then parts[#parts + 1] = (EntityHasTag(e, "potion") and "flask" or EntityHasTag(e, "powder_stash") and "pouch" or "item") .. "@" .. item_slot(e)[1] end
  end
  table.sort(parts, function(a, b)
    local sa, sb = a:match("@(%d+)"), b:match("@(%d+)")
    if sa ~= sb then return sa < sb end
    return a < b
  end)
  return table.concat(parts, " ")
end

-- As it was in play: another item (no flask, no pouch) in the fourth slot, the cellar with
-- blood, alcohol and silver, two empty flasks and an empty pouch.
local other = new_entity("item", INV_QUICK)
add_comp(other, "ItemComponent", { inventory_slot = { 3, 0 } })
globals["potion_cellar_amounts"] = "alcohol=609;blood=658;silver=1307"
globals["potion_cellar_empties"] = "2,1"
inventory_open = true
step(2)

PC.make(PLAYER, "flask"); step()
check(slots() == "flask@0 item@3", "the first potion made is in the first slot: " .. slots())
PC.make(PLAYER, "flask"); step()
check(slots() == "flask@0 flask@1 item@3", "the second in the second: " .. slots())
PC.make(PLAYER, "pouch"); step()
check(slots() == "flask@0 flask@1 pouch@2 item@3", "and the pouch in the third, the one nothing is in: " .. slots())
check(pickups_refused == 0 and PC.free_item_slots(PLAYER) == 0, "all three were taken, and the inventory has no slot for an item left")

-- A gap further on: the first slot nothing is in, not the one after the last item.
EntityKill(ents[INV_QUICK].children[#ents[INV_QUICK].children - 3]); step()
check(slots() == "flask@1 pouch@2 item@3", "(the potion of the first slot gone: " .. slots() .. ")")
PC.empties.flask = 1
PC.make(PLAYER, "flask"); step()
check(slots() == "flask@0 flask@1 pouch@2 item@3", "a potion made then is in the first slot again: " .. slots())

-- Two items that are in one slot already (a run that had the fault): the new one still goes
-- where nothing is.
EntityKill(ents[INV_QUICK].children[#ents[INV_QUICK].children - 3]); step()
item_slot(ents[INV_QUICK].children[#ents[INV_QUICK].children - 1])[1] = 1
check(slots() == "flask@1 pouch@1 item@3", "(a potion and a pouch in the second slot: " .. slots() .. ")")
PC.empties.flask = 1
PC.make(PLAYER, "flask"); step()
check(slots() == "flask@0 flask@1 pouch@1 item@3", "a potion made is in the first slot: " .. slots())
check(PC.free_item_slots(PLAYER) == 0 and select(2, PC.can_make(PLAYER, "flask")) ~= nil, "and with four items carried there is no slot for another, though the third slot is empty")
io.write("all checks passed\n")
