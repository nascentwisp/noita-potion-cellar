-- A flask or a pouch that is made goes into a slot for items that nothing is in. Seen in
-- play: with an item in the fourth slot, two potions made went into the first and second,
-- and a pouch made then went into the second as well, under the potion. The game gives an
-- item that is picked up no slot of its own choosing (it keeps the one it comes with, and one
-- that comes with a taken slot is moved one along, whatever is there), so the mod gives the
-- new one its slot before it hands it over.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word = {}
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
tap(KEY_CELLAR)
step(2)

-- (a pouch: chosen on the Mix page, made, and the flask chosen again)
local function make_pouch() PC.choose_container("pouch"); PC.make(PLAYER); PC.choose_container("flask") end
PC.make(PLAYER); step()
check(slots() == "flask@0 item@3", "the first potion made is in the first slot: " .. slots())
PC.make(PLAYER); step()
check(slots() == "flask@0 flask@1 item@3", "the second in the second: " .. slots())
make_pouch(); step()
check(slots() == "flask@0 flask@1 pouch@2 item@3", "and the pouch in the third, the one nothing is in: " .. slots())
check(pickups_refused == 0 and PC.free_item_slots(PLAYER) == 0, "all three were taken, and the inventory has no slot for an item left")

-- A gap further on: the first slot nothing is in, not the one after the last item.
EntityKill(ents[INV_QUICK].children[#ents[INV_QUICK].children - 3]); step()
check(slots() == "flask@1 pouch@2 item@3", "(the potion of the first slot gone: " .. slots() .. ")")
PC.empties.flask = 1
PC.make(PLAYER); step()
check(slots() == "flask@0 flask@1 pouch@2 item@3", "a potion made then is in the first slot again: " .. slots())

-- Two items that are in one slot already (a run that had the fault): the new one still goes
-- where nothing is.
EntityKill(ents[INV_QUICK].children[#ents[INV_QUICK].children - 3]); step()
item_slot(ents[INV_QUICK].children[#ents[INV_QUICK].children - 1])[1] = 1
check(slots() == "flask@1 pouch@1 item@3", "(a potion and a pouch in the second slot: " .. slots() .. ")")
PC.empties.flask = 1
PC.make(PLAYER); step()
check(slots() == "flask@0 flask@1 pouch@1 item@3", "a potion made is in the first slot: " .. slots())
check(PC.free_item_slots(PLAYER) == 0 and select(2, PC.can_make(PLAYER)) ~= nil, "and with four items carried there is no slot for another, though the third slot is empty")

-- The slot chosen on the page (a click on an empty slot's button: tests/store.lua) -----------------
-- (asked for in play: choosing where a new potion or a retrieved item goes)
local gone = {}
for _, e in ipairs(ents[INV_QUICK].children) do if not EntityHasTag(e, "wand") and e ~= other then gone[#gone + 1] = e end end
for _, e in ipairs(gone) do EntityKill(e) end
step()
check(slots() == "item@3", "(only the other item left, in the fourth slot: " .. slots() .. ")")
PC.chosen_slot = 2
PC.empties.flask, PC.empties.pouch = 2, 1
PC.make(PLAYER); step()
check(slots() == "flask@2 item@3", "the third slot chosen: the potion made goes there, not in the first: " .. slots())
make_pouch(); step()
check(slots() == "pouch@0 flask@2 item@3", "the chosen one taken: the next goes in the first free one again: " .. slots())
check(PC.chosen_slot == 2 and PC.target_slot(PLAYER) == 1, "(the choice is kept: it is used again once that slot is free)")
EntityKill(ents[INV_QUICK].children[3]); step()
PC.make(PLAYER); step()
check(slots() == "pouch@0 flask@2 item@3", "the chosen slot free again: the next potion goes there: " .. slots())
-- a retrieved item too
local stone = make_item("kiuaskivi", { slot = 1 })
step()
PC.store(PLAYER, stone); step(2)
check(slots() == "pouch@0 flask@2 item@3", "(a stone stored)")
PC.chosen_slot = 1
local key = PC.kept_items(PLAYER)[1].key
PC.retrieve(PLAYER, key); step()
check(slots() == "pouch@0 item@1 flask@2 item@3" and item_slot(stone)[1] == 1, "retrieved: in the chosen slot: " .. slots())
PC.chosen_slot = nil

-- Storing keeps the selected slot (reported from play: a new run, a water potion in the first
-- slot, the second selected as the first free one; the potion stored, the first became the
-- selected one at once). Until a slot is chosen the selected one is the first free; a slot
-- emptied by storing is not chosen by that.
gone = {}
for _, e in ipairs(ents[INV_QUICK].children) do if not EntityHasTag(e, "wand") and e ~= other then gone[#gone + 1] = e end end
for _, e in ipairs(gone) do EntityKill(e) end
local water = make_container("flask", { water = 1000 }, { slot = 0 })
step()
check(slots() == "flask@0 item@3" and PC.chosen_slot == nil and PC.target_slot(PLAYER) == 1, "(a water potion in the first slot, none chosen: the second is selected: " .. slots() .. ")")
PC.store(PLAYER, water); step(2)
check(slots() == "item@3" and PC.target_slot(PLAYER) == 1, "the potion stored: the second is still the selected one, not the first it left: " .. tostring(PC.target_slot(PLAYER)))
PC.empties.flask = 1
PC.make(PLAYER); step()
check(slots() == "flask@1 item@3", "and a potion made goes there: " .. slots())
-- The same with a slot chosen (reported from play, the log: the first slot clicked, a potion
-- made there, the second then selected; the potion stored, the first was selected again):
-- storing leaves the selected slot as it is shown.
gone = {}
for _, e in ipairs(ents[INV_QUICK].children) do if not EntityHasTag(e, "wand") and e ~= other then gone[#gone + 1] = e end end
for _, e in ipairs(gone) do EntityKill(e) end
step()
PC.chosen_slot = 0
PC.empties.flask = 1
PC.make(PLAYER); step()
local made = nil
for _, e in ipairs(ents[INV_QUICK].children) do if e ~= other and not EntityHasTag(e, "wand") then made = e end end
check(slots() == "flask@0 item@3" and PC.target_slot(PLAYER) == 1, "(the first slot chosen, a potion made there: the second is selected: " .. slots() .. ")")
PC.store(PLAYER, made); step(2)
check(slots() == "item@3" and PC.target_slot(PLAYER) == 1, "the potion stored: the second is still selected, not the chosen first it left: " .. tostring(PC.target_slot(PLAYER)))
PC.chosen_slot = nil
io.write("all checks passed\n")
