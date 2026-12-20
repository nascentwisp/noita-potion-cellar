-- Potion Cellar: the player's items: reading what they are, taking them into the cellar (a
-- slot's Store button: that item slot's item), giving a stored one back, and making new
-- flasks and pouches from what the cellar holds. This is the one file that reads or changes
-- the game's items.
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
--     the potion there. So an item that is given is written the first slot nothing is in
--     before it is handed over.
--   * The item in the player's hand: Inventory2Component.mActiveItem is the one to hold,
--     mActualActiveItem the one the game has taken in hand (its in-hand parts switched on),
--     which it puts away once mActiveItem names another (seen in play, in the sister mod).
--     But the game finds the entity of either field in a table of its own, which only its
--     own taking in hand fills (read in the game's program; the table is empty as the game
--     starts): an item not in it is named and never switched, neither on as it is taken nor
--     off as it is put away. Seen in play: items kept since before the game was started,
--     given back, were named as held with the hand empty. So the mod never only writes
--     mActiveItem: `take_in_hand` has the game run its own start-up routine, which takes the
--     item at mSavedActiveItemIndex among inventory_quick's children in hand itself (and so
--     puts it in its table), and then gives every carried item its parts by where it is.
--
-- Two ways of storing (the second asked for in play: every item can be stored, as the Browse
-- Cellar page lists them all):
--   * The game's plain flask and pouch (by tag and inventory picture) are poured into the
--     cellar: what one holds is added to the amounts by material, and it is one more empty
--     flask or pouch. The entity is removed. So are the game's other flasks (asked for in
--     play: containers too): the jar, the beer bottle, the alchemist's flask and the
--     cocktail, each one more empty one of its own.
--   * Any other item (a stone, a book, a flask of another make) is kept as it is: the entity itself is moved from the
--     inventory to a child of the player made for them ("potion_cellar_items"), so whatever
--     it holds or remembers stays with it, and it is saved with the player. Nothing of it is
--     changed: it is left as the game has a carried item that isn't held. (Another mod with
--     bags, Bags of Many, keeps items the same way, as children of an entity of its own.)
--     So the item in the player's hand is put away first: the mod has the game hold another
--     item, or none, and moves the item once the game has let go of it. Should the game not
--     have let go of it after half a second, the mod puts it away as the game does (an item's
--     components are tagged for where they are switched on: "enabled_in_world",
--     "enabled_in_hand", "enabled_in_inventory") and moves it then.
-- Left where they are: wands (they aren't items of the item slots; the flute and the kantele
-- are wands too, by their tag), an item another mod still manages (its tag), the Sampo, and a
-- potion mimic that is carried (an enemy: its tag).

