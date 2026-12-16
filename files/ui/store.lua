-- Potion Cellar: the part of the panel under its title bar (the panel kit gives a mod such a
-- part: files/kit/panel.lua), five lines, there also while the panel's options are hidden:
--   Store all:
--   Held substance / All substances     the held flask or pouch, or every one carried, is
--                                       taken into the cellar (asked for in play: as the
--                                       sister mod's Store all buttons are)
--   Empty: (flask) 2 (pouch) 1          how many empty flasks and pouches the cellar has (the
--                                       pictures asked for in play)
--   Make: Potion 50% / Pouch 0%         a new flask, or pouch, holding what is picked for it
--                                       in the list (files/ui/list.lua): the number is how
--                                       full it will be
--   Reset: Potion / Pouch               nothing is picked for it any more (what is picked
--                                       stays picked when one is made: asked for in play)
--
-- A button is white while it can be used, with no tooltip. Otherwise it is grey plain text
-- (not a button, so the game doesn't light it up under the mouse); a Store all or a Make
-- button then has a tooltip that says why it can't be used: only that. A button that a click
-- on it has just greyed out (the flask it took was the held one, the cellar's last empty
-- flask was made into a potion) doesn't show that tooltip until the mouse has moved off it
-- (PC.ui.store_clicked: which one).

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

W.ID.STORE_HELD, W.ID.STORE_ALL = 2110, 2111
-- (each of the two pictures has two: its outline's, then its own)
W.ID.EMPTY_FLASK, W.ID.EMPTY_POUCH = 2112, 2114
W.ID.MAKE_FLASK, W.ID.MAKE_POUCH, W.ID.RESET_FLASK, W.ID.RESET_POUCH = 2116, 2117, 2118, 2119

local BETWEEN = " " .. T.between .. " "

-- The buttons of a line: { id, key (its name in PC.ui.store_clicked), label(), can(player):
-- true, or nil and why (nil for no tooltip), act(player) }.
local STORE, MAKE, RESET = {}, {}, {}
for i, which in ipairs({ "held", "all" }) do
	STORE[i] = {
		id = i == 1 and W.ID.STORE_HELD or W.ID.STORE_ALL, key = which,
		label = function() return T[which] end,
		can = function(player) local found, why = PC.to_store(player, which); return found ~= nil or nil, why end,
		act = function(player) PC.store(player, which) end,
	}
end
for i, kind in ipairs({ "flask", "pouch" }) do
	MAKE[i] = {
		id = i == 1 and W.ID.MAKE_FLASK or W.ID.MAKE_POUCH, key = "make_" .. kind,
		label = function() return PC.fill(T["make_" .. kind], { percent = PC.percent_of(PC.picked_total(kind), kind) }) end,
		can = function(player) return PC.can_make(player, kind) end,
		act = function(player) PC.make(player, kind) end,
	}
	RESET[i] = {
		id = i == 1 and W.ID.RESET_FLASK or W.ID.RESET_POUCH, key = "reset_" .. kind,
		label = function() return T["reset_" .. kind] end,
		can = function() return PC.picked_total(kind) > 0 or nil end,
		act = function() PC.reset_picked(kind); PC.save_cellar() end,
	}
end

PC.store_part = {}
local Part = PC.store_part

local function a_button(gui, player, b, x, y, plain)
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

-- A line's two buttons with the slash between them, after its label if it has one on the
-- same line (the padding between). Draws them when given a place, and returns their width.
local function buttons(gui, player, label, pair, x, y, plain)
	local at = 0
	if label then
		if y then W.text(gui, x, y, label, W.LABEL) end
		at = W.text_width(gui, label) + PC.list.padding()
	end
	for i, b in ipairs(pair) do
		if i > 1 then
			if y then W.text(gui, x + at, y, BETWEEN, W.LABEL) end
			at = at + W.text_width(gui, BETWEEN)
		end
		if y then a_button(gui, player, b, x + at, y, plain) end
		at = at + W.text_width(gui, b.label())
	end
	return at
end

-- The count of empty ones: the label, then for the flask and for the pouch its picture, the
-- padding, and its number; the padding after the label, twice the padding between the two.
-- Draws it when given a place, and returns its width.
local EMPTIES = { { kind = "flask", id = W.ID.EMPTY_FLASK }, { kind = "pouch", id = W.ID.EMPTY_POUCH } }
local function empties(gui, x, y)
	local pad, at = PC.list.padding(), 0
	local text_y = y and y + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP
	if y then W.text(gui, x, text_y, T.empties, W.LABEL) end
	at = W.text_width(gui, T.empties)
	for i, e in ipairs(EMPTIES) do
		at = at + (i == 1 and pad or 2 * pad)
		if y then PC.list.draw_empty(gui, e.id, x + at, y, e.kind) end
		at = at + PC.list.PICTURE_SIZE + pad
		local n = PC.fill(T.empty_count, { n = PC.empties[e.kind] })
		if y then W.text(gui, x + at, text_y, n, W.WHITE) end
		at = at + W.text_width(gui, n)
	end
	return at
end

-- Two lines of text, the pictures' line, and two lines of text more, the padding between
-- what is seen of each: from the first one's top to the last one's bottom.
function Part.height()
	local pad = PC.list.padding()
	return 2 * (TEXT_INK + pad) + PC.list.PICTURE_SIZE + pad + (TEXT_INK + pad) + TEXT_INK
end

-- (the Make line is measured with both its numbers at their longest, so the panel's least
-- width doesn't change as substances are picked)
function Part.min_width(gui)
	local make = W.text_width(gui, T.make) + PC.list.padding()
		+ W.text_width(gui, PC.fill(T.make_flask, { percent = 100 }) .. BETWEEN .. PC.fill(T.make_pouch, { percent = 100 }))
	return math.max(W.text_width(gui, T.store_all), buttons(gui, nil, nil, STORE), empties(gui), make, buttons(gui, nil, T.reset, RESET))
end

-- x, y: the left and top of the first line's letters; plain: the kit's, for a line of
-- buttons' rows (from the middle between its letters and the line above to the middle
-- between them and the line below, as the panel's boxes have theirs).
function Part.draw(gui, player, x, y, w, plain)
	local pad = PC.list.padding()
	local pitch = TEXT_INK + pad
	local function plain_at(top) return plain(top - pad / 2, top - pad / 2 + pitch) end
	W.text(gui, x, y - TEXT_TOP, T.store_all, W.LABEL)
	local at = y + pitch
	buttons(gui, player, nil, STORE, x, at - TEXT_TOP, plain_at(at))
	at = at + pitch
	empties(gui, x, at)
	at = at + PC.list.PICTURE_SIZE + pad
	buttons(gui, player, T.make, MAKE, x, at - TEXT_TOP, plain_at(at))
	at = at + pitch
	buttons(gui, player, T.reset, RESET, x, at - TEXT_TOP, plain_at(at))
end
