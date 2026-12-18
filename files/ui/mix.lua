-- Potion Cellar: a Mix page's lines under the page names (Mix Potions: a new flask of the
-- liquids and gases; Mix Powders: a new pouch of the powders), asked for in play: first what
-- the inventory holds and storing it (files/ui/store.lua: PC.carry), with on Mix Potions a
-- press on a container's cell choosing what the new potion is made in (the beer bottle, the
-- alchemist's flask, the cocktail: a full one is what that one holds); after Store All, a
-- little apart (on a next line where there isn't room):
--   (the new flask, large)  [ Mix Potion ]   the flask filling up, in layers, with what is
--                           [    61%     ]   picked on the list's lines (files/ui/list.lua),
--                           Reset            and the button that makes it ("Mix Powder" on
--                                            Mix Powders); under that, the one that un-picks
--                                            everything
-- Under them the containers the page makes in (files/ui/store.lua). While the mouse is on the
-- new flask or its button and it can be made, the container it is made in has "-1" in red in
-- its number (with everything unlimited too: asked for in play), and the slot it will go in
-- has its picture, faded.
-- The picture is the list's own flask or pouch three times as large. What is picked is in it
-- in layers, in the order it was added, the first at the bottom: each row of the picture is
-- in the colour of the layer it is in, and in the glass's greys above them. Where the top
-- of what is picked is follows the game's rule for a carried flask's picture (the list's:
-- the level from 0.85 of the height for nothing to 0.18 for a full one, and a little of
-- anything shown as a tenth).
-- A click on the picture or on the Mix button makes the new flask, in the slot chosen for it
-- (PC.target_slot). The picture is drawn
-- darker than the list's, and at full brightness while the mouse is on it or on the button;
-- the button is lit while the mouse is on either. Both have the one tooltip: what goes in,
-- bottom layer first. While it can't be made (the cellar has no empty one, or the inventory
-- no free item slot) the button is grey, the tooltip says only why, and with no empty one
-- the picture is faded and empty. A button that a click on it has just greyed out doesn't
-- show that tooltip until the mouse has moved off it, as the Store buttons.
-- What is picked stays picked when one is made (asked for in play): Reset un-picks it.

local W = PC.widgets
local List = PC.list
local T = PC.text.mix
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