-- (the game's other flasks are known by their picture alone: the jar's file names fewer
-- tags than the flask's, and whether it has the flask's isn't relied on; the beer bottle's
-- has none of them. The cocktail has the flask's picture and not its tag: it is known by the
-- name its ItemComponent has in the game's file.)
local KINDS = {
	{ kind = "flask", tag = "potion", sprite = "data/ui_gfx/items/potion.png" },
	{ kind = "pouch", tag = "powder_stash", sprite = "data/ui_gfx/items/material_pouch.png" },
	{ kind = "jar", sprite = "data/ui_gfx/items/jar.png" },
	{ kind = "bottle", sprite = "data/items_gfx/beer_bottle.png" },
	{ kind = "alchemist", sprite = "data/ui_gfx/items/potion_alchemist.png" },
	{ kind = "cocktail", sprite = "data/ui_gfx/items/potion.png", name = "$item_cocktail" },
}
-- Tags by which another mod marks an entity it still manages, and the mod's name.
local OTHER_MODS = { { "ew_des", "Entangled Worlds" } }
local SAMPO_TAG = "this_is_sampo"
local MIMIC_TAG = "mimic_potion"
-- An item that is never stored.
local function fixed(e) return EntityHasTag(e, SAMPO_TAG) or EntityHasTag(e, MIMIC_TAG) end
local HOLDER = PC.kit.mod .. "_items"   -- the player's child that the kept items are children of
local LET_GO_FRAMES = 30                -- how long the game is given to put the held item away

local function other_mod_has(e)
	for _, m in ipairs(OTHER_MODS) do
		if EntityHasTag(e, m[1]) then return m[2] end
	end
	return nil
end

-- Whether the list has a line for a material: it has one for every material the game knows,
-- from when a carried flask is read holding it (PC.substance_know).
local function in_list(id) return PC.substance_know(id) end

-- What an item is called and its picture in the inventory: the name the game shows for it
-- (its ItemComponent's, else its UIInfoComponent's, else its AbilityComponent's; every word
-- with a capital, as the substances' names are), and its ItemComponent's ui_sprite.
local function name_and_sprite(item)
	local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
	local name = ic and ComponentGetValue2(ic, "item_name")
	if name == nil or name == "" then
		local ui = EntityGetFirstComponentIncludingDisabled(item, "UIInfoComponent")
		name = ui and ComponentGetValue2(ui, "name")
	end
	if name == nil or name == "" then
		local ac = EntityGetFirstComponentIncludingDisabled(item, "AbilityComponent")
		name = ac and ComponentGetValue2(ac, "ui_name")
	end
	if name ~= nil and name ~= "" then name = GameTextGetTranslatedOrNot(name) end
	if name == nil or name == "" then name = EntityGetName(item) end
	if name == nil or name == "" then name = PC.text.panel.item_unnamed end
	local sprite = ic and ComponentGetValue2(ic, "ui_sprite")
	return PC.capitals(name), (sprite ~= nil and sprite ~= "") and sprite or nil
end
-- The name the game gives an item in the inventory and while it is held, every word with a
-- capital (as the substances' names are). Read in the game's program (the build of
-- 2025-02-27, the routine at 0xb7fe90): its ItemComponent's item_name when that has
-- always_use_item_name_in_ui; else its AbilityComponent's ui_name, with "$0" in it the names
-- of what it holds (the materials with any of it, most first, the game's order among equal
-- amounts; up to three different names, "+" between them; "$item_potion_empty" for
-- nothing), and after it, while it holds anything, "$item_potion_fullness" with how full it
-- is ($0: what it holds of its MaterialSuckerComponent's barrel_size, times a hundred,
-- rounded up; of what it holds when it has none); else its item_name.
local function with_0(key, value)
	local s = GameTextGetTranslatedOrNot(key)
	return (string.gsub(s, "%$0", function() return value end))
end
function PC.game_item_name(item)
	local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
	local item_name = ic and ComponentGetValue2(ic, "item_name") or ""
	local ac = EntityGetFirstComponentIncludingDisabled(item, "AbilityComponent")
	local ui_name = ac and ComponentGetValue2(ac, "ui_name") or ""
	if (ic and ComponentGetValue2(ic, "always_use_item_name_in_ui") == true) or ui_name == "" then
		return item_name ~= "" and PC.capitals(GameTextGetTranslatedOrNot(item_name)) or nil
	end
	local mi = EntityGetFirstComponentIncludingDisabled(item, "MaterialInventoryComponent")
	if not mi then return PC.capitals(GameTextGetTranslatedOrNot(ui_name)) end
	local counts = ComponentGetValue2(mi, "count_per_material_type")
	local held, total = {}, 0
	for i, n in ipairs(type(counts) == "table" and counts or {}) do
		if n > 0 then
			total = total + n
			if i > 1 then held[#held + 1] = { type = i - 1, n = n } end
		end
	end
	table.sort(held, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.type < b.type end)
	local names, seen = {}, {}
	for _, m in ipairs(held) do
		if #names >= 3 then break end
		local name = PC.capitals(GameTextGetTranslatedOrNot(CellFactory_GetUIName(m.type)))
		if name ~= "" and not seen[name] then seen[name], names[#names + 1] = true, name end
	end
	local what = #names > 0 and table.concat(names, "+") or GameTextGetTranslatedOrNot("$item_potion_empty")
	local name = string.find(GameTextGetTranslatedOrNot(ui_name), "$0", 1, true) and with_0(ui_name, what) or GameTextGetTranslatedOrNot(ui_name)
	if total > 0 then
		local sucker = EntityGetFirstComponentIncludingDisabled(item, "MaterialSuckerComponent")
		local holds = sucker and ComponentGetValue2(sucker, "barrel_size") or total
		name = name .. with_0("$item_potion_fullness", tostring(math.ceil(total / holds * 100)))
	end
	return PC.capitals(name)
end

-- The list's line for an item (PC.item_line: its key, its name as the list shows it, its
-- family), with nothing in it yet.
local function line_of(item)
	local name, sprite = name_and_sprite(item)
	return PC.item_line(name, sprite, function(what, value)
		if what == "tag" then return EntityHasTag(item, value) end
		for _, c in ipairs(EntityGetComponentIncludingDisabled(item, "LuaComponent") or {}) do
			if ComponentGetValue2(c, "script_kick") == value then return true end
		end
		return false
	end, PC.item_part(EntityGetFilename(item)))
end

-- A carried item: { entity, kind, other_mod (the mod that still manages it, or nil), fixed
-- (true for one that is never stored: the Sampo, a potion mimic), name and sprite (its name
-- as the list has it and its picture in the inventory, or nil), held_name (the name the game
-- gives it while it is held: PC.game_item_name), key and family (its list line's: PC.item_line)
-- }, and
--   * kind "flask", "pouch", "jar", "bottle", "alchemist" or "cocktail" (KINDS, above), one
--     holding only materials the list has: contents (by material id: how much) and total. A
--     material it holds that the list hadn't is given a line here (PC.substance_know: asked
--     for in play, when flasks of cursed rock, which lava and Greed Cursed Liquid had made in
--     the bottle, were kept whole under the game's name "Potion");
--   * kind "misc", anything else: also one of those holding a material the game doesn't
--     know, which is kept whole under the game's name for it.
-- nil for a wand and for what isn't alive.
local function item_of(item)
	if not item or item == 0 or not EntityGetIsAlive(item) or EntityHasTag(item, "wand") then return nil end
	local c = { entity = item, kind = "misc", other_mod = other_mod_has(item), fixed = fixed(item) or nil }
	for _, k in ipairs(KINDS) do
		if (not k.tag or EntityHasTag(item, k.tag)) and not EntityHasTag(item, MIMIC_TAG) then
			local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
			local mi = EntityGetFirstComponentIncludingDisabled(item, "MaterialInventoryComponent")
			if ic and mi and ComponentGetValue2(ic, "ui_sprite") == k.sprite and (not k.name or ComponentGetValue2(ic, "item_name") == k.name) then
				local contents, total, unlisted = {}, 0, false
				local counts = ComponentGetValue2(mi, "count_per_material_type")
				for i, n in ipairs(type(counts) == "table" and counts or {}) do
					if n > 0 then
						local id = CellFactory_GetName(i - 1)
						contents[id] = n
						total = total + n
						unlisted = unlisted or not in_list(id)
					end
				end
				if not unlisted then c.kind, c.contents, c.total = k.kind, contents, total end
				break
			end
		end
	end
	local line = line_of(item)
	c.name, c.sprite, c.key, c.family = line.name, line.sprite, line.key, line.family
	c.held_name = PC.game_item_name(item) or line.name
	return c
end

local function quick_inventory(player)
	for _, child in ipairs(EntityGetAllChildren(player) or {}) do
		if EntityGetName(child) == "inventory_quick" then return child end
	end
	return nil
end

-- The game is told to take a carried item (or wand) in hand: by its own start-up routine (the
-- header has why). False when the item isn't a child of inventory_quick.
-- (the item PC.equip_pending sees taken in hand: { entity, tries })
local equipping = nil
local function take_in_hand(player, inv2, e)
	local index, quick = nil, quick_inventory(player)
	for i, child in ipairs(quick and EntityGetAllChildren(quick) or {}) do
		if child == e then index = i - 1 end
	end
	if not index then return false end
	ComponentSetValue2(inv2, "mSavedActiveItemIndex", index)
	ComponentSetValue2(inv2, "mInitialized", false)
	ComponentSetValue2(inv2, "mActiveItem", e)
	ComponentSetValue2(inv2, "mForceRefresh", true)
	return true
end

-- The items the player carries (not the wands), in the inventory's order.
function PC.carried(player)
	local found, quick = {}, quick_inventory(player)
	if not quick then return found end
	for _, item in ipairs(EntityGetAllChildren(quick) or {}) do
		local c = item_of(item)
		if c then found[#found + 1] = c end
	end
	return found
end

local ITEM_SLOTS = 4

-- What is in each of the inventory's four slots for items: a list of four, each a carried
-- item (as PC.carried has them) or false for an empty slot, the first slot first.
function PC.item_slots(player)
	local slots = {}
	for slot = 1, ITEM_SLOTS do slots[slot] = false end
	for _, c in ipairs(PC.carried(player)) do
		local ic = EntityGetFirstComponentIncludingDisabled(c.entity, "ItemComponent")
		local x = ic and ComponentGetValue2(ic, "inventory_slot")
		if x and x >= 0 and x < ITEM_SLOTS and not slots[x + 1] then slots[x + 1] = c end
	end
	return slots
end

-- The items on their way into the cellar: the held one, until the game has put it away.
local pending = {}
local function is_pending(e)
	for _, p in ipairs(pending) do
		if p.entity == e then return true end
	end
	return false
end

-- What a Store button would take: one carried item (which: its entity). Returns it in a list
-- (a button once took several: PC.store and the Store buttons' drawing still go by a list),
-- or nil and why the button can't be used now (for its tooltip; nil for none: an item on its
-- way into the cellar, or one no longer carried).
function PC.to_store(player, which)
	local S = PC.text.store
	local c
	for _, carried in ipairs(PC.carried(player)) do
		if carried.entity == which then c = carried end
	end
	if not c or is_pending(c.entity) then return nil end
	if c.other_mod then return nil, PC.fill(S.other_mod, { mod = c.other_mod }) end
	if c.fixed then return nil, S.fixed end
	return { c }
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

-- The kept items ----------------------------------------------------------------------------------

-- The player's child the kept items are children of; made when the first item is kept.
local function holder_of(player, make)
	for _, child in ipairs(EntityGetAllChildren(player) or {}) do
		if EntityGetName(child) == HOLDER then return child end
	end
	if not make then return nil end
	local holder = EntityCreateNew(HOLDER)
	EntityAddChild(player, holder)
	PC.log("made the player's child for kept items: " .. tostring(holder))
	return holder
end

-- Moves a carried item, as it is, to the kept ones. The one place an item is moved there, so
-- the last guard too: never a wand, one another mod manages, the Sampo or a potion mimic.
local function keep(player, e)
	if EntityHasTag(e, "wand") or other_mod_has(e) or fixed(e) then
		PC.log("item " .. e .. " NOT kept: a wand, another mod's, the Sampo or a potion mimic")
		return false
	end
	local holder = holder_of(player, true)
	EntityRemoveFromParent(e)
	EntityAddChild(holder, e)
	return true
end

-- The kept items, as the list shows them: the ones with the same name and picture are one
-- line. PC.item_line's lines, with their entities and count, by name.
function PC.kept_items(player)
	local groups, by_key = {}, {}
	local holder = player and holder_of(player, false)
	for _, e in ipairs(holder and EntityGetAllChildren(holder) or {}) do
		if EntityGetIsAlive(e) then
			local line = line_of(e)
			local g = by_key[line.key]
			if not g then
				g = line
				by_key[g.key] = g
				groups[#groups + 1] = g
			end
			g.entities[#g.entities + 1] = e
			g.count = g.count + 1
		end
	end
	table.sort(groups, function(a, b)
		if a.lower ~= b.lower then return a.lower < b.lower end
		return a.key < b.key
	end)
	return groups
end

-- A Store button: each flask and pouch it names is poured into the cellar
-- (what it held added to the amounts, itself to the empty ones); every other item is kept as
-- it is, the one in the player's hand once the game has put it away (PC.store_pending).
function PC.store(player, which)
	local found, why = PC.to_store(player, which)
	if not found then PC.message(why) return end
	-- (the selected slot stays as it is shown: the slot this empties would otherwise become it,
	-- being the first free one or the chosen one an item was in; reported from play. With no
	-- slot free none is shown, and a slot chosen is kept)
	PC.chosen_slot = PC.target_slot(player) or PC.chosen_slot
	local inv2, quick = PC.inventory2(player), quick_inventory(player)
	local held = inv2 and ComponentGetValue2(inv2, "mActiveItem")
	local going = {}
	for _, c in ipairs(found) do going[c.entity] = true end
	-- (what the game is to hold in place of a held item that goes: a wand, else an item that
	-- stays (not one on its way into the cellar already), else none)
	local function instead(e)
		local other = 0
		for _, o in ipairs(EntityGetAllChildren(quick) or {}) do
			if o ~= e and not going[o] and not is_pending(o) and EntityGetIsAlive(o) and (other == 0 or (EntityHasTag(o, "wand") and not EntityHasTag(other, "wand"))) then other = o end
		end
		return other
	end
	-- (the game is told at once, and PC.equip_pending sees that it does: an item on its way
	-- into the cellar is no longer one to take in hand)
	if equipping and going[equipping.entity] then equipping = nil end
	local function hold_instead(other)
		if other ~= 0 and take_in_hand(player, inv2, other) then
			equipping = { entity = other, tries = 1 }
		else
			ComponentSetValue2(inv2, "mActiveItem", 0)
		end
	end
	local stored, last, parts = 0, nil, {}
	for _, c in ipairs(found) do
		if c.kind ~= "misc" then
			-- (a held flask or pouch: the game is to hold another item, or it goes on naming the
			-- one taken as the one in hand: seen in play)
			local other = c.entity == held and inv2 and instead(c.entity)
			if other then
				hold_instead(other)
				PC.kept = nil
			end
			if take(c) then
				for id, n in pairs(c.contents) do PC.add_amount(id, n) end
				PC.add_empty(c.kind)
				stored, last = stored + 1, c
				local has = {}
				for id, n in pairs(c.contents) do has[#has + 1] = id .. " " .. tostring(n) end
				table.sort(has)
				parts[#parts + 1] = c.kind .. " " .. c.entity .. " (" .. (#has > 0 and table.concat(has, ", ") or "empty") .. ")" .. (other and (", held: held instead: " .. tostring(other)) or "")
			end
		elseif c.entity == held and inv2 then
			-- the held one: the game is to hold another item first and put this one away
			local other = instead(c.entity)
			hold_instead(other)
			-- (the kit's note of the held item, for a turn of the wheel: it is to follow this)
			PC.kept = nil
			pending[#pending + 1] = { entity = c.entity, since = PC.frame, name = c.name }
			stored, last = stored + 1, c
			parts[#parts + 1] = "item " .. c.entity .. " (" .. c.name .. ", held: once the game has put it away; held instead: " .. tostring(other) .. ")"
		elseif keep(player, c.entity) then
			stored, last = stored + 1, c
			parts[#parts + 1] = "item " .. c.entity .. " (" .. c.name .. ")"
		end
	end
	PC.save_cellar()
	if stored > 0 then PC.sound("store") end
	-- (the game's inventory shows an item gone only after a refresh)
	if inv2 then ComponentSetValue2(inv2, "mForceRefresh", true) end
	PC.log("stored: " .. table.concat(parts, "; "))
	local M = PC.text.message
	if stored == 1 then
		PC.message(PC.fill(M.stored, { name = last.kind == "misc" and last.name or PC.text.panel.container[last.kind] }))
	end
end

-- Each frame: an item that was held when it was stored is moved to the kept ones once the
-- game has put it away (it names another as the one in hand), or after LET_GO_FRAMES.
function PC.store_pending(player)
	if #pending == 0 then return end
	local inv2, quick, still = PC.inventory2(player), quick_inventory(player), {}
	for _, p in ipairs(pending) do
		local e = p.entity
		if not EntityGetIsAlive(e) or EntityGetParent(e) ~= quick then
			PC.log("item " .. e .. " is no longer carried: not kept")
		else
			local in_hand = inv2 and ComponentGetValue2(inv2, "mActualActiveItem")
			local waited = PC.frame - p.since
			if in_hand ~= e or waited >= LET_GO_FRAMES then
				if in_hand == e then
					-- (put away as the game puts a carried item away)
					EntitySetComponentsWithTagEnabled(e, "enabled_in_world", false)
					EntitySetComponentsWithTagEnabled(e, "enabled_in_hand", false)
					EntitySetComponentsWithTagEnabled(e, "enabled_in_inventory", true)
				end
				if keep(player, e) then
					PC.log("item " .. e .. " (" .. tostring(p.name) .. ") kept after " .. waited .. " frames" .. (in_hand == e and ": the game still had it in hand, the mod put it away" or ""))
				end
				if inv2 then ComponentSetValue2(inv2, "mForceRefresh", true) end
			else
				still[#still + 1] = p
			end
		end
	end
	pending = still
end

-- Making ----------------------------------------------------------------------------------------

local EMPTY = {
	flask = "data/entities/items/pickup/potion_empty.xml",
	pouch = "mods/" .. PC.kit.mod .. "/files/entities/pouch_empty.xml",
	jar = "mods/" .. PC.kit.mod .. "/files/entities/jar_empty.xml",
	bottle = "mods/" .. PC.kit.mod .. "/files/entities/bottle_empty.xml",
	alchemist = "mods/" .. PC.kit.mod .. "/files/entities/alchemist_empty.xml",
	-- (the game's own: it has no script that fills it, it comes holding oil and fire, which
	-- PC.make takes out of any new one that holds something)
	cocktail = "data/entities/projectiles/cocktail.xml",
}
-- The scripts that fill a flask or a pouch as it is made: a new one must not run its own.
local FILLS = { ["data/scripts/items/potion.lua"] = true, ["data/scripts/items/powder_stash.lua"] = true, ["data/scripts/items/potion_aggressive.lua"] = true }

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

-- The slot a new item goes in (a made flask or pouch, a retrieved item): the one chosen on
-- the page (a click on an empty slot's button: PC.chosen_slot, counted from 0, for the
-- session) while no carried item is in it, else the first that none is in; nil for none.
PC.chosen_slot = nil
local function free_item_slot(player)
	local taken, quick = {}, quick_inventory(player)
	if not quick then return nil end
	for _, item in ipairs(EntityGetAllChildren(quick) or {}) do
		local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
		if ic and EntityGetIsAlive(item) and not EntityHasTag(item, "wand") then
			taken[(ComponentGetValue2(ic, "inventory_slot"))] = true
		end
	end
	if PC.chosen_slot and not taken[PC.chosen_slot] then return PC.chosen_slot end
	for slot = 0, ITEM_SLOTS - 1 do
		if not taken[slot] then return slot end
	end
end
PC.target_slot = free_item_slot

-- Whether a new container can be made now: the cellar has an empty one, and the inventory a
-- free slot for it. Otherwise nil and why (what the grey button says).
function PC.can_make(player)
	local S = PC.text.mix
	if not PC.has_empty(PC.container()) then return nil, S.no_empty end
	if PC.free_item_slots(player) < 1 then return nil, S.no_slot_button end
	return true
end

-- Mix: one of the cellar's empty containers, the one chosen on the Mix page (PC.container),
-- is given to the player, holding what is picked, which the cellar then has less of. With
-- nothing picked it is given empty. What is picked stays picked, as far as there is still
-- that much.
-- With everything unlimited (PC.infinite) the new one is made of nothing the cellar holds:
-- neither what goes in nor the empty one is taken from it.
function PC.make(player)
	local ok, why = PC.can_make(player)
	if not ok then PC.message(why) return end
	local infinite = PC.infinite()
	local container = PC.container()
	-- what goes in: what is picked, in the order it was added, no more of a material than
	-- there is, no more in all than one holds
	local contents, room = {}, PC.CAPACITY[container]
	for _, p in ipairs(PC.picked_list()) do
		local n = math.min(p.amount, infinite and p.amount or (PC.amounts[p.id] or 0), room)
		if n > 0 then
			contents[#contents + 1] = { p.id, n }
			room = room - n
		end
	end
	local x, y = EntityGetTransform(player)
	local e = EntityLoad(EMPTY[container], x, y)
	if not e or e == 0 then
		PC.log("NOT made: the game gave no entity for " .. EMPTY[container])
		return
	end
	-- (it is to be empty, and to stay so: should it have come with a script that fills it
	-- still switched on, or with something in it, that is undone and logged)
	for _, lc in ipairs(EntityGetComponentIncludingDisabled(e, "LuaComponent") or {}) do
		if FILLS[ComponentGetValue2(lc, "script_source_file") or ""] and ComponentGetIsEnabled(lc) then
			EntitySetComponentIsEnabled(e, lc, false)
			PC.log("the new " .. container .. " " .. e .. " had its filling script switched on: switched off")
		end
	end
	local mi = EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")
	local came_with = 0
	for _, n in ipairs(mi and ComponentGetValue2(mi, "count_per_material_type") or {}) do came_with = came_with + n end
	if came_with > 0 then
		RemoveMaterialInventoryMaterial(e)
		PC.log("the new " .. container .. " " .. e .. " came holding " .. came_with .. ": emptied")
	end
	local parts = {}
	for _, c in ipairs(contents) do
		AddMaterialInventoryMaterial(e, c[1], c[2])
		if not infinite then PC.take_amount(c[1], c[2]) end
		parts[#parts + 1] = c[1] .. " " .. tostring(c[2])
	end
	if not infinite then PC.take_empty(container) end
	-- (its slot: the game chooses none for it)
	local slot = free_item_slot(player)
	local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
	if slot and ic then ComponentSetValue2(ic, "inventory_slot", slot, 0) end
	GamePickUpInventoryItem(player, e, false)
	PC.equip(e)
	PC.settle_picked()
	PC.save_cellar()
	PC.log("made: " .. container .. " " .. e .. " (" .. (#parts > 0 and table.concat(parts, ", ") or "empty") .. "), item slot " .. tostring(slot) .. (infinite and ", everything unlimited: nothing taken from the cellar" or ""))
	-- (with nothing picked an empty one is taken out of the cellar, not made: its message is
	-- the one of an item retrieved)
	PC.message(PC.fill(#parts > 0 and PC.text.message.made or PC.text.message.retrieved, { name = PC.text.panel.container[container] }))
end

-- An item given back or made is taken in hand (asked for in play): the game is told to hold it
-- (`take_in_hand`, as when an item held is stored, above), from the frame after it was
-- given, while no mouse button is held (the press that gave it may still be), each frame
-- until the game has been told, has run its routine and has the item in hand
-- (mActualActiveItem), for at most EQUIP_FRAMES.
-- One that isn't carried when its turn comes (the inventory had no room for it) is left. A
-- later one takes the place of one still waiting.
local EQUIP_FRAMES = 30
function PC.equip(e) equipping = { entity = e, tries = 0 } end
-- For the log (reported from play: a flask kept whole and given back "didn't seem to go into
-- my hand", while the log had it taken in hand): how many of the item's parts that the game
-- switches on for the hand are on as it is taken, and, for WATCH_FRAMES after, the frame the
-- game is first told to hold, or holds, another. Nothing is changed by it.
local WATCH_FRAMES = 180
local watching = nil    -- { entity, since }
local function hand_parts(e)
	local on, all = 0, 0
	for _, c in ipairs(EntityGetAllComponents(e) or {}) do
		if ComponentHasTag(c, "enabled_in_hand") then
			all = all + 1
			if ComponentGetIsEnabled(c) then on = on + 1 end
		end
	end
	return on .. " of " .. all
end
local function watch_hand(inv2)
	local w = watching
	if not w then return end
	local told, holds = inv2 and ComponentGetValue2(inv2, "mActiveItem"), inv2 and ComponentGetValue2(inv2, "mActualActiveItem")
	local after = PC.frame - w.since
	if told ~= w.entity or holds ~= w.entity then
		PC.log("item " .. w.entity .. " no longer in hand " .. after .. " frames after it was taken: the game is told to hold " .. tostring(told) .. " and holds " .. tostring(holds)
			.. " (the cellar " .. (PC.cellar_open and "open" or "closed") .. ", the wheel " .. tostring(PC.buttons and PC.buttons.wheel or 0) .. ", in-hand parts on: " .. (EntityGetIsAlive(w.entity) and hand_parts(w.entity) or "gone") .. ")")
		watching = nil
	elseif after >= WATCH_FRAMES then
		PC.log("item " .. w.entity .. " still in hand after " .. after .. " frames (in-hand parts on: " .. hand_parts(w.entity) .. ")")
		watching = nil
	end
end
function PC.equip_pending(player)
	watch_hand(PC.inventory2(player))
	local q = equipping
	if not q then return end
	local e, inv2 = q.entity, PC.inventory2(player)
	if not inv2 or not EntityGetIsAlive(e) or EntityGetParent(e) ~= quick_inventory(player) then
		PC.log("item " .. e .. " not taken in hand: it isn't carried")
		equipping = nil
		return
	end
	if PC.button_held() then return end
	if q.tries > 0 and ComponentGetValue2(inv2, "mInitialized") ~= false
		and ComponentGetValue2(inv2, "mActualActiveItem") == e and ComponentGetValue2(inv2, "mActiveItem") == e then
		PC.log("item " .. e .. " taken in hand (in-hand parts on: " .. hand_parts(e) .. ", after " .. q.tries .. " tellings)")
		equipping = nil
		watching = { entity = e, since = PC.frame }
		return
	end
	if q.tries >= EQUIP_FRAMES then
		PC.log("item " .. e .. " NOT taken in hand: the game didn't hold it in " .. EQUIP_FRAMES .. " frames")
		equipping = nil
		return
	end
	q.tries = q.tries + 1
	take_in_hand(player, inv2, e)
	-- (the kit's note of the held item, for a turn of the wheel: it is to follow this)
	PC.kept = nil
end

-- Manage Items: one of the kept items of a line (key: as PC.kept_items has it) is put
-- back into the inventory, in its first free slot for items, as it was when it was stored.
-- Returns nil and why when the inventory has no room.
function PC.can_retrieve(player)
	if PC.free_item_slots(player) < 1 then return nil, PC.text.mix.no_slot end
	return true
end
-- With everything unlimited (PC.infinite) an item the game has a file for is given new, made
-- from that file as the game makes it, and the kept ones stay where they are. A stone tablet
-- is made as the anvil makes it: its file, given the name of the tablet it is of.
local function give_new(player, give, name)
	local x, y = EntityGetTransform(player)
	local e = EntityLoad(give.file, x, y)
	if not e or e == 0 then
		PC.log("NOT given: the game gave no entity for " .. give.file)
		return
	end
	if give.item_name then
		for _, c in ipairs(EntityGetComponentIncludingDisabled(e, "ItemComponent") or {}) do
			ComponentSetValue2(c, "item_name", give.item_name)
			if give.description then ComponentSetValue2(c, "ui_description", give.description) end
		end
		for _, c in ipairs(EntityGetComponentIncludingDisabled(e, "UIInfoComponent") or {}) do ComponentSetValue2(c, "name", give.item_name) end
		for _, c in ipairs(EntityGetComponentIncludingDisabled(e, "AbilityComponent") or {}) do ComponentSetValue2(c, "ui_name", give.item_name) end
	end
	local slot = free_item_slot(player)
	local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
	if slot and ic then ComponentSetValue2(ic, "inventory_slot", slot, 0) end
	GamePickUpInventoryItem(player, e, false)
	PC.sound("retrieve")
	PC.equip(e)
	PC.log("given new (everything unlimited): item " .. e .. " (" .. name .. ") from " .. give.file .. ", item slot " .. tostring(slot))
	PC.message(PC.fill(PC.text.message.retrieved, { name = name }))
end
-- Which of a line's kept items a click gives back: the last one kept.
local function next_out(g) return g.entities[#g.entities] end
function PC.retrieve(player, key)
	local ok, why = PC.can_retrieve(player)
	if not ok then PC.message(why) return end
	local give = PC.infinite() and PC.item_give(key)
	if give then return give_new(player, give, give.name) end
	local quick = quick_inventory(player)
	for _, g in ipairs(PC.kept_items(player)) do
		if g.key == key then
			local e = next_out(g)
			local slot = free_item_slot(player)
			local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
			if slot and ic then ComponentSetValue2(ic, "inventory_slot", slot, 0) end
			EntityRemoveFromParent(e)
			EntityAddChild(quick, e)
			local inv2 = PC.inventory2(player)
			if inv2 then ComponentSetValue2(inv2, "mForceRefresh", true) end
			PC.sound("retrieve")
			PC.equip(e)
			PC.log("retrieved: item " .. e .. " (" .. g.name .. "), item slot " .. tostring(slot))
			PC.message(PC.fill(PC.text.message.retrieved, { name = g.name }))
			return
		end
	end
end

-- What an item entity has of its own (PC.item_state: files/game_items.lua), for a tooltip;
-- nil for nothing. most_first: the materials it holds, the most first (the game's order
-- among equal amounts), as the game names them; otherwise in the game's order.
local function entity_state(e, most_first)
	local contents = nil
	local mi = EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")
	if mi then
		local sucker = EntityGetFirstComponentIncludingDisabled(e, "MaterialSuckerComponent")
		local holds = sucker and ComponentGetValue2(sucker, "barrel_size") or 0
		contents = { container = sucker ~= nil }
		local counts = ComponentGetValue2(mi, "count_per_material_type")
		for i, n in ipairs(type(counts) == "table" and counts or {}) do
			if n > 0 then contents[#contents + 1] = { id = CellFactory_GetName(i - 1), n = n, holds = holds, type = i - 1 } end
		end
		if most_first then table.sort(contents, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.type < b.type end) end
	end
	local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
	return PC.item_state({
		has = function(what, value)
			if what == "tag" then return EntityHasTag(e, value) end
			for _, c in ipairs(EntityGetComponentIncludingDisabled(e, "LuaComponent") or {}) do
				if ComponentGetValue2(c, "script_kick") == value then return true end
			end
			return false
		end,
		var = function(name)
			for _, c in ipairs(EntityGetComponentIncludingDisabled(e, "VariableStorageComponent") or {}) do
				if ComponentGetValue2(c, "name") == name then return ComponentGetValue2(c, "value_int") end
			end
			return nil
		end,
		description = ic and ComponentGetValue2(ic, "ui_description") or nil,
		contents = contents,
	})
end

-- What the one a click on a line (g: as PC.kept_items has it) gives back has of its own,
-- for the line's tooltip; nil for nothing. With everything unlimited, an item the game has a
-- file for is given new: what a new one has.
function PC.retrieve_state(g)
	if PC.infinite() and PC.item_give(g.key) then return PC.item_file_state(g.key) end
	local e = g.entities and next_out(g)
	if not e or not EntityGetIsAlive(e) then return nil end
	return entity_state(e)
end

-- How full a carried flask or pouch is, as the game says it in its name: what it holds of
-- its MaterialSuckerComponent's barrel_size, times a hundred, rounded up; nil for one that
-- holds nothing.
function PC.carried_fullness(e)
	local mi = EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")
	if not mi then return nil end
	local counts, total = ComponentGetValue2(mi, "count_per_material_type"), 0
	for i, n in ipairs(type(counts) == "table" and counts or {}) do if i > 1 then total = total + n end end
	if total <= 0 then return nil end
	local sucker = EntityGetFirstComponentIncludingDisabled(e, "MaterialSuckerComponent")
	local holds = sucker and ComponentGetValue2(sucker, "barrel_size") or total
	return math.ceil(total / holds * 100)
end

-- What a carried item has of its own, for its Store button's tooltip: the materials it holds,
-- most first, or what else it has; nil for nothing (an empty flask: its name says so).
function PC.carried_state(e)
	if not EntityGetIsAlive(e) then return nil end
	local lines = entity_state(e, true)
	if lines and #lines == 1 and lines[1] == PC.text.item.state.empty then return nil end
	return lines
end
