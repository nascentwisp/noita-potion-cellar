-- Potion Cellar: the player's flasks and pouches: reading what they hold, taking them into
-- the cellar (the buttons "Store all: Held substance / All substances"), and making new ones
-- from it ("Make: Potion / Pouch"). This is the one file that reads or changes the game's
-- items.
--
-- What the code relies on about the game (read in its files, and asked of the running game):
--   * A carried item is a child of the player's "inventory_quick". The game's flask has the
--     tag "potion" and its pouch "powder_stash"; each has an ItemComponent whose ui_sprite is
--     its picture in the inventory, and a MaterialInventoryComponent whose
--     count_per_material_type is a list of amounts, the first for the material of type 0
--     (CellFactory_GetName gives a type's id). A pouch's is switched off while the pouch is
--     carried and not held, and reads the same.
--   * A flask that dies spills what it holds (on_death_spill), throws glass shards (its
--     LuaComponent with a script_death) and can burst (ExplodeOnDamageComponent). So one
--     that is taken is emptied and has those three taken off it before it is killed:
--     nothing of it is to reach the world.
--   * The game's own scripts kill a carried item this way (a potion mimic picked up).
--   * A new flask is the game's own empty one (potion_empty.xml: its flask with the script
--     that fills it switched off); a new pouch is the mod's files/entities/pouch_empty.xml,
--     made from the game's pouch in the same way (the game has no empty pouch). What goes
--     into one is added as the game's scripts add it (AddMaterialInventoryMaterial), and it
--     is given to the player as they give an item (GamePickUpInventoryItem).
--   * The player's inventory has four slots for items beside its four for wands; a wand has
--     the tag "wand". An item's slot is its ItemComponent's inventory_slot (x from 0, y 0),
--     the wands' and the items' each counted from 0.
--   * The game's pick-up chooses a free slot only for a spell card (read in the game's
--     program). Another item keeps the slot it comes with, a new entity's being the first,
--     and the game's own code writes the slot into the item before it picks it up. Seen in
--     play: a pouch made with potions in the first two slots was put in the second, onto
--     the potion there. So a new flask or pouch is given the first slot nothing is in before
--     it is handed over.
-- Left where they are: anything that isn't the game's plain flask or pouch by its tag and
-- its picture (a jar, the flask an alchemist throws, a potion mimic), one another mod still
-- manages (its tag), and one that holds a material the list hasn't (the cellar would have no
-- line for it).

local KINDS = {
	{ kind = "flask", tag = "potion", sprite = "data/ui_gfx/items/potion.png" },
	{ kind = "pouch", tag = "powder_stash", sprite = "data/ui_gfx/items/material_pouch.png" },
}
-- Tags by which another mod marks an entity it still manages, and the mod's name.
local OTHER_MODS = { { "ew_des", "Entangled Worlds" } }

local function other_mod_has(e)
	for _, m in ipairs(OTHER_MODS) do
		if EntityHasTag(e, m[1]) then return m[2] end
	end
	return nil
end

-- The materials the list has a line for.
local listed = nil
local function in_list(id)
	if not listed then
		listed = {}
		for _, s in ipairs(PC.substances()) do listed[s.id] = true end
	end
	return listed[id] == true
end

-- An item as a flask or a pouch: { entity, kind ("flask" or "pouch"), contents (by material
-- id: how much), total, unlisted (a material in it the list hasn't, or nil), other_mod (the
-- mod that still manages it, or nil) }; nil for anything else.
local function container(item)
	if not item or item == 0 or not EntityGetIsAlive(item) or EntityHasTag(item, "mimic_potion") then return nil end
	for _, k in ipairs(KINDS) do
		if EntityHasTag(item, k.tag) then
			local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
			local mi = EntityGetFirstComponentIncludingDisabled(item, "MaterialInventoryComponent")
			if not (ic and mi and ComponentGetValue2(ic, "ui_sprite") == k.sprite) then return nil end
			local c = { entity = item, kind = k.kind, contents = {}, total = 0, other_mod = other_mod_has(item) }
			local counts = ComponentGetValue2(mi, "count_per_material_type")
			for i, n in ipairs(type(counts) == "table" and counts or {}) do
				if n > 0 then
					local id = CellFactory_GetName(i - 1)
					c.contents[id] = n
					c.total = c.total + n
					if not in_list(id) then c.unlisted = c.unlisted or id end
				end
			end
			return c
		end
	end
	return nil
