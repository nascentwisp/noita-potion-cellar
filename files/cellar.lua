-- Potion Cellar: what the cellar holds: how much of each material, and how many empty flasks
-- and pouches. No entity is read or changed here (files/items.lua does that).
--
-- An amount is in the game's own measure: a flask holds 1000, a pouch 1500. It is kept by the
-- material's id, so every line of the list that stands for a material reads the one value.
-- A flask or a pouch that is stored is taken whole: what it holds is added to the amounts, and
-- the flask or pouch itself is one more of the empty ones.
-- All of it is saved with the run, in two of the run's values.

local AMOUNTS_KEY, EMPTIES_KEY = PC.kit.run .. "amounts", PC.kit.run .. "empties"

PC.HOLDS = { flask = 1000, pouch = 1500 }   -- what the game's flask and pouch hold
PC.amounts = {}                             -- by material id; only the ones there is some of
PC.empties = { flask = 0, pouch = 0 }

-- Reads what the run has saved ("water=658;oil=300" and "3,1": flasks, pouches).
function PC.load_cellar()
	PC.amounts = {}
	for id, n in string.gmatch(GlobalsGetValue(AMOUNTS_KEY, ""), "([^=;]+)=([%d%.]+)") do
		n = tonumber(n)
		if n and n > 0 then PC.amounts[id] = n end
	end
	local flasks, pouches = string.match(GlobalsGetValue(EMPTIES_KEY, ""), "^(%d+),(%d+)$")
	PC.empties = { flask = tonumber(flasks) or 0, pouch = tonumber(pouches) or 0 }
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
function PC.percent(s)
	return math.ceil(PC.amount(s) * 100 / PC.HOLDS[s.icon])
end
