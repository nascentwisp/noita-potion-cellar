-- Potion Cellar: the Store Items page's lines under the page names (the part of the panel
-- between its title bar and its options is the mod's own: files/ui/pages.lua), there also
-- while the panel's options are hidden:
--   Store all:
--   Held item / All items               the held item, or every one carried, is taken into the
--                                       cellar (asked for in play: as the sister mod's Store
--                                       all buttons are; for all items, not only flasks and
--                                       pouches)
--   Containers: (flask) 2 (pouch) 1     how many empty flasks and pouches the cellar has (the
--                                       pictures asked for in play)
-- and what the Mix pages' lines share with them (files/ui/mix.lua): PC.part.
--
-- A button is white while it can be used, with no tooltip. Otherwise it is grey plain text
-- (not a button, so the game doesn't light it up under the mouse) with a tooltip that says
-- why it can't be used: only that. A button that a click on it has just greyed out (the item
-- it took was the held one) doesn't show that tooltip until the mouse has moved off it
-- (PC.ui.store_clicked: which one).

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

W.ID.STORE_HELD, W.ID.STORE_ALL = 2110, 2111
-- (each of the two pictures has two: its outline's, then its own)
W.ID.EMPTY_FLASK, W.ID.EMPTY_POUCH = 2112, 2114

local BETWEEN = " " .. T.between .. " "

PC.part = {}
local Part = PC.part

-- A button: { id, key (its name in PC.ui.store_clicked), label(), can(player): true, or nil
-- and why (nil for no tooltip), act(player) }.
function Part.button(gui, player, b, x, y, plain)
	local can, why = b.can(player)
	local label, hovered = b.label(), nil
	if can then
		local clicked
		clicked, hovered = W.button(gui, b.id, x, y, label, W.WHITE, plain)
		if clicked then
			b.act(player)
			PC.ui.store_clicked = b.key
			return
		end
		-- (plain text has no mouse on it as far as the game says: the note is kept meanwhile)
		if plain then return end
	else
		hovered = W.label(gui, x, y, label, W.DIM)
		if why and PC.ui.store_clicked ~= b.key then W.tooltip(gui, why) end
	end
	if PC.ui.store_clicked == b.key and not hovered then PC.ui.store_clicked = nil end
end

-- The count of empty ones: the label, then for each kind ("flask", "pouch": kinds) its
-- picture, the padding, and its number; the padding after the label, twice the padding
-- between two kinds. Draws it when given a place, and returns its width.
local EMPTY_ID = { flask = W.ID.EMPTY_FLASK, pouch = W.ID.EMPTY_POUCH }
function Part.empties(gui, kinds, x, y)
	local pad, at = PC.list.padding(), 0
	local text_y = y and y + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP
	if y then W.text(gui, x, text_y, T.empties, W.LABEL) end
	at = W.text_width(gui, T.empties)
	for i, kind in ipairs(kinds) do
		at = at + (i == 1 and pad or 2 * pad)
		if y then PC.list.draw_empty(gui, EMPTY_ID[kind], x + at, y, kind) end
		at = at + PC.list.PICTURE_SIZE + pad
		local n = PC.fill(T.empty_count, { n = PC.empties[kind] })
		if y then W.text(gui, x + at, text_y, n, W.WHITE) end
		at = at + W.text_width(gui, n)
	end
	return at
end

-- The two Store all buttons with the slash between them. Draws them when given a place, and
-- returns their width.
local STORE = {}
for i, which in ipairs({ "held", "all" }) do
	STORE[i] = {
		id = i == 1 and W.ID.STORE_HELD or W.ID.STORE_ALL, key = which,
		label = function() return T[which] end,
		can = function(player) local found, why = PC.to_store(player, which); return found ~= nil or nil, why end,
		act = function(player) PC.store(player, which) end,
	}
end
local function buttons(gui, player, x, y, plain)
	local at = 0
	for i, b in ipairs(STORE) do
		if i > 1 then
			if y then W.text(gui, x + at, y, BETWEEN, W.LABEL) end
			at = at + W.text_width(gui, BETWEEN)
		end
		if y then Part.button(gui, player, b, x + at, y, plain) end
		at = at + W.text_width(gui, b.label())
	end
	return at
end

PC.store_lines = {}
local Lines = PC.store_lines
local BOTH = { "flask", "pouch" }

-- Two lines of text and the pictures' line, the padding between what is seen of each: from
-- the first one's top to the last one's bottom.
function Lines.height()
	local pad = PC.list.padding()
	return 2 * (TEXT_INK + pad) + PC.list.PICTURE_SIZE
end

function Lines.min_width(gui)
	return math.max(W.text_width(gui, T.store_all), buttons(gui), Part.empties(gui, BOTH))
end

-- x, y: the left and top of the first line's letters; plain: the kit's, for a line of
-- buttons' rows (from the middle between its letters and the line above to the middle
-- between them and the line below, as the panel's boxes have theirs).
function Lines.draw(gui, player, x, y, w, plain)
	local pad = PC.list.padding()
	local pitch = TEXT_INK + pad
	W.text(gui, x, y - TEXT_TOP, T.store_all, W.LABEL)
	local at = y + pitch
	buttons(gui, player, x, at - TEXT_TOP, plain(at - pad / 2, at - pad / 2 + pitch))
	at = at + pitch
	Part.empties(gui, BOTH, x, at)
end
