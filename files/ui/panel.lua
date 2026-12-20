-- Potion Cellar: what its panel holds. The panel itself is the panel kit's
-- (files/kit/panel.lua: its place and size, its title, the background, and the drawing of the
-- search box and the boxes); this file tells it the cellar's part: in the title bar the
-- pages' names and the count, the Browse Collection page's boxes (asked for in play: "Show
-- Unowned", "Merge Visual Variants", then "Show Gases", "Show Liquids", "Show Powders", "Show
-- Misc Items"; Mix Potions type boxes of its own but Misc; Manage Items none), the filter box under them, the list (list.lua),
-- and under the list, at the panel's bottom (asked for in play), the page's own lines
-- (pages.lua).

local W = PC.widgets

-- Its place and size, which the player doesn't move or change (the panel is fixed): the whole
-- screen, its border just off the screen's edges (asked for in play; the kit draws the border
-- 2 outside the panel's area, and works the rest out from the screen's size), and the mod
-- setting "Screen Edge Padding" further in from all four edges (asked for in play; 0: as it
-- was; 10 until it is set, as settings.lua has it), read before each frame's drawing
-- (files/game.lua).
local PANEL_MARGIN = -2    -- from the screen's left, right and bottom edges to its border
local PANEL_TOP = 0        -- its area's top: the screen's
local SCREEN_PAD_MOST = 60 -- (the setting's slider's end, in settings.lua)
local SCREEN_PAD_USUAL = 10 -- (and what it is until it is set)
local usual = { margin = PANEL_MARGIN, top = PANEL_TOP }
function PC.panel_place()
	local n = math.floor((tonumber(PC.setting("screen_pad")) or SCREEN_PAD_USUAL) + 0.5)
	n = math.max(0, math.min(SCREEN_PAD_MOST, n))
	usual.margin, usual.top = PANEL_MARGIN + n, PANEL_TOP + n
end
PC.panel_place()

-- Its usual layer: in front of the game's own tooltips, the one of a wand in the inventory
-- among them (asked for in play: under the mouse on a wand, that tooltip covered the panel).
-- The game's tooltips are in front of layers down to -500 and behind -1000 (the kit's
-- widgets.lua), and the kit draws the panel's parts from 30 behind its layer to 60 in front.
-- The kit reads the usual layer each frame, so it is set here, for this mod.
W.Z_PANEL_USUAL = -1100

-- The boxes' widget IDs (the kit's are below 800; the list's are from 3000).
W.ID.SHOW_LIQUIDS, W.ID.SHOW_SOLIDS, W.ID.MERGE_DISPLAY, W.ID.SHOW_UNOWNED = 2100, 2101, 2102, 2104
W.ID.SHOW_GASES, W.ID.SHOW_MISC, W.ID.SHOW_STATIC, W.ID.SHOW_FIRE = 2105, 2106, 2107, 2108
-- (and Mix Potions' own type boxes)
W.ID.MIX_GASES, W.ID.MIX_FIRE, W.ID.MIX_LIQUIDS, W.ID.MIX_SOLIDS, W.ID.MIX_STATIC = 2110, 2111, 2112, 2113, 2114
-- (a box that says what is listed has its short name, after the line's label "Filter By Type:")
-- (setting: the box's setting, its name's; kept: another to keep it in, Mix Potions' own)
local function a_box(id, setting, group, disabled, kept)
	kept = kept or setting
	return { id = id, name = PC.text.panel.show_box[setting] or PC.text.name[setting], group = group, on = function() return PC.box(kept) end,
		set = function(player, on) PC.set_box(kept, on) end, disabled = disabled }
end

-- The Browse Collection page's boxes, in the order asked for in play: how things are listed, then
-- what is listed, then the filter box:
--   Display Options: [x] Show Unowned  [x] Merge Visual Variants
--   Filter By Type: [x] Item  [x] Liquid  [x] Powder  [x] Gas  [x] Solid  [x] Fire
-- (the type boxes' order chosen in play: Liquid and Powder, what is taken up from the world,
-- before Gas, Solid and Fire, what only a flask's reactions make)
--   Filter By Name...
-- Each group of boxes shares a line, going on on the next line where the panel's width
-- hasn't room (the kit's groups of boxes, each with its label).
local VIEW_BOXES = {
	-- (with everything unlimited there is nothing the cellar has none of: the box makes no
	-- difference then, so it can't be changed, and keeps its tick)
	a_box(W.ID.SHOW_UNOWNED, "show_unowned", "how", function() return PC.infinite() end),
	a_box(W.ID.MERGE_DISPLAY, "merge_display", "how"),
	a_box(W.ID.SHOW_MISC, "show_misc", "what"),
	a_box(W.ID.SHOW_LIQUIDS, "show_liquids", "what"),
	a_box(W.ID.SHOW_SOLIDS, "show_solids", "what"),
	a_box(W.ID.SHOW_GASES, "show_gases", "what"),
	a_box(W.ID.SHOW_STATIC, "show_static", "what"),
	a_box(W.ID.SHOW_FIRE, "show_fire", "what"),
}
VIEW_BOXES[1].label = PC.text.panel.options
VIEW_BOXES[3].label = PC.text.panel.show
-- The boxes of the page shown: the kit draws the ones in this list, which is filled anew
-- before each frame's drawing (files/game.lua). Mix Potions has the "Filter By Type:" line
-- without Misc (asked for in play), boxes of its own kept apart from Browse Collection's (also
-- asked for in play: PC.MIX_BOXES, files/core.lua); Manage Items none.
local MIX_BOXES = {
	a_box(W.ID.MIX_LIQUIDS, "show_liquids", "what", nil, "mix_show_liquids"),
	a_box(W.ID.MIX_SOLIDS, "show_solids", "what", nil, "mix_show_solids"),
	a_box(W.ID.MIX_GASES, "show_gases", "what", nil, "mix_show_gases"),
	a_box(W.ID.MIX_STATIC, "show_static", "what", nil, "mix_show_static"),
	a_box(W.ID.MIX_FIRE, "show_fire", "what", nil, "mix_show_fire"),
}
MIX_BOXES[1].label = PC.text.panel.show_mix
local boxes = {}
function PC.page_boxes()
	for i = #boxes, 1, -1 do boxes[i] = nil end
	local page = PC.page()
	if page == "view" then
		for i, box in ipairs(VIEW_BOXES) do boxes[i] = box end
	elseif page == "mix" then
		for i, box in ipairs(MIX_BOXES) do boxes[i] = box end
	end
end
PC.page_boxes()

PC.set_panel({
	usual = usual,
	-- (asked for in play: not moved, resized or collapsed, with no buttons on its title bar;
	-- the filter box and the boxes always shown, with no line between them and the page's
	-- own lines)
	fixed = true,
	filter = {
		text = function() return PC.filter_text end,
		set = function(player, text) PC.set_filter(text) end,
		-- (under the boxes, asked for in play)
		last = true,
	},
	bar = PC.bar_part,
	bottom = PC.page_part,
	boxes = boxes,
	list = PC.list,
})
