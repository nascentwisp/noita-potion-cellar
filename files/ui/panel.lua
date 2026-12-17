-- Potion Cellar: what its panel holds. The panel itself is the panel kit's
-- (files/kit/panel.lua: its place and size, resizing, the title bar with its two buttons, the
-- background, and the drawing of the search box and the boxes); this file tells it the
-- cellar's part: the Store all buttons and the count of empty flasks and pouches under the
-- title bar (store.lua), the filter box, the boxes "Show unowned", "Show potions", "Show gases", "Show
-- powders", "Merge functional variants" and "Merge color variants" (asked for in play; which
-- substances are listed first, then how), and the list of substances (list.lua).

local W = PC.widgets

-- Its usual place and size, until they are chosen in play: its top level with the sister
-- mod's panel, and left of where that one's border begins in its usual place (x 385), so the
-- two don't cover each other when both are enabled. The game has more substances than fit, so
-- the list scrolls and the panel is wider by the scroll bar's gutter, on its right: 6 at the
-- usual padding, which puts its border's end at 381.
local PANEL_RIGHT = 375    -- the right end of its border, in its usual place, without the scroll bar's gutter
local PANEL_TOP = 50       -- its top, in its usual place
local PANEL_TEXT_W = PC.list.COLUMN_TEXT_W   -- how wide its usual width leaves the names: one column of the list
-- Its usual height: room for this many lines of the list. With its options shown, the part
-- above the list is about 160 tall at the usual padding (the title bar, the five lines of
-- store.lua, the filter box, six boxes), and a line 20: seven lines end the panel at 358 of
-- the game's 360 from its usual top (tests/scroll.lua checks it is on the screen).
local PANEL_LINES = 7

-- Its usual layer: in front of the game's own tooltips, the one of a wand in the inventory
-- among them (asked for in play: under the mouse on a wand, that tooltip covered the panel).
-- The game's tooltips are in front of layers down to -500 and behind -1000 (the kit's
-- widgets.lua), and the kit draws the panel's parts from 30 behind its layer to 60 in front.
-- The kit reads the usual layer each frame, so it is set here, for this mod.
W.Z_PANEL_USUAL = -1100

-- The boxes' widget IDs (the kit's are below 800; the list's are from 3000).
W.ID.SHOW_POTIONS, W.ID.SHOW_POWDERS, W.ID.MERGE_COLORS, W.ID.MERGE_VARIANTS, W.ID.SHOW_UNOWNED = 2100, 2101, 2102, 2103, 2104
W.ID.SHOW_GASES = 2105
W.ID.DARK = 2120   -- the darkened screen behind the panel (files/game.lua)
-- disabled_by: the box whose tick leaves this one nothing to say; while that one is ticked
-- this one can't be changed, and is drawn faint, ticked or not as it is kept.
local function a_box(id, setting, disabled_by)
	return { id = id, name = PC.text.name[setting], on = function() return PC.box(setting) end,
		set = function(player, on) PC.set_box(setting, on) end,
		disabled = disabled_by and function() return PC.box(disabled_by) end or nil }
end

PC.set_panel({
	usual = { right = PANEL_RIGHT, top = PANEL_TOP, text_w = PANEL_TEXT_W, lines = PANEL_LINES },
	filter = {
		text = function() return PC.filter_text end,
		set = function(player, text) PC.set_filter(text) end,
	},
	top = PC.store_part,
	boxes = {
		a_box(W.ID.SHOW_UNOWNED, "show_unowned"),
		a_box(W.ID.SHOW_POTIONS, "show_potions"),
		a_box(W.ID.SHOW_GASES, "show_gases"),
		a_box(W.ID.SHOW_POWDERS, "show_powders"),
		a_box(W.ID.MERGE_VARIANTS, "merge_variants"),
		-- (with all the materials of a name as one line, their colours are in it either way:
		-- asked for in play, with its tick kept as it is)
		a_box(W.ID.MERGE_COLORS, "merge_colors", "merge_variants"),
	},
	list = PC.list,
})
