-- Potion Cellar: keyboard shortcuts (asked for in play). Each has a mod setting, "key_<id>",
-- holding the key's SDL scancode as text ("" for none). settings.lua lists the same ids, and
-- sets a key by having it pressed. To begin with only the cellar's own key has one, the key
-- left of 1 (PC.KEY_OPEN: ` and ~ on most keyboards); the others have none, so none clashes
-- with the game's keys or another mod's.
--
-- The cellar's key works as files/game.lua says (also while the filter box has the keyboard,
-- unless the box reads that key: a letter is typed there). The others act once as their key goes
-- down, only while the cellar is open, not while the filter box has the keyboard (the keys are
-- typed there) and not while a mouse button is held (as Spellbook's).

PC.SHORTCUTS = {
	"open",                                    -- open or close the cellar
	"page_prev", "page_next",                  -- the panel's pages, round from the last to the first
	"search",                                  -- the filter box
	"mix", "reset",                            -- on the Mix page: Mix New Potion, Reset Mixture
	"show_unowned", "merge_display",           -- the Browse Collection page's boxes
	"show_gases", "show_fire", "show_liquids", "show_solids", "show_static", "show_misc",
}

-- A shortcut's key, or nil. The cellar's own key is never none: with no key set it is the usual one.
function PC.key_of(id)
	local code = tonumber(PC.setting("key_" .. id))
	if code and code > 0 then return code end
	if id == "open" then return PC.KEY_OPEN end
	return nil
end

-- Another page: the next or previous of PC.PAGES, round from the last to the first.
local function turn(step)
	local now = PC.page()
	for i, page in ipairs(PC.PAGES) do
		if page == now then
			PC.set_page(PC.PAGES[(i - 1 + step) % #PC.PAGES + 1])
			return
		end
	end
end

local ACTIONS = {
	page_prev = function() turn(-1) end,
	page_next = function() turn(1) end,
	search = function(player, code) PC.focus_search(player, code) end,
	-- (as the page's buttons: only on the Mix page; when it can't be made, a message says why)
	mix = function(player)
		if not PC.view().pick then return end
		local can, why = PC.can_make(player)
		if can then PC.make(player) else PC.message(why) end
	end,
	reset = function()
		if not PC.view().pick or PC.picked_total() <= 0 then return end
		PC.sound("select")
		PC.reset_picked()
		PC.save_cellar()
	end,
}
-- (a type box's shortcut acts on the page shown's box: Mix Potions' own there, otherwise
-- Browse Collection's, PC.page_box)
for _, box in ipairs(PC.BOXES) do
	ACTIONS[box] = function()
		local id = PC.page_box(box)
		PC.set_box(id, not PC.box(id))
	end
end

local was_down = {}   -- shortcut id -> its key was down last frame

-- Each frame while the cellar is open (files/game.lua), before the page shown is settled.
function PC.run_shortcuts(player)
	local typing = PC.ui.search_focus == true
	local held = PC.button_held()
	for _, id in ipairs(PC.SHORTCUTS) do
		if id ~= "open" then
			local code = PC.key_of(id)
			local down = code ~= nil and InputIsKeyDown(code)
			if down and not was_down[id] and not typing and not held then
				PC.log("shortcut: " .. id .. " (key " .. code .. ")")
				ACTIONS[id](player, code)
			end
			was_down[id] = down
		end
	end
end
