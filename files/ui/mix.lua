-- Potion Cellar: a Mix page's lines under the list (Mix Potions: a new flask of the liquids and
-- gases; Mix Powders: a new pouch of the powders), in this order (asked for in play):
--   FLASKS                                                             ITEMS
--   (flask) x 3  (jar) x 0  (bottle) x 1  (the new        [ Mix New Potion \  [slot] [slot] [slot] [slot]
--   (...)        (...)                     flask, large)  [      61%      /  Item   Empty  Empty  Empty
--                                         [Reset Mixture]                    Slot   Slot   Slot   Slot
-- How many empty ones the cellar has of each container the page makes in (PC.carry draws them
-- there; on Mix Powders the pouch alone, in the middle of the grid's room: asked for in play),
-- with on Mix Potions a press on a container's cell choosing what the new potion is
-- made in (the beer bottle, the alchemist's flask, the cocktail); the new flask, filling up,
-- in layers, with what is picked on the list's lines (files/ui/list.lua), and under it the
-- button that un-picks everything; the button that makes it, an arrow pointing to the item
-- slots, where the new one goes ("Mix New Powder" on Mix Powders; with nothing picked "Retrieve
-- Empty Potion Flask", or of the container chosen, on as many lines as it takes: asked for in
-- play); then what the inventory holds and storing it (files/ui/store.lua: PC.carry). Each is
-- in the middle of the part's height, the arrow's middle at the screen's middle (asked for in
-- play); laid out by PC.part_layout, below, alike on both Mix pages and on Retrieve Misc Items
-- (which has the slots alone).
-- While the mouse is on the Mix button and it can be made, the container it is
-- made in has "-1" in red in its number (with everything unlimited too: asked for in play),
-- and the slot it will go in has its picture, faded.
-- The picture is the list's own flask or pouch, large. What is picked is in it in layers, in
-- the order it was added, the first at the bottom, each exactly as tall as its share of what
-- the container holds (asked for in play: 1% of it is 1% of the height of the inside, the
-- picture's rows from its first with a pixel to its last), and the glass's greys above them.
-- A click on the Mix button makes the new flask, in the slot chosen for it (PC.target_slot);
-- the picture is no part of the button (asked for in play) and is at full brightness always.
-- The picture has a tooltip (the button not: asked for in play), the mod's own, as a filled
-- item slot's, above the picture (asked for in play: so that it covers the list, not the
-- button or the slots): "Potion Flask 100% Full", "Contains:" and what goes in, bottom layer
-- first; with nothing picked "Potion Flask" and "Empty".
-- While it can't be made the button is grey: with no empty flask of any kind (or pouch) it
-- reads "Mix New Potion" (or "Mix New Powder") alone, with the mod's tooltip above it, "No Empty
-- Flasks" (asked for in play), and the picture is faded and empty; with no free item slot it
-- says so itself, "No Free Item Slots", with no tooltip. A press that has just greyed it out
-- shows no tooltip until the mouse has moved off it (PC.ui.mix_clicked), as a Store button.
-- (When the cellar has none left of the container chosen and has another, that one is chosen:
-- PC.container_for.)
-- What is picked stays picked when one is made (asked for in play): Reset Mixture un-picks it.

local W = PC.widgets
local List = PC.list
local T = PC.text.mix
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

local LEAST = 3                             -- the picture: at least three times the list's
-- The rows of each picture that have a pixel (files/gfx/rows/, made by dev/game_looks.py).
local ROWS = { flask = { 2, 13 }, pouch = { 1, 14 }, jar = { 2, 13 }, alchemist = { 2, 13 }, bottle = { 4, 11 }, cocktail = { 2, 13 } }
-- (the cocktail has the flask's picture)
local ROW_FILES = { cocktail = "flask" }

-- The picture's outline and its area for the mouse (one square: the picture is square);
-- Reset Mixture's box (its inside and four edges); the two buttons' areas (up to twenty squares
-- each); the picture's strips: 64 for each of its rows (MIX_STRIP + 64 * row + n: the glass's,
-- then each layer's); the Mix button's arrow (its body's inside and edges, six, then three for
-- each column of its point, up to MOST_POINT of them, then from + 200 four for each column of
-- the notch at its back).
W.ID.MIX_OUTLINE, W.ID.MIX_PICTURE_HIT = 2260, 2262
W.ID.MIX_RESET = 2280
W.ID.MIX_BUTTON_HIT, W.ID.MIX_RESET_HIT = 2200, 2220
W.ID.MIX_STRIP = 10000
W.ID.MIX_ARROW = 11200
-- (the surface's line: one for each row it is in, MIX_LEVEL + row)
W.ID.MIX_LEVEL = 11100
-- The surface's line: black, this tall, just above the top layer, so that a pale substance can
-- be seen filling the picture (asked for in play); at the top it is over the picture's neck.
local LEVEL_H = 1
local MOST_POINT = 60
local MOST_LAYERS = 63

PC.mix_lines = {}
local Lines = PC.mix_lines

local function row_file(kind, row) return PC.kit.gfx .. string.format("rows/%s_%02d.png", ROW_FILES[kind] or kind, row) end

-- What is picked for a new one of that kind, as the picture and the tooltip have it: the
-- layers from the bottom, { name, tint, amount, percent (of what the new one holds, as the
-- Mix button's: asked for in play; the list's are of a flask), to (how full the new one is up
-- to and with this layer, of what it holds) }, and how full it is in all.
function PC.mix_layers(kind)
	local layers, total = {}, 0
	for _, p in ipairs(PC.picked_list(kind)) do
		local s = PC.substance_of(p.id)
		total = total + p.amount
		layers[#layers + 1] = { id = p.id, name = s and s.name or p.id, tint = s and s.tint or W.WHITE, amount = p.amount,
			percent = math.ceil(p.amount * 100 / PC.room(kind)), to = total / PC.room(kind) }
	end
	return layers, total / PC.room(kind)
end

-- The tooltip (the mod's own, its lines aligned to the left, as a filled item slot's: asked
-- for in play): what the new one is made in and how full, then "Contains:" and its layers;
-- with nothing picked its name and "Empty".
local function tip(kind, container, layers)
	local P = PC.text.panel
	local name = P.container[container]
	local lines = {}
	if #layers == 0 then return PC.fill(T.tip_new, { container = name }), { P.tip_indent .. T.tip_empty } end
	lines[1] = P.store_tip_contains
	for _, layer in ipairs(layers) do lines[#lines + 1] = P.tip_indent .. PC.fill(T.tip_line, { name = layer.name, percent = layer.percent }) end
	local full = math.ceil(PC.picked_total(kind) * 100 / PC.room(kind))
	return PC.fill(T.tip_full, { container = name, percent = full }), lines
end

local function label(kind) return T["button_" .. (kind or "flask")] end
local function reset_h() return TEXT_INK + 2 * List.padding() end
-- The arrow's point: a column for every four rows of the body's height (each column two rows
-- shorter at the top and at the bottom than the one left of it), so its edges are lines of one
-- pixel, two rows for each column.
local function point_w(bh) return math.min(MOST_POINT, math.max(0, math.floor((bh - 1) / 4))) end

-- A label's lines in the arrow's body, width wide: as many as it takes, and two split where
-- they are most even ("No Free" over "Item Slots", not "No Free Item" over "Slots").
local function label_lines(gui, text, width)
	local lines = PC.part.wrap(gui, text, width)
	if #lines ~= 2 then return lines end
	local words = {}
	for word in string.gmatch(text, "%S+") do words[#words + 1] = word end
	local best = math.max(W.text_width(gui, lines[1]), W.text_width(gui, lines[2]))
	for i = 1, #words - 1 do
		local a, b = table.concat(words, " ", 1, i), table.concat(words, " ", i + 1)
		local wa, wb = W.text_width(gui, a), W.text_width(gui, b)
		if wa <= width and wb <= width and math.max(wa, wb) < best then lines, best = { a, b }, math.max(wa, wb) end
	end
	return lines
end

-- The Mix button's body: as wide as the widest of "Mix New Potion", "Mix New Powder", "100%" and
-- "Reset Mixture" (so that the longer labels go on lines as they did) and four times the
-- padding; as tall as the label that takes the most lines needs, the padding between them and
-- above and below (asked for in play: smaller than the part). The same on both Mix pages.
local function body_size(gui)
	local pad = List.padding()
	local bw = math.max(W.text_width(gui, label("flask")), W.text_width(gui, label("pouch")), W.text_width(gui, PC.fill(T.percent, { percent = 100 })), W.text_width(gui, T.reset)) + 4 * pad
	local most = 2
	local texts = { T.no_slot_button }
	for _, c in ipairs(PC.CONTAINERS) do texts[#texts + 1] = T["retrieve_" .. c] end
	for _, text in ipairs(texts) do most = math.max(most, #label_lines(gui, text, bw - 2 * pad)) end
	return bw, most * TEXT_INK + (most - 1) * pad + 2 * pad
end

-- The part's layout in a width w (nil: all on one line): { height, grid, block (the new flask
-- and Reset Mixture under it), arrow, slots }, each { x, y, w, h } from the part's left and
-- top; block.size and block.scale (the picture's), arrow.point and arrow.bw (its body's width).
-- The same on every page that has the part (the Retrieve page draws its slots alone, where they
-- are here). The part is as tall as its tallest piece (the grid, at the game's size); the
-- picture as large as fits in that with Reset Mixture under it (whole times the list's).
-- Where the pieces fit on one line (the game's panel always): in this order (asked for in
-- play), each in the middle of the part's height, but the grid and the slots with their tops
-- level, so that their headings are on one line, the arrow's middle at middle (from the
-- part's left: the screen's middle, asked for in play) as near as the others leave room for,
-- the grid and the new flask packed left of it and the slots right of it. Where they don't,
-- they go on as many lines as they take, from the left.
function PC.part_layout(gui, player, w, middle)
	local pad = List.padding()
	local gw, gh = PC.part.grid_size(gui)
	local bw, bh = body_size(gui)
	local point = point_w(bh)
	local slots_w, slots_h = PC.carry.full_width(gui, player), PC.carry.height(gui, player, nil)
	local rh = reset_h()
	local h = math.max(gh, bh, slots_h)
	local scale = math.max(LEAST, math.floor((h - pad - rh) / 16))
	local size = 16 * scale
	local block_w = math.max(size, W.text_width(gui, T.reset) + 2 * pad)
	h = math.max(h, size + pad + rh)
	local L = {
		grid = { w = gw, h = gh },
		block = { w = block_w, h = size + pad + rh, size = size, scale = scale },
		arrow = { w = point + bw + point, h = bh, point = point, bw = bw },
		slots = { w = slots_w, h = slots_h },
	}
	local pieces = { L.grid, L.block, L.arrow, L.slots }
	local gaps = { 0, pad, 2 * pad, 2 * pad }   -- (before each)
	local total = 0
	for i, p in ipairs(pieces) do total = total + gaps[i] + p.w end
	if not w or total <= w then
		local left = gw + pad + block_w + 2 * pad
		local ax = middle and math.floor(middle - L.arrow.w / 2) or left
		if w then ax = math.min(ax, w - L.arrow.w - 2 * pad - slots_w) end
		ax = math.max(left, ax)
		L.arrow.x = ax
		L.block.x = ax - 2 * pad - block_w
		L.grid.x = L.block.x - pad - gw
		L.slots.x = ax + L.arrow.w + 2 * pad
		for _, p in ipairs(pieces) do p.y = math.floor((h - p.h) / 2) end
		L.grid.y = math.min(L.grid.y, L.slots.y)
		L.slots.y = L.grid.y
		L.height = h
		return L
	end
	-- (too narrow for one line: the slots on as many lines as they take, where they alone are
	-- wider than that)
	if slots_w > w then L.slots.w, L.slots.h = w, PC.carry.height(gui, player, w) end
	local at, top, line_h, line = 0, 0, 0, {}
	local function close_line() for _, p in ipairs(line) do p.y = top + math.floor((line_h - p.h) / 2) end end
	for i, p in ipairs(pieces) do
		local gap = #line > 0 and gaps[i] or 0
		if #line > 0 and at + gap + p.w > w then
			close_line()
			top, at, line_h, line, gap = top + line_h + pad, 0, 0, {}, 0
		end
		p.x = at + gap
		at = p.x + p.w
		line_h = math.max(line_h, p.h)
		line[#line + 1] = p
	end
	close_line()
	L.height = top + line_h
	return L
end
function PC.part_min_width(gui, player)
	local L = PC.part_layout(gui, player, 1)
	return math.max(L.grid.w, L.block.w, L.arrow.w, PC.carry.min_width(gui, player))
end
-- The screen's middle, across.
function PC.screen_middle(gui)
	local sw = GuiGetScreenDimensions(gui)
	return sw / 2
end

-- (laid out for the width the part was last drawn at, as the pages' names are:
-- files/ui/pages.lua)
local laid_w = nil
function Lines.height()
	laid_w = PC.ui.part_w
	return PC.part_layout(PC.gui_now, PC.player_now, laid_w).height
end
function Lines.min_width(gui) return PC.part_min_width(gui, PC.player_now) end

-- The Mix button: an arrow pointing right, to the item slots (asked for in play), at x: at its
-- back a notch of the point's shape (asked for in play: the back arrow-shaped too), point
-- columns wide, each column's arms two rows longer than the one left of it; then its body, bw
-- wide (its text in it) and bh tall; then its point (drawn as Reset Mixture's box is: an
-- inside, white and faint, and edges in the tan of the panel's border, the game's yellow while
-- lit, grey while it can't be used). look: "can", "lit", "grey". Returns the colour for its
-- text.
local EDGE, BACK = W.PANEL_EDGE, 0.1
local function draw_arrow(gui, x, y, point, bw, bh, look)
	local z = W.z
	local id = W.ID.MIX_ARROW
	local line = (look == "grey" and W.DIM) or (look == "lit" and W.VIEW) or EDGE
	-- the notch's columns: an arm at the top and one at the bottom, 2 (k + 1) rows each, their
	-- inner two rows edge
	for k = 0, point - 1 do
		local arm, nid = 2 * (k + 1), id + 200 + 4 * k
		if arm > 2 then
			W.rect(gui, nid, x + k, y + 1, 1, arm - 3, BACK, z + 1, W.WHITE)
			W.rect(gui, nid + 1, x + k, y + bh - arm + 2, 1, arm - 3, BACK, z + 1, W.WHITE)
		end
		W.rect(gui, nid + 2, x + k, y + arm - 2, 1, 2, 1, z, line)
		W.rect(gui, nid + 3, x + k, y + bh - arm, 1, 2, 1, z, line)
	end
	local bx = x + point
	W.rect(gui, id, bx, y, bw, bh, BACK, z + 1, W.WHITE)
	W.rect(gui, id + 1, x, y, point + bw, 1, 1, z, line)
	W.rect(gui, id + 2, x, y + bh - 1, point + bw, 1, 1, z, line)
	-- (the notch's tip: the body's first column, where the notch's last column left rows out)
	W.rect(gui, id + 3, bx, y + 2 * point, 1, bh - 4 * point, 1, z, line)
	-- (the body's last column: its edges two rows, as the point's columns have)
	local last = bx + bw - 1
	W.rect(gui, id + 4, last, y + 1, 1, 1, 1, z, line)
	W.rect(gui, id + 5, last, y + bh - 2, 1, 1, 1, z, line)
	for d = 1, point do
		local cx, ct, ch = last + d, y + 2 * d, bh - 4 * d
		local cid = id + 6 + 3 * (d - 1)
		if ch > 4 then
			W.rect(gui, cid, cx, ct + 2, 1, ch - 4, BACK, z + 1, W.WHITE)
			W.rect(gui, cid + 1, cx, ct, 1, 2, 1, z, line)
			W.rect(gui, cid + 2, cx, ct + ch - 2, 1, 2, 1, z, line)
		else
			W.rect(gui, cid + 1, cx, ct, 1, ch, 1, z, line)
		end
	end
	return (look == "grey" and W.DIM) or (look == "lit" and W.VIEW) or W.WHITE
end
-- Whether the mouse is on the arrow: on its body, on one of its notch's arms, or on one of its
-- point's columns.
local function on_arrow(x, y, point, bw, bh)
	if W.mouse_in(x + point, y, bw, bh) then return true end
	for k = 0, point - 1 do
		local arm = 2 * (k + 1)
		if W.mouse_in(x + k, y, 1, arm) or W.mouse_in(x + k, y + bh - arm, 1, arm) then return true end
	end
	for d = 1, point do
		if W.mouse_in(x + point + bw - 1 + d, y + 2 * d, 1, bh - 4 * d) then return true end
	end
	return false
end

-- The picture's strips: for each of its rows, the parts of it in each layer and in the glass
-- above them, each exactly as tall as its share (the inside's height times what it holds).
local function draw_layers(gui, container, x, top, scale, layers, alpha)
	local z = W.z
	local first, last = ROWS[container][1], ROWS[container][2]
	local inside_top, bottom = top + first * scale, top + (last + 1) * scale
	local height = bottom - inside_top
	local glass = List.DIMMED
	-- the parts from the bottom: each layer from where the one under it ends, then the glass
	local parts, from = {}, 0
	for i, layer in ipairs(layers) do
		if i > MOST_LAYERS then break end
		local to = math.min(layer.to, 1)
		if to > from then
			local t = layer.tint or W.WHITE
			parts[#parts + 1] = { from = from, to = to, color = { t[1] * glass, t[2] * glass, t[3] * glass }, n = i }
			from = to
		end
	end
	if from < 1 then parts[#parts + 1] = { from = from, to = 1, color = { glass, glass, glass }, n = 0 } end
	for row = first, last do
		local row_top, row_bottom = top + row * scale, top + (row + 1) * scale
		for _, p in ipairs(parts) do
			local y1 = math.max(row_top, bottom - p.to * height)
			local y2 = math.min(row_bottom, bottom - p.from * height)
			if y2 > y1 then
				W.image(gui, W.ID.MIX_STRIP + 64 * row + p.n, x, y1, row_file(container, row), alpha, z, p.color, scale, y2 - y1)
			end
		end
	end
	-- the line, in each row it is in as wide as that row's inside (above the inside, as its top
	-- row), in front of the strips
	if from <= 0 or #layers == 0 then return end
	local surface = bottom - math.min(from, 1) * height
	for row = first - 1, last do
		local row_top, row_bottom = top + row * scale, top + (row + 1) * scale
		local y1, y2 = math.max(row_top, surface - LEVEL_H), math.min(row_bottom, surface)
		if row < first then row_bottom = inside_top; y2 = math.min(y2, inside_top) end
		if y2 > y1 then
			W.image(gui, W.ID.MIX_LEVEL + row, x, y1, row_file(container, math.max(row, first)), alpha, z - 1, { 0, 0, 0 }, scale, y2 - y1)
		end
	end
end

function Lines.draw(gui, player, x, y, w, plain)
	local kind = PC.view().pick
	if not kind then return end
	local pad = List.padding()
	local container = PC.container_for(kind)
	local L = PC.part_layout(gui, player, laid_w, PC.screen_middle(gui) - x)
	local B, A = L.block, L.arrow
	-- (the picture in its piece's middle, across; Reset Mixture under it, the padding between)
	local size, scale = B.size, B.scale
	local px, ptop = x + B.x + math.floor((B.w - size) / 2), y + B.y
	local rh = reset_h()
	local rx, reset_top, rw = x + B.x, ptop + size + pad, B.w
	local ax, atop, bw, bh, point = x + A.x, y + A.y, A.bw, A.h, A.point
	-- the mouse: on the Mix button, where a press makes the new one; on the picture, only for
	-- the tooltip
	local can, why = PC.can_make(player, kind)
	local on_picture = W.mouse_in(px, ptop, size, size)
	local on = on_arrow(ax, atop, point, bw, bh)
	local has_empty = PC.has_empty(container)
	local layers = has_empty and PC.mix_layers(kind) or {}
	-- what the inventory holds, with what making it would change: the container it takes, the
	-- slot it goes in; and the containers' grid
	local more = { kind = kind, cells = { x = x + L.grid.x, y = y + L.grid.y } }
	if on and can then
		more.taken = { [container] = 1 }
		local contents = {}
		for _, layer in ipairs(layers) do contents[layer.id] = (contents[layer.id] or 0) + layer.amount end
		more.preview = function(gui, id, sx, sy, alpha)
			PC.list.draw_container(gui, id, sx, sy, container, contents, W.z - 1, alpha, 2)
		end
	end
	-- (on Mix Potions: what the new potion is made in, chosen by a press on a cell)
	if #PC.containers_shown(kind) > 1 then
		more.choose = { chosen = container, pick = function(c) PC.choose_container(kind, c); PC.save_cellar() end }
	end
	PC.carry.draw(gui, player, x + L.slots.x, y + L.slots.y, L.slots.w, more)
	if on and can and PC.buttons.pressed then
		PC.make(player, kind)
		can, why = PC.can_make(player, kind)
		if not can then PC.ui.mix_clicked = kind end
	end
	if PC.ui.mix_clicked == kind and not on then PC.ui.mix_clicked = nil end
	container = PC.container_for(kind)
	has_empty = PC.has_empty(container)
	layers = has_empty and PC.mix_layers(kind) or {}
	local lit = on and can
	-- the picture: its outline, then its strips
	local alpha = has_empty and 1 or List.UNOWNED_ALPHA
	local z = W.z
	W.image(gui, W.ID.MIX_OUTLINE, px, ptop, List.OUTLINE[container], alpha, z, List.OUTLINE_TINT, scale)
	draw_layers(gui, container, px, ptop, scale, layers, alpha)
	W.hit_area(gui, W.ID.MIX_PICTURE_HIT, px, ptop, size, size, z - 2, nil)
	-- the Mix button: the arrow, its lines of text in its body's middle (its label and how full
	-- the new one will be; with nothing picked, that an empty one comes out; with no empty one,
	-- its label alone, and why in its tooltip; with no free item slot, that: asked for in play)
	local color = draw_arrow(gui, ax, atop, point, bw, bh, (not can and "grey") or (lit and "lit") or "can")
	local lines, button_tip = nil, nil
	if not can and not has_empty then
		lines = { label(kind) }
		if PC.ui.mix_clicked ~= kind then button_tip = { why } end
	elseif not can then
		lines = label_lines(gui, why, bw - 2 * pad)
	elseif PC.picked_total(kind) > 0 then
		lines = { label(kind), PC.fill(T.percent, { percent = math.ceil(PC.picked_total(kind) * 100 / PC.room(kind)) }) }
	else
		lines = label_lines(gui, T["retrieve_" .. container], bw - 2 * pad)
	end
	local text_top = atop + math.floor((bh - (#lines * TEXT_INK + (#lines - 1) * pad)) / 2)
	for i, text in ipairs(lines) do
		W.text(gui, ax + point + math.floor((bw - W.text_width(gui, text)) / 2), text_top + (i - 1) * (TEXT_INK + pad) - TEXT_TOP, text, color, z - 1)
	end
	W.hit_area(gui, W.ID.MIX_BUTTON_HIT, ax, atop, A.w, bh, z - 2, nil)
	if button_tip and on then PC.tooltip.show("mix why " .. kind, button_tip[1], nil, { x = ax, y = atop, w = A.w, h = bh, above = true }) end
	if has_empty and on_picture then
		local title, lines = tip(kind, container, layers)
		PC.tooltip.show("mix " .. kind, title, lines, { x = px, y = ptop, w = size, h = size, above = true })
	end
	-- Reset Mixture: a box under the new flask (asked for in play), as wide as its piece, grey
	-- while nothing is picked
	local can_reset = PC.picked_total(kind) > 0
	local on_reset = can_reset and W.mouse_in(rx, reset_top, rw, rh)
	local reset_color = PC.part.box(gui, W.ID.MIX_RESET, rx, reset_top, rw, rh, (not can_reset and "grey") or (on_reset and "lit") or "can")
	W.text(gui, rx + math.floor((rw - W.text_width(gui, T.reset)) / 2), reset_top + pad - TEXT_TOP, T.reset, reset_color, z - 1)
	W.hit_area(gui, W.ID.MIX_RESET_HIT, rx, reset_top, rw, rh, z - 2, nil)
	if on_reset and PC.buttons.pressed then
		PC.sound("select")
		PC.reset_picked(kind)
		PC.save_cellar()
	end
end
