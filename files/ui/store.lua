-- Potion Cellar: the Store Items page's lines under the page names (the part of the panel
-- between its title bar and its options is the mod's own: files/ui/pages.lua), there also
-- while the panel's options are hidden:
--   Containers: (flask) 2 (pouch) 1 ..  how many empty ones the cellar has of each container
--                                       (the pictures asked for in play), also of the ones
--                                       it has none of (asked for in play), which are faded;
--                                       on a next line where the panel's width hasn't room.
--                                       The first line, as on the Mix pages (asked for in
--                                       play: in the same place on the three pages)
--   Store: Held Item / All Items        the held item, or every one carried, is taken into the
--                                       cellar (asked for in play: as the sister mod's Store
--                                       all buttons are; for all items, not only flasks and
--                                       pouches; on one line with their label)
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
-- (each container's picture has two, its outline's, then its own; then four for its tooltip's
-- area: six for each of PC.CONTAINERS, in their order)
W.ID.EMPTY = 2140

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

-- The count of empty ones: the label, then for each container (kinds: of PC.CONTAINERS) its
-- picture, the padding, and its number; the padding after the label, twice the padding
-- between two containers. Where a part w wide hasn't room for the next one, it and the ones
-- after it are on a next line, from under the first one (w nil: all on one line). With
-- everything unlimited (PC.infinite) each number is the sign for that.
-- One the cellar has none of is faded, its number grey (as a substance there is none of).
-- choose (a Mix page with more than one container to make the new one in): { chosen (the
-- container it is made in), pick(container) }. The chosen one's number is white and the
-- others' grey; one of the others that there is an empty one of is lit while the mouse is on
-- its picture or number, and a press there chooses it.
-- Every container has a tooltip (asked for in play: all of them alike), its name (the
-- cocktail's picture is the flask's), and how much it holds when that isn't what a flask does.
local EMPTY_ID = {}
for i, c in ipairs(PC.CONTAINERS) do EMPTY_ID[c] = W.ID.EMPTY + 6 * (i - 1) end
local function container_tip(kind)
	local same = PC.CAPACITY[kind] == PC.CAPACITY[PC.FILLED_AS[kind]]
	return { T.container[kind], same and "" or PC.fill(T.container_holds, { percent = math.floor(PC.CAPACITY[kind] * 100 / PC.CAPACITY[PC.FILLED_AS[kind]] + 0.5) }) }
end
-- Where each is: { kind, x (from the part's left), line (from 0), n (its number, as text),
-- width }; then how many lines they take, and the least width the part needs for them (the
-- label and the widest one).
local function lay_out(gui, kinds, w)
	local pad = PC.list.padding()
	local first = W.text_width(gui, T.empties) + pad
	local places, at, line, least = {}, first, 0, first
	for i, kind in ipairs(kinds) do
		local n = PC.fill(T.empty_count, { n = PC.infinite() and T.infinite or PC.empties[kind] })
		local width = PC.list.PICTURE_SIZE + pad + W.text_width(gui, n)
		if i > 1 then
			if w and at + 2 * pad + width > w then line, at = line + 1, first else at = at + 2 * pad end
		end
		places[i] = { kind = kind, x = at, line = line, n = n, width = width }
		at = at + width
		least = math.max(least, first + width)
	end
	return places, line + 1, least
end
-- Their lines' height, from the first one's pictures' top to the last one's bottom.
function Part.empties_height(gui, kinds, w)
	local _, lines = lay_out(gui, kinds, w)
	return lines * (PC.list.PICTURE_SIZE + PC.list.padding()) - PC.list.padding()
end
function Part.empties_min_width(gui, kinds)
	local _, _, least = lay_out(gui, kinds)
	return least
end
function Part.empties(gui, kinds, x, y, w, choose)
	local pad, size = PC.list.padding(), PC.list.PICTURE_SIZE
	W.text(gui, x, y + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP, T.empties, W.LABEL)
	for _, p in ipairs((lay_out(gui, kinds, w))) do
		local kind, px, py = p.kind, x + p.x, y + p.line * (size + pad)
		local has = PC.has_empty(kind)
		local color = has and W.WHITE or W.DIM
		if choose and kind ~= choose.chosen then
			color = W.DIM
			if has and W.mouse_in(px, py, p.width, size) then
				color = W.VIEW
				if PC.buttons.pressed then choose.pick(kind) end
			end
		end
		PC.list.draw_empty(gui, EMPTY_ID[kind], px, py, kind, nil, has and 1 or PC.list.UNOWNED_ALPHA)
		W.text(gui, px + size + pad, py + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP, p.n, color)
		W.hit_area(gui, EMPTY_ID[kind] + 2, px, py, p.width, size, W.z - 2, container_tip(kind))
	end
end

-- The Store buttons' line: the label, the padding, then the two buttons with the slash
-- between them. Draws it when given a place, and returns its width.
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
	if y then W.text(gui, x, y, T.store_all, W.LABEL) end
	local at = W.text_width(gui, T.store_all) + PC.list.padding()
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

-- The pictures' lines and a line of text, the padding between what is seen of the two: from
-- the first one's top to the last one's bottom. How many lines the pictures take depends on
-- the panel's width, which the kit works out after it has asked for this height: so they
-- are laid out for the width the part was last drawn at, and drawn as laid out (as the
-- pages' names are: files/ui/pages.lua).
local laid_w = nil
function Lines.height()
	laid_w = PC.ui.top_w
	return Part.empties_height(PC.gui_now, PC.containers_shown(), laid_w) + PC.list.padding() + TEXT_INK
end

function Lines.min_width(gui)
	return math.max(buttons(gui), Part.empties_min_width(gui, PC.containers_shown()))
end

-- x, y: the left and top of the pictures' line; plain: the kit's, for a line of buttons'
-- rows (from the middle between its letters and the line above to the middle between them
-- and the line below, as the panel's boxes have theirs).
function Lines.draw(gui, player, x, y, w, plain)
	local pad = PC.list.padding()
	local pitch = TEXT_INK + pad
	local kinds = PC.containers_shown()
	Part.empties(gui, kinds, x, y, laid_w)
	local at = y + Part.empties_height(gui, kinds, laid_w) + pad
	buttons(gui, player, x, at - TEXT_TOP, plain(at - pad / 2, at - pad / 2 + pitch))
end
