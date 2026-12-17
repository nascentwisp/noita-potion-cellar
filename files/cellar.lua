-- Potion Cellar: what the cellar holds: how much of each material, and how many empty flasks
-- and pouches. No entity is read or changed here (files/items.lua does that).
--
-- An amount is in the game's own measure: a flask holds 1000, a pouch 1500. It is kept by the
-- material's id, so every line of the list that stands for a material reads the one value.
-- A flask or a pouch that is stored is taken whole: what it holds is added to the amounts, and
-- the flask or pouch itself is one more of the empty ones.
-- To take some out again, the player picks how much of each substance goes into one new
-- flask (the lines with a flask: liquids and gases) and into one new pouch (the lines with a
-- pouch: powders), by dragging on a substance's line on a Mix page: PC.picked. What is
-- picked stays as it is after a flask or pouch is made of it, for another of the same, until
-- it is reset (asked for in play). It is kept by material id as the amounts are, and in the
-- order the materials were added (PC.pick_order): the page shows the new flask filling up in
-- layers, the first added at the bottom (asked for in play).
-- All of it is saved with the run, in three of the run's values.
-- (The stored items that aren't flasks or pouches are kept as themselves: files/items.lua.)

local AMOUNTS_KEY, EMPTIES_KEY, PICKED_KEY = PC.kit.run .. "amounts", PC.kit.run .. "empties", PC.kit.run .. "picked"

PC.HOLDS = { flask = 1000, pouch = 1500 }   -- what the game's flask and pouch hold
PC.amounts = {}                             -- by material id; only the ones there is some of
PC.empties = { flask = 0, pouch = 0 }
PC.picked = { flask = {}, pouch = {} }     -- for one new flask, and one new pouch: by material id, how much
PC.pick_order = { flask = {}, pouch = {} } -- and those materials in the order they were added

-- Keeps the order in step with what is picked: a material no longer picked leaves it, one
-- newly picked is added at its end (several at once: by their ids).
local function settle_order(kind)
	local picked, kept, has = PC.picked[kind], {}, {}
	for _, id in ipairs(PC.pick_order[kind]) do
		if picked[id] and not has[id] then
			kept[#kept + 1] = id
			has[id] = true
		end
	end
	local new = {}
	for id in pairs(picked) do
		if not has[id] then new[#new + 1] = id end
	end
	table.sort(new)
	for _, id in ipairs(new) do kept[#kept + 1] = id end
	PC.pick_order[kind] = kept
end

-- Reads what the run has saved ("water=658;oil=300" and "3,1": flasks, pouches).
function PC.load_cellar()
	PC.amounts = {}
	for id, n in string.gmatch(GlobalsGetValue(AMOUNTS_KEY, ""), "([^=;]+)=([%d%.]+)") do
		n = tonumber(n)
		if n and n > 0 then PC.amounts[id] = n end
	end
	local flasks, pouches = string.match(GlobalsGetValue(EMPTIES_KEY, ""), "^(%d+),(%d+)$")
	PC.empties = { flask = tonumber(flasks) or 0, pouch = tonumber(pouches) or 0 }
	-- ("flask:water=500;flask:oil=200;pouch:sand=300": each kind's in the order they were added)
	PC.picked, PC.pick_order = { flask = {}, pouch = {} }, { flask = {}, pouch = {} }
	for kind, id, n in string.gmatch(GlobalsGetValue(PICKED_KEY, ""), "(%a+):([^=;]+)=([%d%.]+)") do
		n = tonumber(n)
		if PC.picked[kind] and n and n > 0 and not PC.picked[kind][id] then
			PC.picked[kind][id] = n
			table.insert(PC.pick_order[kind], id)
		end
	end
	local kinds = 0
	for _ in pairs(PC.amounts) do kinds = kinds + 1 end
	PC.log("the cellar holds " .. kinds .. " materials, " .. PC.empties.flask .. " empty flasks and " .. PC.empties.pouch .. " empty pouches")
end

function PC.save_cellar()
	local parts = {}
	for id, n in pairs(PC.amounts) do parts[#parts + 1] = id .. "=" .. tostring(n) end
	table.sort(parts)
	PC.set_run_value(AMOUNTS_KEY, table.concat(parts, ";"))
	PC.set_run_value(EMPTIES_KEY, PC.empties.flask .. "," .. PC.empties.pouch)
	parts = {}
	for _, kind in ipairs({ "flask", "pouch" }) do
		settle_order(kind)
		for _, id in ipairs(PC.pick_order[kind]) do parts[#parts + 1] = kind .. ":" .. id .. "=" .. tostring(PC.picked[kind][id]) end
	end
	PC.set_run_value(PICKED_KEY, table.concat(parts, ";"))
end

-- More of a material; one more empty flask or pouch (kind: "flask" or "pouch").
function PC.add_amount(id, n)
	if n > 0 then PC.amounts[id] = (PC.amounts[id] or 0) + n end
end
function PC.add_empty(kind) PC.empties[kind] = PC.empties[kind] + 1 end

-- How much there is of a line's substance (s: one of PC.substances_shown's): of all the
-- materials the line stands for.
function PC.amount(s)
	local n = 0
	for _, id in ipairs(s.ids) do n = n + (PC.amounts[id] or 0) end
	return n
end

-- How full that is, as the game says it of a flask: of what one flask holds (one pouch, for a
-- line with a pouch), in hundredths rounded up (so 1 for the least there can be; over 100
-- for more than one flask's worth).
function PC.percent_of(amount, kind) return math.ceil(amount * 100 / PC.HOLDS[kind]) end
function PC.percent(s) return PC.percent_of(PC.amount(s), s.icon) end

-- Picking -------------------------------------------------------------------------------------

-- How much is picked of a line's substance (for a new flask, or a new pouch: as its picture
-- is), and of everything for a new one of a kind ("flask" or "pouch").
function PC.picked_of(s)
	local n, picked = 0, PC.picked[s.icon]
	for _, id in ipairs(s.ids) do n = n + (picked[id] or 0) end
	return n
end
function PC.picked_total(kind)
	local n = 0
	for _, amount in pairs(PC.picked[kind]) do n = n + amount end
	return n
end
-- What is picked for a new one of a kind, in the order it was added: { { id, amount }, ... }.
function PC.picked_list(kind)
	settle_order(kind)
	local list = {}
	for i, id in ipairs(PC.pick_order[kind]) do list[i] = { id = id, amount = PC.picked[kind][id] } end
	return list
end

-- The most that can be picked of a line's substance: what there is of it, and no more than
-- what the other lines leave of one flask (or pouch): all that is picked goes into one.
function PC.pick_max(s)
	local others = PC.picked_total(s.icon) - PC.picked_of(s)
	return math.max(0, math.min(PC.amount(s), PC.HOLDS[s.icon] - others))
end

-- Picks that much of a line's substance (no more than PC.pick_max). A line that stands for
-- several materials gives of them in their order, the plain one first, each as much as there
-- is of it.
function PC.set_picked(s, amount)
	local left, picked = math.max(0, math.min(amount, PC.pick_max(s))), PC.picked[s.icon]
	for _, id in ipairs(s.ids) do
		local n = math.min(left, PC.amounts[id] or 0)
		picked[id] = n > 0 and n or nil
		left = left - n
	end
	settle_order(s.icon)
end

-- Nothing is picked for a new one of that kind any more.
function PC.reset_picked(kind) PC.picked[kind], PC.pick_order[kind] = {}, {} end

-- After the amounts have changed (a flask was made): each material keeps what was picked of
-- it, as far as there is still that much.
function PC.settle_picked()
	for _, kind in ipairs({ "flask", "pouch" }) do
		local picked = PC.picked[kind]
		local ids = {}
		for id in pairs(picked) do ids[#ids + 1] = id end
		for _, id in ipairs(ids) do
			local keep = math.min(picked[id], PC.amounts[id] or 0)
			picked[id] = keep > 0 and keep or nil
		end
		settle_order(kind)
	end
end

-- Less of a material (it went into a new flask or pouch); one empty flask or pouch fewer.
function PC.take_amount(id, n)
	local left = (PC.amounts[id] or 0) - n
	PC.amounts[id] = left > 0 and left or nil
end
function PC.take_empty(kind) PC.empties[kind] = math.max(0, PC.empties[kind] - 1) end
