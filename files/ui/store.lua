-- Potion Cellar: the part of the panel under its title bar (the panel kit gives a mod such a
-- part: files/kit/panel.lua): "Store all:", under it the two buttons "Held substance / All
-- substances" (asked for in play: as the sister mod's Store all buttons are), and under them
-- how many empty flasks and pouches the cellar has: "Empty:", then a flask's picture with
-- its number and a pouch's with its number (the pictures asked for in play). It is there
-- also while the panel's options are hidden.
--
-- A button is white while it can be used, with no tooltip. Otherwise it is grey plain text
-- (not a button, so the game doesn't light it up under the mouse), and its tooltip says why
-- it can't be used: only that. A button that a click on it has just greyed out (the flask it
-- took was the held one) doesn't show that tooltip until the mouse has moved off it
-- (PC.ui.store_clicked: which one).

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

W.ID.STORE_HELD, W.ID.STORE_ALL = 2110, 2111
-- (each of the two pictures has two: its outline's, then its own)
W.ID.EMPTY_FLASK, W.ID.EMPTY_POUCH = 2112, 2114
local BUTTONS = {
	{ id = W.ID.STORE_HELD, which = "held", label = T.held },
	{ id = W.ID.STORE_ALL, which = "all", label = T.all },
}
local BETWEEN = " " .. T.between .. " "

PC.store_part = {}
local Part = PC.store_part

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

-- Two lines of text, their letters the padding apart, and the pictures' line under them:
-- from the first one's top to the pictures' bottom.
function Part.height() return 2 * (TEXT_INK + PC.list.padding()) + PC.list.PICTURE_SIZE end

function Part.min_width(gui)
	local buttons = W.text_width(gui, BUTTONS[1].label .. BETWEEN .. BUTTONS[2].label)
	return math.max(W.text_width(gui, T.store_all), buttons, empties(gui))
end

local function store_button(gui, player, b, x, y, plain)
	local found, why = PC.to_store(player, b.which)
	local hovered
	if found then
		local clicked
		clicked, hovered = W.button(gui, b.id, x, y, b.label, W.WHITE, plain)
		if clicked then
			PC.store(player, b.which)
			PC.ui.store_clicked = b.which
			return
		end
		-- (plain text has no mouse on it as far as the game says: the note is kept meanwhile)
		if plain then return end
	else
		hovered = W.label(gui, x, y, b.label, W.DIM)
		if PC.ui.store_clicked ~= b.which then W.tooltip(gui, why) end
	end
	if PC.ui.store_clicked == b.which and not hovered then PC.ui.store_clicked = nil end
end

-- x, y: the left and top of the first line's letters (the pictures' top is the third line's); plain: the kit's, for the buttons'
-- rows (from the middle between their letters and the line above to the middle between them
-- and the line below, as the panel's boxes have theirs).
function Part.draw(gui, player, x, y, w, plain)
	local pad = PC.list.padding()
	local pitch = TEXT_INK + pad
	W.text(gui, x, y - TEXT_TOP, T.store_all, W.LABEL)
	local by = y + pitch
	local is_plain = plain(by - pad / 2, by - pad / 2 + pitch)
	local bx = x
	store_button(gui, player, BUTTONS[1], bx, by - TEXT_TOP, is_plain)
	bx = bx + W.text_width(gui, BUTTONS[1].label)
	W.text(gui, bx, by - TEXT_TOP, BETWEEN, W.LABEL)
	bx = bx + W.text_width(gui, BETWEEN)
	store_button(gui, player, BUTTONS[2], bx, by - TEXT_TOP, is_plain)
	empties(gui, x, y + 2 * pitch)
end
