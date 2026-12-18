-- Potion Cellar: the part of the panel between its title bar and its options (the panel kit
-- gives a mod such a part: files/kit/panel.lua), there also while the options are hidden.
-- First the pages' names (asked for in play: the first thing in the panel chooses a page,
-- and each page changes all the rest of the panel): "(x) Store Items  ( ) Mix Potions
-- ( ) Mix Powders  ( ) Retrieve Misc Items", the one shown marked and white, the others
-- grey; a click on another shows that page (PC.set_page: files/core.lua). They are on as
-- few lines as the panel's width allows: one beside the other while they fit, twice the
-- padding between them. Then the page's own lines: files/ui/store.lua, files/ui/mix.lua;
-- the Retrieve page has none.
-- At the right end of the names' line is the count (asked for in play: how many lines the
-- list has, "36 Items Displayed"): of the first of the names' lines that has room for it
-- after its names, twice the padding between; where none has, on a line of its own under
-- them, its end at the right end too. Its room is that of a number of three figures,
-- whatever the number is, so that the names' lines stay as they are while the list changes.
--
-- How many lines the names take depends on the panel's width, which the kit works out after
-- it has asked for this part's height: so the names are laid out for the width the part was
-- last drawn at (at the very first, as if for its least), and drawn as they were laid out.

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

W.ID.PAGE = 2130   -- + 0..3: the pages' names

PC.top_part = {}
local Part = PC.top_part
local LINES = { store = PC.store_lines, mix_flask = PC.mix_lines, mix_pouch = PC.mix_lines }

local function label(page)
	return PC.fill(PC.page() == page and T.page_shown or T.page_other, { page = PC.text.page[page] })
end

-- The names' lines in a part that wide: each a list of { page, x, label }.
local function layout(gui, w)
	local gap, lines, line, at = 2 * PC.list.padding(), {}, nil, 0
	for i, page in ipairs(PC.PAGES) do
		local text = label(page)
		local text_w = W.text_width(gui, text)
		if not line or at + gap + text_w > w then
			line, at = {}, 0
			lines[#lines + 1] = line
		else
			at = at + gap
		end
		line[#line + 1] = { page = page, id = W.ID.PAGE + i - 1, x = at, label = text }
		at = at + text_w
		line.w = at
	end
	-- (the count's line: the first with room for it, or one more)
	local room = gap + W.text_width(gui, PC.fill(T.count, { n = 999 }))
	lines.count_at = #lines + 1
	for i = #lines, 1, -1 do
		if lines[i].w + room <= w then lines.count_at = i end
	end
	return lines
end
local function count_text()
	local n = PC.list.listed()
	return PC.fill(n == 1 and T.count_one or T.count, { n = n })
end

local laid_out = nil   -- this frame's lines of names (Part.height), which Part.draw draws
function Part.height()
	local pad = PC.list.padding()
	laid_out = layout(PC.gui_now, PC.ui.top_w or 0)
	local names = math.max(#laid_out, laid_out.count_at) * (TEXT_INK + pad) - pad
	local lines = LINES[PC.page()]
	return names + (lines and pad + lines.height() or 0)
end

function Part.min_width(gui)
	local w = 0
	for _, page in ipairs(PC.PAGES) do w = math.max(w, W.text_width(gui, label(page))) end
	w = math.max(w, W.text_width(gui, PC.fill(T.count, { n = 999 })))
	local lines = LINES[PC.page()]
	return math.max(w, lines and lines.min_width(gui) or 0)
end

function Part.draw(gui, player, x, y, w, plain)
	local pad = PC.list.padding()
	local pitch = TEXT_INK + pad
	local at = y
	local lines = laid_out or layout(gui, w)
	local count = count_text()
	W.text(gui, x + w - W.text_width(gui, count), y + (lines.count_at - 1) * pitch - TEXT_TOP, count, W.LABEL)
	for _, line in ipairs(lines) do
		local as_text = plain(at - pad / 2, at - pad / 2 + pitch)
		for _, name in ipairs(line) do
			local shown = PC.page() == name.page
			local clicked = W.button(gui, name.id, x + name.x, at - TEXT_TOP, name.label, shown and W.WHITE or W.DIM, as_text)
			if clicked and not shown then PC.set_page(name.page) end
		end
		at = at + pitch
	end
	if lines.count_at > #lines then at = at + pitch end
	PC.ui.top_w = w
	local own = LINES[PC.page()]
	if own then own.draw(gui, player, x, at, w, plain) end
end