local BIG = 3                               -- how many times the list's picture
local SIZE = 16 * BIG
-- The rows of each picture that have a pixel (files/gfx/rows/, made by dev/game_looks.py).
local ROWS = { flask = { 2, 13 }, pouch = { 1, 14 }, jar = { 2, 13 }, alchemist = { 2, 13 }, bottle = { 4, 11 }, cocktail = { 2, 13 } }
-- (the cocktail has the flask's picture)
local ROW_FILES = { cocktail = "flask" }
-- Where the fill level is in a picture's height, for a full one and for nothing: the game's
-- rule for a carried flask's picture, and the beer bottle's own rows (the game doesn't colour
-- a beer bottle by what it holds; here it fills up as the others do).
local LEVELS = { bottle = { 0.25, 0.75 } }
local GAME_LEVELS = { 0.18, 0.85 }
local RESTING, LIT = 0.7, 1                 -- how bright the picture is, and with the mouse on it or the button
local BOX_EDGE, BOX_LIT = W.PANEL_EDGE, W.VIEW
local BOX_BACK = 0.1                        -- the button's inside: white, this strong

-- The picture's rows (48: by the row of the large picture it starts at), its outline, the
-- two areas for the mouse (each up to four squares), the button's background and its four
-- edges, the Reset button.
W.ID.MIX_ROW, W.ID.MIX_OUTLINE = 2200, 2260
W.ID.MIX_PICTURE_HIT, W.ID.MIX_BUTTON_HIT = 2262, 2266
W.ID.MIX_BACK, W.ID.MIX_EDGE, W.ID.MIX_RESET = 2270, 2271, 2276

PC.mix_lines = {}
local Lines = PC.mix_lines

local function row_file(kind, row) return PC.kit.gfx .. string.format("rows/%s_%02d.png", ROW_FILES[kind] or kind, row) end

-- What is picked for a new one of that kind, as the picture and the tooltip have it: the
-- layers from the bottom, { name, tint, amount, percent, to (how full the new one is up to
-- and with this layer, of 1) }, and how full it is in all (of 1).
function PC.mix_layers(kind)
	local layers, total = {}, 0
	for _, p in ipairs(PC.picked_list(kind)) do
		local s = PC.substance_of(p.id)
		total = total + p.amount
		layers[#layers + 1] = { id = p.id, name = s and s.name or p.id, tint = s and s.tint or W.WHITE, amount = p.amount,
			percent = PC.percent_of(p.amount, kind), to = total / PC.holds(kind) }
	end
	return layers, total / PC.holds(kind)
end

-- The layer a row of the large picture is in (its middle at v of the height, from 0 at the
-- top), or nil for the glass above them. The game's rule gives the height v the fill f it
-- stands for: 0.18 is full, 0.85 and below nothing; what is picked reaches up to its total,
-- which is shown as a tenth at the least.
local function layer_at(layers, total, v, levels)
	if total <= 0 then return nil end
	local shown = math.max(total, 0.1)
	local f = math.max(0, 1 - (v - levels[1]) / (levels[2] - levels[1]))
	if f > shown then return nil end
	for _, layer in ipairs(layers) do
		if f <= layer.to * shown / total then return layer end
	end
	return layers[#layers]
end

-- The tooltip's two parts: what the new one is and how full, then its layers; or why it can't
-- be made, alone.
local function tip(container, layers, total, why)
	if why then return why, "" end
	local lines = {}
	for i, layer in ipairs(layers) do lines[i] = PC.fill(T.tip_line, { name = layer.name, percent = layer.percent }) end
	return T["tip_" .. container], #lines > 0 and table.concat(lines, "\n") or T.tip_empty
end

local function label(kind) return T["button_" .. (kind or "flask")] end
local function button_size(gui)
	local pad = List.padding()
	local w = math.max(W.text_width(gui, label(PC.view().pick)), W.text_width(gui, PC.fill(T.percent, { percent = 100 })), W.text_width(gui, T.reset)) + 4 * pad
	return w, SIZE - pad - TEXT_INK
end

-- The part's room after Store All: the picture, the padding, the button.
local function block(gui)
	local bw = button_size(gui)
	return { w = SIZE + List.padding() + bw, h = SIZE }
end

-- (laid out for the width the part was last drawn at, as the pages' names are:
-- files/ui/pages.lua)
local laid_w = nil
function Lines.height()
	laid_w = PC.ui.top_w
	return PC.carry.height(PC.gui_now, PC.player_now, laid_w, block(PC.gui_now), PC.view().pick)
end

function Lines.min_width(gui)
	return PC.carry.min_width(gui, PC.player_now, block(gui), PC.view().pick)
end

function Lines.draw(gui, player, x, y, w, plain)
	local kind = PC.view().pick
	if not kind then return end
	local pad = PC.list.padding()
	local container = PC.container_for(kind)
	local room = block(gui)
	local px, top = PC.carry.beside_at(gui, player, x, y, laid_w, room)
	local bw, bh = button_size(gui)
	local bx = px + SIZE + pad
	-- the mouse: on the picture or on the button, they are as one; a press there makes the
	-- new one
	local can, why = PC.can_make(player, kind)
	local on = W.mouse_in(px, top, SIZE, SIZE) or W.mouse_in(bx, top, bw, bh)
	local has_empty = PC.has_empty(container)
	local layers, total = {}, 0
	if has_empty then layers, total = PC.mix_layers(kind) end
	-- what the inventory holds, with what making it would change: the container it takes, the
	-- slot it goes in
	local more = { kind = kind, beside = room }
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
	PC.carry.draw(gui, player, x, y, laid_w, more)
	if on and can and PC.buttons.pressed then
		PC.make(player, kind)
		PC.ui.store_clicked = "mix"
		can, why = PC.can_make(player, kind)
	end
	-- (greyed out by that press: no tooltip until the mouse has moved off)
	if PC.ui.store_clicked == "mix" then
		if not on then PC.ui.store_clicked = nil elseif not can then why = nil end
	end
	container = PC.container_for(kind)
	has_empty = PC.has_empty(container)
	if has_empty then layers, total = PC.mix_layers(kind) else layers, total = {}, 0 end
	local x = px
	local lit = on and can
	local title, text = tip(container, layers, total, not can and why or nil)
	local tooltip = (can or why) and { title, text } or nil
	-- the picture: its outline, then its rows, each run of rows of one colour as one picture
	local bright = lit and LIT or RESTING
	local alpha = has_empty and 1 or List.UNOWNED_ALPHA
	local z = W.z
	local edge = List.OUTLINE_TINT
	W.image(gui, W.ID.MIX_OUTLINE, x, top, List.OUTLINE[container], alpha, z, { edge[1] * bright, edge[2] * bright, edge[3] * bright }, BIG)
	local glass = List.DIMMED * bright
	local levels = LEVELS[container] or GAME_LEVELS
	for row = ROWS[container][1], ROWS[container][2] do
		local from, layer = 0, layer_at(layers, total, (row * BIG + 0.5) / SIZE, levels)
		for sub = 1, BIG do
			-- (false after the row's last: never the same as a layer or as the glass, nil)
			local next_layer = false
			if sub < BIG then next_layer = layer_at(layers, total, (row * BIG + sub + 0.5) / SIZE, levels) end
			if next_layer ~= layer then
				local t = layer and layer.tint or W.WHITE
				local color = layer and { t[1] * glass, t[2] * glass, t[3] * glass } or { glass, glass, glass }
				W.image(gui, W.ID.MIX_ROW + row * BIG + from, x, top + row * BIG + from, row_file(container, row), alpha, z, color, BIG, sub - from)
				from, layer = sub, next_layer
			end
		end
	end
	W.hit_area(gui, W.ID.MIX_PICTURE_HIT, x, top, SIZE, SIZE, z - 2, tooltip)
	-- the button: its inside, its four edges, its two lines of text in its middle
	local color = (not can and W.DIM) or (lit and BOX_LIT) or W.WHITE
	local line = (not can and W.DIM) or (lit and BOX_LIT) or BOX_EDGE
	W.rect(gui, W.ID.MIX_BACK, bx, top, bw, bh, BOX_BACK, z + 1, W.WHITE)
	W.rect(gui, W.ID.MIX_EDGE, bx, top, bw, 1, 1, z, line)
	W.rect(gui, W.ID.MIX_EDGE + 1, bx, top + bh - 1, bw, 1, 1, z, line)
	W.rect(gui, W.ID.MIX_EDGE + 2, bx, top + 1, 1, bh - 2, 1, z, line)
	W.rect(gui, W.ID.MIX_EDGE + 3, bx + bw - 1, top + 1, 1, bh - 2, 1, z, line)
	local percent = PC.fill(T.percent, { percent = PC.percent_of(PC.picked_total(kind), kind) })
	local text_top = top + math.floor((bh - (2 * TEXT_INK + pad)) / 2)
	W.text(gui, bx + math.floor((bw - W.text_width(gui, label(kind))) / 2), text_top - TEXT_TOP, label(kind), color, z - 1)
	W.text(gui, bx + math.floor((bw - W.text_width(gui, percent)) / 2), text_top + TEXT_INK + pad - TEXT_TOP, percent, color, z - 1)
	W.hit_area(gui, W.ID.MIX_BUTTON_HIT, bx, top, bw, bh, z - 2, tooltip)
	-- Reset, under the button: its rows are from the button's bottom to the picture's
	local reset_top = top + SIZE - TEXT_INK
	PC.part.button(gui, player, {
		id = W.ID.MIX_RESET, key = "reset",
		label = function() return T.reset end,
		can = function() return PC.picked_total(kind) > 0 or nil end,
		act = function() PC.reset_picked(kind); PC.save_cellar() end,
	}, bx, reset_top - TEXT_TOP, plain(top + bh, top + SIZE + pad / 2))
end
