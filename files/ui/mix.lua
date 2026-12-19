-- Potion Cellar: a Mix page's lines under the page names (Mix Potions: a new flask of the
-- liquids and gases; Mix Powders: a new pouch of the powders), asked for in play: on the left
-- what the inventory holds and storing it (files/ui/store.lua: PC.carry), and on the right
-- the new one, in this order (asked for in play):
--   [slot] [slot] [slot] [slot]     / Mix Potion  ]  (the new   (flask) 3x  (jar) 0x
--                                   \    61%      ]   flask,    (bottle) 1x (...)
--                                   [Reset Mixture]   large)    (...)
-- The button that makes it is an arrow pointing to the item slots, where the new one goes
-- ("Mix Powder" on Mix Powders; with nothing picked "Retrieve Empty Potion Flask", or of the
-- container chosen, on as many lines as it takes: asked for in play), and under it the one
-- that un-picks everything; then the new flask, filling up, in layers, with what is picked on
-- the list's lines (files/ui/list.lua); then how many empty ones the cellar has of each
-- container the page makes in (PC.carry draws them there), with on Mix Potions a press on a
-- container's cell choosing what the new potion is made in (the beer bottle, the alchemist's
-- flask, the cocktail).
-- The part is as tall as the item slots or the containers' grid, whichever is taller; the
-- picture as large as it can be (whole times the list's) in that height and in the room left
-- of the slots, in the middle of the part's height. All of it is laid out alike on both Mix
-- pages, and the right of it, from the arrow, against the part's right.
-- While the mouse is on the new flask or its button and it can be made, the container it is
-- made in has "-1" in red in its number (with everything unlimited too: asked for in play),
-- and the slot it will go in has its picture, faded.
-- The picture is the list's own flask or pouch, large. What is picked is in it in layers, in
-- the order it was added, the first at the bottom, each exactly as tall as its share of what
-- the container holds (asked for in play: 1% of it is 1% of the height of the inside, the
-- picture's rows from its first with a pixel to its last), and the glass's greys above them.
-- A click on the picture or on the Mix button makes the new flask, in the slot chosen for it
-- (PC.target_slot). The picture is drawn darker than the list's, and at full brightness while
-- the mouse is on it or on the button; the button is lit while the mouse is on either. Both
-- have the one tooltip, the mod's own, as a filled item slot's (asked for in play): "Potion
-- Flask 100% Full", "Contains:" and what goes in, bottom layer first; with nothing picked
-- "Potion Flask" and "Empty". While it can't be made the button is grey and says why itself,
-- with no tooltip (asked for in play): "No Empty Potion Flasks" (and the picture is faded and
-- empty), or "No Free Item Slots".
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
local RESTING, LIT = 0.7, 1                 -- how bright the picture is, and with the mouse on it or the button

-- The picture's outline and its area for the mouse (one square: the picture is square);
-- Reset Mixture's box (its inside and four edges); the two buttons' areas (up to twenty squares
-- each); the picture's strips: 64 for each of its rows (MIX_STRIP + 64 * row + n: the glass's,
-- then each layer's); the Mix button's arrow (its body's inside and edges, six, then three for
-- each column of its point, up to MOST_POINT of them).
W.ID.MIX_OUTLINE, W.ID.MIX_PICTURE_HIT = 2260, 2262
W.ID.MIX_RESET = 2280
W.ID.MIX_BUTTON_HIT, W.ID.MIX_RESET_HIT = 2200, 2220
W.ID.MIX_STRIP = 10000
W.ID.MIX_ARROW = 11200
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
-- The Mix button's body's width (the arrow's point is left of it), and Reset Mixture's height.
local function button_w(gui, kind)
	local pad = List.padding()
	return math.max(W.text_width(gui, label(kind)), W.text_width(gui, PC.fill(T.percent, { percent = 100 })), W.text_width(gui, T.reset)) + 4 * pad
end
local function reset_h() return TEXT_INK + 2 * List.padding() end
-- The arrow's point: a column for every four rows of the body's height (each column two rows
-- shorter at the top and at the bottom than the one right of it), so its edges are lines of
-- one pixel, two rows for each column.
local function point_w(bh) return math.min(MOST_POINT, math.max(0, math.floor((bh - 1) / 4))) end

-- The part's layout in a width w (nil: as narrow as it goes with the slots on one line):
-- { scale (of the picture), size (its side), left_w (the slots' width), right_x (the arrow's
-- left, from the part's), top (the arrow's, the picture's room and the grid's top, from the
-- part's), point, bw (the arrow's body), bh (its height), aw (all of it), picture_x, grid_x,
-- height }. The same on both Mix pages. In a part too narrow for the right of it beside even
-- one slot, it is under the slots (they then take as many lines as the width needs).
local function lay_out(gui, player, kind, w)
	local pad = List.padding()
	local s = PC.part.shift(gui)
	local bw = math.max(button_w(gui, "flask"), button_w(gui, "pouch"))
	local gw, gh = PC.part.grid_size(gui)
	local left_need = PC.carry.full_width(gui, player)
	local least_left = PC.carry.min_width(gui, player) - s       -- (one slot: its title's right)
	local least_h = reset_h() + pad + TEXT_INK + 2 * pad
	-- (beside the slots: the buttons as tall as the slots on one line or the grid, whichever
	-- is taller; under them, as tall as the grid)
	local h = math.max(gh, PC.carry.height(gui, player, nil), least_h)
	local point = point_w(h - pad - reset_h())
	local beside = not w or w - least_left - 4 * pad >= point + bw + 2 * pad + 16 * LEAST + gw
	if not beside then
		h = math.max(gh, least_h)
		point = point_w(h - pad - reset_h())
	end
	local bh = h - pad - reset_h()
	local aw = point + bw
	-- (the picture as large as fits in the height and beside the slots' last title)
	local scale = math.floor(h / 16)
	if w then scale = math.min(scale, math.floor((w - (beside and left_need - s + 4 * pad or 0) - aw - 2 * pad - gw) / 16)) end
	scale = math.max(LEAST, scale)
	local size = 16 * scale
	local right_w = aw + pad + size + pad + gw
	local L = { scale = scale, size = size, point = point, bw = bw, bh = bh, aw = aw }
	if beside then
		L.left_w = w and math.max(least_left + s, w - right_w - 4 * pad + s) or left_need
		L.right_x, L.top = L.left_w - s + 4 * pad, 0
		L.height = math.max(h, PC.carry.height(gui, player, L.left_w), size)
	else
		L.left_w = w
		L.right_x, L.top = math.max(0, w - right_w), PC.carry.height(gui, player, w) + pad
		L.height = L.top + math.max(h, size)
	end
	L.picture_x, L.grid_x = L.right_x + aw + pad, L.right_x + aw + pad + size + pad
	return L
end

-- (laid out for the width the part was last drawn at, as the pages' names are:
-- files/ui/pages.lua)
local laid_w = nil
function Lines.height()
	laid_w = PC.ui.top_w
	return lay_out(PC.gui_now, PC.player_now, PC.view().pick, laid_w).height
end

-- (the right of it under the slots: as wide as that)
function Lines.min_width(gui)
	local player = PC.player_now
	local L = lay_out(gui, player, PC.view().pick, 1)
	local gw = PC.part.grid_size(gui)
	return math.max(PC.carry.min_width(gui, player), L.aw + 2 * List.padding() + 16 * LEAST + gw)
end

-- The Mix button: an arrow pointing left, its body bw wide and bh tall at x + point, its point
-- left of that (drawn as Reset Mixture's box is: an inside, white and faint, and edges in the
-- tan of the panel's border, the game's yellow while lit, grey while it can't be used). look:
-- "can", "lit", "grey". Returns the colour for its text.
local EDGE, BACK = W.PANEL_EDGE, 0.1
local function draw_arrow(gui, x, y, point, bw, bh, look)
	local z = W.z
	local id = W.ID.MIX_ARROW
	local line = (look == "grey" and W.DIM) or (look == "lit" and W.VIEW) or EDGE
	local x0 = x + point
	W.rect(gui, id, x0, y, bw, bh, BACK, z + 1, W.WHITE)
	W.rect(gui, id + 1, x0, y, bw, 1, 1, z, line)
	W.rect(gui, id + 2, x0, y + bh - 1, bw, 1, 1, z, line)
	W.rect(gui, id + 3, x0 + bw - 1, y + 1, 1, bh - 2, 1, z, line)
	-- (the body's first column: its edges two rows, as the point's columns have)
	W.rect(gui, id + 4, x0, y + 1, 1, 1, 1, z, line)
	W.rect(gui, id + 5, x0, y + bh - 2, 1, 1, 1, z, line)
	for d = 1, point do
		local cx, ct, ch = x0 - d, y + 2 * d, bh - 4 * d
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
-- Whether the mouse is on the arrow: on its body, or on one of its point's columns.
local function on_arrow(x, y, point, bw, bh)
	if W.mouse_in(x + point, y, bw, bh) then return true end
	for d = 1, point do
		if W.mouse_in(x + point - d, y + 2 * d, 1, bh - 4 * d) then return true end
	end
	return false
end

-- The picture's strips: for each of its rows, the parts of it in each layer and in the glass
-- above them, each exactly as tall as its share (the inside's height times what it holds).
local function draw_layers(gui, container, x, top, scale, layers, alpha, bright)
	local z = W.z
	local first, last = ROWS[container][1], ROWS[container][2]
	local inside_top, bottom = top + first * scale, top + (last + 1) * scale
	local height = bottom - inside_top
	local glass = List.DIMMED * bright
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
end

function Lines.draw(gui, player, x, y, w, plain)
	local kind = PC.view().pick
	if not kind then return end
	local pad = List.padding()
	local container = PC.container_for(kind)
	local L = lay_out(gui, player, kind, laid_w)
	-- (the picture in the middle of the part's height: asked for in play)
	local size, scale = L.size, L.scale
	local top = y + L.top
	local px, ptop = x + L.picture_x, top + math.floor((L.height - L.top - size) / 2)
	local ax, bw, bh, point = x + L.right_x, L.bw, L.bh, L.point
	local bx = ax + point                         -- (the arrow's body)
	local rh = reset_h()
	local reset_top = top + bh + pad
	-- the mouse: on the picture or on the Mix button, they are as one; a press there makes the
	-- new one
	local can, why = PC.can_make(player, kind)
	local on = W.mouse_in(px, ptop, size, size) or on_arrow(ax, top, point, bw, bh)
	local has_empty = PC.has_empty(container)
	local layers, total = {}, 0
	if has_empty then layers, total = PC.mix_layers(kind) end
	-- what the inventory holds, with what making it would change: the container it takes, the
	-- slot it goes in; and the containers' grid right of the picture
	local more = { kind = kind, cells = { x = x + L.grid_x, y = top } }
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
	PC.carry.draw(gui, player, x, y, L.left_w, more)
	if on and can and PC.buttons.pressed then
		PC.make(player, kind)
		can, why = PC.can_make(player, kind)
	end
	container = PC.container_for(kind)
	has_empty = PC.has_empty(container)
	if has_empty then layers, total = PC.mix_layers(kind) else layers, total = {}, 0 end
	local lit = on and can
	-- the picture: its outline, then its strips
	local bright = lit and LIT or RESTING
	local alpha = has_empty and 1 or List.UNOWNED_ALPHA
	local z = W.z
	local edge = List.OUTLINE_TINT
	W.image(gui, W.ID.MIX_OUTLINE, px, ptop, List.OUTLINE[container], alpha, z, { edge[1] * bright, edge[2] * bright, edge[3] * bright }, scale)
	draw_layers(gui, container, px, ptop, scale, layers, alpha, bright)
	W.hit_area(gui, W.ID.MIX_PICTURE_HIT, px, ptop, size, size, z - 2, nil)
	-- the Mix button: the arrow, its lines of text in its body's middle (its label and how full
	-- the new one will be; with nothing picked, that an empty one comes out; while it can't be
	-- made, why: asked for in play)
	local color = draw_arrow(gui, ax, top, point, bw, bh, (not can and "grey") or (lit and "lit") or "can")
	local lines
	if not can then
		lines = label_lines(gui, why, bw - 2 * pad)
	elseif PC.picked_total(kind) > 0 then
		lines = { label(kind), PC.fill(T.percent, { percent = math.ceil(PC.picked_total(kind) * 100 / PC.room(kind)) }) }
	else
		lines = label_lines(gui, T["retrieve_" .. container], bw - 2 * pad)
	end
	local text_top = top + math.floor((bh - (#lines * TEXT_INK + (#lines - 1) * pad)) / 2)
	for i, text in ipairs(lines) do
		W.text(gui, bx + math.floor((bw - W.text_width(gui, text)) / 2), text_top + (i - 1) * (TEXT_INK + pad) - TEXT_TOP, text, color, z - 1)
	end
	W.hit_area(gui, W.ID.MIX_BUTTON_HIT, ax, top, L.aw, bh, z - 2, nil)
	if can and on then
		local title, lines = tip(kind, container, layers)
		local at = W.mouse_in(px, ptop, size, size) and { x = px, y = ptop, w = size, h = size } or { x = ax, y = top, w = L.aw, h = bh }
		PC.tooltip.show("mix " .. kind, title, lines, at)
	end
	-- Reset Mixture: a box under it, as wide as the arrow, grey while nothing is picked
	local can_reset = PC.picked_total(kind) > 0
	local on_reset = can_reset and W.mouse_in(ax, reset_top, L.aw, rh)
	local reset_color = PC.part.box(gui, W.ID.MIX_RESET, ax, reset_top, L.aw, rh, (not can_reset and "grey") or (on_reset and "lit") or "can")
	W.text(gui, ax + math.floor((L.aw - W.text_width(gui, T.reset)) / 2), reset_top + pad - TEXT_TOP, T.reset, reset_color, z - 1)
	W.hit_area(gui, W.ID.MIX_RESET_HIT, ax, reset_top, L.aw, rh, z - 2, nil)
	if on_reset and PC.buttons.pressed then
		PC.reset_picked(kind)
		PC.save_cellar()
	end
end
