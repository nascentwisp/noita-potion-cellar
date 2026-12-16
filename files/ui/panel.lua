-- Potion Cellar: what its panel holds. The panel itself is the panel kit's
-- (files/kit/panel.lua: its place and size, resizing, the title bar with its two buttons, the
-- background, and the drawing of the search box and the boxes); this file tells it the
-- cellar's part: the filter box, no boxes yet, and the list of substances (list.lua).

-- Its usual place and size, until they are chosen in play: its top level with the sister
-- mod's panel, and left of where that one's border begins in its usual place (x 385), so the
-- two don't cover each other when both are enabled. The game has more substances than fit, so
-- the list scrolls and the panel is wider by the scroll bar's gutter, on its right: 6 at the
-- usual padding, which puts its border's end at 381.
local PANEL_RIGHT = 375    -- the right end of its border, in its usual place, without the scroll bar's gutter
local PANEL_TOP = 50       -- its top, in its usual place
local PANEL_TEXT_W = 110   -- how wide its usual width leaves the names
local PANEL_LINES = 10     -- its usual height: room for this many lines of the list

PC.set_panel({
	usual = { right = PANEL_RIGHT, top = PANEL_TOP, text_w = PANEL_TEXT_W, lines = PANEL_LINES },
	filter = {
		text = function() return PC.filter_text end,
		set = function(player, text) PC.set_filter(text) end,
	},
	boxes = {},
	list = PC.list,
})
