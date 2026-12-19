-- Potion Cellar: a tooltip of the mod's own, for the list's lines, the item slots and a Mix
-- page's new flask and button. The game's own (GuiTooltip)
-- is put, past the middle of the screen, left of what the mouse is on with every line aligned
-- to the right, which reads badly with lines indented under a heading (seen in play): this
-- one's lines are always aligned to the left (asked for in play).
--
-- What GuiTooltip does, read in the game's program (the build of 2025-02-27, the routine at
-- 0x8291b0, which the Lua function hands its text to): in a fade-in (0.1 a frame) and a
-- scale-in (0.07) it lays its two parts out one under the other, 2 apart, the text at z
-- -10100, and draws a box around them, data/ui_gfx/decorations/9piece0_gray.png with a margin
-- of 5, at -10099. It is at the top of the widget the mouse is on, 10 right of it; when that
-- widget is past the middle of the screen, its right end is 10 left of it, its lines aligned
-- to the right. Its second part is one text of several lines, which the game's font has 13
-- apart (measured in the game: GuiGetTextDimensions gives 11 for one line, 26 for two, 39 for
-- three).
-- This draws the same things with the same numbers, but: its lines always aligned to the
-- left; right of the widget while the box has room on the screen there, else left of it; and
-- moved up, or right, as far as it takes to be on the screen. The box is drawn as a nine-piece
-- the margin larger than the text on every side (a panel picture's border is 2 outside that).
-- The widget is the one the list's line names (in the game, a square of the line's area). One
-- can be put above its widget instead, in the middle of it across (asked for in play, for the
-- item slots, the Mix page's new flask and its grey button: so that it covers the list and
-- not the Mix button or the item slots).

local W = PC.widgets

PC.tooltip = PC.tooltip or {}
local Tip = PC.tooltip

local SPRITE = "data/ui_gfx/decorations/9piece0_gray.png"
local GAP = 10        -- from the widget to the text
local BETWEEN = 2     -- between the first line and the rest
local ONE_H = 11      -- a line of text, as the game reports it
local PITCH = 13      -- from one line to the next in a text of several
local MARGIN = 5      -- the box around the text
local BORDER = 2      -- the box's border line, outside its area
local Z_TEXT, Z_BOX = -10100, -10099
local FADE, SCALE = 0.1, 0.07
Tip.Z_TEXT = Z_TEXT
W.ID.TIP_BOX = 9100
W.ID.TIP_FADE = 9101
W.ID.TIP_SCALE = 9102

local due = nil                          -- the one asked for this frame
local shown_key, shown_frame = nil, nil  -- the one drawn, and when last

-- Asks for a tooltip this frame: key (what it is of: another key starts it anew), title (its
-- first line), lines (the lines under it, or nil), at { x, y, w, h, above } (the widget the
-- mouse is on, or the one it is put above).
function Tip.show(key, title, lines, at)
	due = { key = key, title = title, lines = lines or {}, at = at }
end

-- Draws the one asked for this frame, if any, on a screen sw x sh. Called once a frame, after
-- the panel (whose own fade-in is a GuiAnimate of its own).
function Tip.draw(gui, sw, sh)
	local t = due
	due = nil
	if not t then
		shown_key = nil
		return
	end
	local anew = t.key ~= shown_key or shown_frame ~= PC.frame - 1
	shown_key, shown_frame = t.key, PC.frame
	local w = W.text_width(gui, t.title)
	for _, line in ipairs(t.lines) do w = math.max(w, W.text_width(gui, line)) end
	local h = ONE_H
	if #t.lines == 1 then h = h + BETWEEN + ONE_H
	elseif #t.lines > 1 then h = h + BETWEEN + PITCH * #t.lines end
	local edge = MARGIN + BORDER   -- from the text to the box's outer edge
	local at = t.at
	local x, y
	if at.above then
		x = math.max(edge, math.min(at.x + math.floor((at.w - w) / 2), sw - edge - w))
		y = math.max(edge, at.y - GAP - h)
	else
		x = at.x + at.w + GAP
		if x + w + edge > sw then x = at.x - GAP - w end
		x = math.max(edge, x)
		y = math.max(edge, math.min(at.y, sh - edge - h))
	end
	GuiAnimateBegin(gui)
	GuiAnimateAlphaFadeIn(gui, W.ID.TIP_FADE, FADE, 0, anew)
	GuiAnimateScaleIn(gui, W.ID.TIP_SCALE, SCALE, anew)
	GuiZSetForNextWidget(gui, Z_BOX)
	GuiImageNinePiece(gui, W.ID.TIP_BOX, x - MARGIN, y - MARGIN, w + MARGIN * 2, h + MARGIN * 2, 1, SPRITE, SPRITE)
	W.text(gui, x, y, t.title, nil, Z_TEXT)
	local ly = y + ONE_H + BETWEEN
	for _, line in ipairs(t.lines) do
		W.text(gui, x, ly, line, nil, Z_TEXT)
		ly = ly + PITCH
	end
	GuiAnimateEnd(gui)
end
