-- Potion Cellar: the pages, in two parts of the panel the panel kit gives a mod
-- (files/kit/panel.lua).
-- In the title bar, right of the title (asked for in play), the pages' names: "(x) View
-- Items  ( ) Mix Potions  ( ) Mix Powders  ( ) Retrieve Misc Items", the one shown marked
-- and white, the others grey; a click on another shows that page (PC.set_page:
-- files/core.lua). They are on as few lines as the bar's width allows: one beside the other
-- while they fit, twice the padding between them (on the game's screen all on one line).
-- At the right end of the names' line, in the bar's corner, is the count (asked for in
-- play: how many lines the list has, "36 Items Displayed"): of the first of the names' lines
-- that has room for it after its names, twice the padding between; where none has, on a
-- line of its own under them, its end at the right end too. Its room is that of a number of
-- three figures, whatever the number is, so that the names' lines stay as they are while
-- the list changes.
-- At the panel's bottom, under the list (asked for in play), the page's own lines: on the
-- pages that put items in the inventory, what it holds and storing it (files/ui/store.lua),
-- with a Mix page's new flask (files/ui/mix.lua); the Browse Cellar page has none.

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

W.ID.PAGE = 2130   -- + 0..4: the pages' names

PC.bar_part, PC.page_part = {}, {}
local Bar, Part = PC.bar_part, PC.page_part
local LINES = { mix_flask = PC.mix_lines, mix_pouch = PC.mix_lines, retrieve = PC.retrieve_lines }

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

-- The title bar's part. The kit asks its height for the bar's width, then draws it at least
-- that wide: the names are drawn as they were laid out then, the count at the right end.
local laid_out = nil   -- this frame's lines of names (Bar.height), which Bar.draw draws
function Bar.height(w)
	local pad = PC.list.padding()
	laid_out = layout(PC.gui_now, w)
	return math.max(#laid_out, laid_out.count_at) * (TEXT_INK + pad) - pad
end

function Bar.min_width(gui)
	local w = W.text_width(gui, PC.fill(T.count, { n = 999 }))
	for _, page in ipairs(PC.PAGES) do w = math.max(w, W.text_width(gui, label(page))) end
	return w
end

function Bar.draw(gui, player, x, y, w, plain)
	local pad = PC.list.padding()
	local pitch = TEXT_INK + pad
	local at = y
	local lines = laid_out or layout(gui, w)
	if not PC.view().none then
		local count = count_text()
		W.text(gui, x + w - W.text_width(gui, count), y + (lines.count_at - 1) * pitch - TEXT_TOP, count, W.LABEL)
	end
	for _, line in ipairs(lines) do
		local as_text = plain(at - pad / 2, at - pad / 2 + pitch)
		for _, name in ipairs(line) do
			local shown = PC.page() == name.page
			local clicked = W.button(gui, name.id, x + name.x, at - TEXT_TOP, name.label, shown and W.WHITE or W.DIM, as_text)
			if clicked and not shown then PC.set_page(name.page) end
		end
		at = at + pitch
	end
end

-- The part under the list: the page's own lines. (Their height depends on the width,
-- which the kit works out after it has asked for it: they are laid out for the width the
-- part was last drawn at, PC.ui.part_w.)
function Part.height()
	local lines = LINES[PC.page()]
	return lines and lines.height() or 0
end

function Part.min_width(gui)
	local lines = LINES[PC.page()]
	return lines and lines.min_width(gui) or 0
end

function Part.draw(gui, player, x, y, w, plain)
	PC.ui.part_w = w
	local own = LINES[PC.page()]
	if own then own.draw(gui, player, x, y, w, plain) end
end