end

local function quick_inventory(player)
	for _, child in ipairs(EntityGetAllChildren(player) or {}) do
		if EntityGetName(child) == "inventory_quick" then return child end
	end
	return nil
end

-- The flasks and pouches the player carries, in the inventory's order.
function PC.carried(player)
	local found, quick = {}, quick_inventory(player)
	if not quick then return found end
	for _, item in ipairs(EntityGetAllChildren(quick) or {}) do
		local c = container(item)
		if c then found[#found + 1] = c end
	end
	return found
end

-- The flask or pouch in the player's hand, or nil.
function PC.held(player)
	local inv2 = PC.inventory2(player)
	local item = inv2 and ComponentGetValue2(inv2, "mActiveItem")
	if not item or item == 0 or not EntityGetIsAlive(item) then return nil end
	if EntityGetParent(item) ~= quick_inventory(player) then return nil end
	return container(item)
end

-- What a Store all button would take: the held flask or pouch (which = "held") or every one
-- carried ("all"). Returns them, or nil and why the button can't be used now (for its tooltip).
function PC.to_store(player, which)
	local S = PC.text.store
	if which == "held" then
		local c = PC.held(player)
		if not c then return nil, S.no_held end
		if c.other_mod then return nil, PC.fill(S.other_mod_held, { mod = c.other_mod }) end
		if c.unlisted then return nil, S.unlisted_held end
		return { c }
	end
	local carried = PC.carried(player)
	if #carried == 0 then return nil, S.none end
	local take = {}
	for _, c in ipairs(carried) do
		if not c.other_mod and not c.unlisted then take[#take + 1] = c end
	end
	if #take == 0 then return nil, S.unlisted_all end
	return take
end

-- Takes a flask or a pouch out of the game, with nothing of it reaching the world, and says
-- whether it did. (The game removes a killed entity only at the end of the frame.) The one
-- place an item is removed, so the last guard too.
local function take(c)
	local e = c.entity
	if other_mod_has(e) then
		PC.log("item " .. e .. " NOT taken: " .. other_mod_has(e) .. " still manages it")
		return false
	end
	local mi = EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")
	if mi then ComponentSetValue2(mi, "on_death_spill", false) end
	RemoveMaterialInventoryMaterial(e)
	for _, lc in ipairs(EntityGetComponentIncludingDisabled(e, "LuaComponent") or {}) do
		local on_death = ComponentGetValue2(lc, "script_death")
		if on_death ~= nil and on_death ~= "" then EntityRemoveComponent(e, lc) end
	end
	for _, xc in ipairs(EntityGetComponentIncludingDisabled(e, "ExplodeOnDamageComponent") or {}) do
		EntityRemoveComponent(e, xc)
	end
	EntityRemoveFromParent(e)
	EntityKill(e)
	return true
end

-- Store all: Held substance / All substances: each flask and pouch it names is taken, what it
-- held added to the cellar's amounts, and itself to the empty ones.
function PC.store(player, which)
	local found, why = PC.to_store(player, which)
	if not found then PC.message(why) return end
	local flasks, pouches, parts = 0, 0, {}
	for _, c in ipairs(found) do
		if take(c) then
			for id, n in pairs(c.contents) do PC.add_amount(id, n) end
			PC.add_empty(c.kind)
			if c.kind == "flask" then flasks = flasks + 1 else pouches = pouches + 1 end
			local held = {}
			for id, n in pairs(c.contents) do held[#held + 1] = id .. " " .. tostring(n) end
			table.sort(held)
			parts[#parts + 1] = c.kind .. " " .. c.entity .. " (" .. (#held > 0 and table.concat(held, ", ") or "empty") .. ")"
		end
	end
	PC.save_cellar()
	-- (the game's inventory shows an item gone only after a refresh)
	local inv2 = PC.inventory2(player)
	if inv2 then ComponentSetValue2(inv2, "mForceRefresh", true) end
	PC.log("stored (" .. which .. "): " .. table.concat(parts, "; "))
	local M = PC.text.message
	if flasks + pouches == 1 then
		PC.message(flasks == 1 and M.stored_flask or M.stored_pouch)
	else
		PC.message(PC.fill(M.stored_many, { n = flasks + pouches }))
	end
end

-- Making ----------------------------------------------------------------------------------------

local EMPTY = {
	flask = "data/entities/items/pickup/potion_empty.xml",
	pouch = "mods/" .. PC.kit.mod .. "/files/entities/pouch_empty.xml",
}
local ITEM_SLOTS = 4
-- The scripts that fill a flask or a pouch as it is made: a new one must not run its own.
local FILLS = { ["data/scripts/items/potion.lua"] = true, ["data/scripts/items/powder_stash.lua"] = true }

-- How many of the inventory's slots for items are free.
function PC.free_item_slots(player)
	local quick = quick_inventory(player)
	if not quick then return 0 end
	local items = 0
	for _, item in ipairs(EntityGetAllChildren(quick) or {}) do
		if EntityGetIsAlive(item) and not EntityHasTag(item, "wand") then items = items + 1 end
	end
	return math.max(0, ITEM_SLOTS - items)
end

-- The first of the slots for items that no carried item is in (counted from 0), or nil.
local function free_item_slot(player)
	local taken = {}
	for _, item in ipairs(EntityGetAllChildren(quick_inventory(player)) or {}) do
		local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
		if ic and EntityGetIsAlive(item) and not EntityHasTag(item, "wand") then
			taken[(ComponentGetValue2(ic, "inventory_slot"))] = true
		end
	end
	for slot = 0, ITEM_SLOTS - 1 do
		if not taken[slot] then return slot end
	end
end

-- Whether a new flask or pouch (kind) can be made now: the cellar has an empty one, and the
-- inventory a free slot for it. Otherwise nil and why (for the button's tooltip).
function PC.can_make(player, kind)
	local S = PC.text.make
	if PC.empties[kind] < 1 then return nil, S["no_empty_" .. kind] end
	if PC.free_item_slots(player) < 1 then return nil, S.no_slot end
	return true
end

-- Make: Potion / Pouch: one of the cellar's empty flasks (or pouches) is given to the player,
-- holding what is picked for it, which the cellar then has less of. With nothing picked it
-- is given empty. What is picked stays picked, as far as there is still that much.
function PC.make(player, kind)
	local ok, why = PC.can_make(player, kind)
	if not ok then PC.message(why) return end
	-- what goes in: what is picked, no more of a material than there is, no more in all than one holds
	local contents, room = {}, PC.HOLDS[kind]
	local ids = {}
	for id in pairs(PC.picked[kind]) do ids[#ids + 1] = id end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local n = math.min(PC.picked[kind][id], PC.amounts[id] or 0, room)
		if n > 0 then
			contents[#contents + 1] = { id, n }
			room = room - n
		end
	end
	local x, y = EntityGetTransform(player)
	local e = EntityLoad(EMPTY[kind], x, y)
	if not e or e == 0 then
		PC.log("NOT made: the game gave no entity for " .. EMPTY[kind])
		return
	end
	-- (it is to be empty, and to stay so: should it have come with a script that fills it
	-- still switched on, or with something in it, that is undone and logged)
	for _, lc in ipairs(EntityGetComponentIncludingDisabled(e, "LuaComponent") or {}) do
		if FILLS[ComponentGetValue2(lc, "script_source_file") or ""] and ComponentGetIsEnabled(lc) then
			EntitySetComponentIsEnabled(e, lc, false)
			PC.log("the new " .. kind .. " " .. e .. " had its filling script switched on: switched off")
		end
	end
	local mi = EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")
	local came_with = 0
	for _, n in ipairs(mi and ComponentGetValue2(mi, "count_per_material_type") or {}) do came_with = came_with + n end
	if came_with > 0 then
		RemoveMaterialInventoryMaterial(e)
		PC.log("the new " .. kind .. " " .. e .. " came holding " .. came_with .. ": emptied")
	end
	local parts = {}
	for _, c in ipairs(contents) do
		AddMaterialInventoryMaterial(e, c[1], c[2])
		PC.take_amount(c[1], c[2])
		parts[#parts + 1] = c[1] .. " " .. tostring(c[2])
	end
	PC.take_empty(kind)
	-- (its slot: the game chooses none for it)
	local slot = free_item_slot(player)
	local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
	if slot and ic then ComponentSetValue2(ic, "inventory_slot", slot, 0) end
	GamePickUpInventoryItem(player, e, false)
	PC.settle_picked()
	PC.save_cellar()
	PC.log("made: " .. kind .. " " .. e .. " (" .. (#parts > 0 and table.concat(parts, ", ") or "empty") .. "), item slot " .. tostring(slot))
	PC.message(PC.text.message["made_" .. kind])
end
