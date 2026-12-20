-- Potion Cellar's mod settings, in the game's mod_settings format. The mod reads them as
-- "potion_cellar.<id>" (PC.setting, in files/kit/base.lua).
-- This file has to stand on its own: the settings menu can't load the mod's own files for a
-- Workshop subscriber. Only the game's own files can be loaded here. So the menu's text is
-- written here, in T, and not in files/text.lua.
dofile("data/scripts/lib/mod_settings.lua")

-- The mod's version, the same as in files/version.lua (tests/panel.lua checks they agree).
local VERSION = "1.0.1"

local mod_id = "potion_cellar"

-- The menu's text: each setting's name and its tooltip.
-- The word before the type boxes' names, as files/text.lua's {show}: "Show Gases"
local SHOW = "Show"
-- The cellar within a sentence, and at a sentence's start or in a Title Case name, as
-- files/text.lua's {cellar} and {cellar_cap}
local CELLAR = "the Cellar"
local CELLAR_CAP = "The Cellar"
local T = {
	show_gases = {
		name = SHOW .. " Gases",
		tip = "List the gases. A flask holds a gas as it holds a liquid.",
	},
	show_fire = {
		name = SHOW .. " Fire",
		tip = "List the fires and sparks. Only reactions inside a flask make them.",
	},
	show_liquids = {
		name = SHOW .. " Liquids",
		tip = "List the liquids.",
	},
	show_solids = {
		name = SHOW .. " Powders",
		tip = "List the powders: what a pouch can hold.",
	},
	show_static = {
		name = SHOW .. " Solids",
		tip = "List the solids, such as rock. Only reactions inside a flask make them.",
	},
	show_misc = {
		name = SHOW .. " Items",
		tip = "List the stored items that aren't flasks or pouches, and the empty containers.",
	},
	show_unowned = {
		name = "Show Unowned",
		tip = "Also list the substances you have none of, faded.",
	},
	merge_display = {
		name = "Merge Visual Variants",
		tip = "List the things that only look or read different as one line.",
	},
	infinite = {
		name = "Infinite Cellar",
		tip = CELLAR_CAP .. " has every substance, container and item without end.\nWhat you really stored is still counted: " .. CELLAR .. " holds that again\nonce this is off.",
	},
	panel_pad = {
		name = "Panel Padding",
		tip = "The space around and between the things in the POTION CELLAR panel.",
	},
	screen_pad = {
		name = "Screen Edge Padding",
		tip = "The space between the POTION CELLAR panel and the edges of the screen.\nAt 0 the panel fills the screen, its border just off the edges.",
	},
	column_width = {
		name = "Column Width",
		tip = "The least width of a column in the POTION CELLAR panel's list.\nThe list has as many columns as fit, sharing its width alike.",
	},
	keep_log = {
		name = "Keep A Log",
		tip = "Keep a log of the mod's behaviour, for debugging and reporting issues.",
	},
	version = { name = "Version " .. VERSION, tip = "The version of Potion Cellar Inventory that is installed." },
}

-- The keyboard shortcuts, under a heading that folds ("+ Keyboard Shortcuts"). A shortcut's
-- line reads "Next Page: F", "Next Page: none", or "Next Page: Press a key..." once it is
-- clicked. `how` is the last line of every shortcut's tooltip; `how_open` the cellar's own key's,
-- which a right-click sets back to the usual key.
T.shortcuts = {
	heading = "Keyboard Shortcuts",
	none = "none",
	waiting = "Press a key...",
	unknown_key = "key ",
	how = "Left-click, then press a key. Right-click to unbind",
	how_open = "Left-click, then press a key. Right-click to set it back to Tilde",
}
-- Each shortcut's line and the first line of its tooltip (files/keys.lua acts on them).
T.key = {
	open = { name = "Open Or Close " .. CELLAR_CAP, tip = "Opens/closes the POTION CELLAR panel" },
	page_prev = { name = "Previous Page", tip = "Switches to the previous page of the panel" },
	page_next = { name = "Next Page", tip = "Switches to the next page of the panel" },
	search = { name = "Filter By Name", tip = "Focuses the 'Filter By Name' bar" },
	mix = { name = "Mix New Potion", tip = "Mixes a new potion on the Mix Potions page" },
	reset = { name = "Reset Mixture", tip = "Resets the mixture on the Mix Potions page" },
}
for _, box in ipairs({ "show_unowned", "merge_display", "show_gases", "show_fire", "show_liquids", "show_solids", "show_static", "show_misc" }) do
	-- (the type boxes but Item are on Mix Potions too)
	local both = not (box == "show_unowned" or box == "merge_display" or box == "show_misc")
	T.key[box] = { name = T[box].name, tip = both and "Triggers '" .. T[box].name .. "' on Mix Potions if shown, else on Browse Collection"
		or "Triggers '" .. T[box].name .. "' on the Browse Collection page" }
end

-- Keyboard shortcuts (Spellbook's, for this mod) -----------------------------------------------
-- Each is a setting "key_<id>" holding the key's SDL scancode as text ("" for none, as all but
-- the cellar's own key are to begin with); files/keys.lua acts on them. A shortcut's line is a
-- button: click it, then press the key (with the mouse still on the line; moving off it, or
-- clicking again, leaves it as it was). Right-click for none, or for the cellar's own key the
-- usual one. Escape isn't taken (it closes the menu). The heading folds the lines away; folded
-- to begin with.
local folded = { shortcuts = true }
local GROUP_INDENT = 6   -- how far a group's lines are in from its heading
local function heading(group, name)
	return { id = "heading_" .. group, ui_name = name, ui_description = "", not_setting = true,
		ui_fn = function(_, gui, _, im_id)
			if GuiButton(gui, im_id, mod_setting_group_x_offset, 0, (folded[group] and "+ " or "- ") .. name) then
				folded[group] = not folded[group]
			end
		end }
end
local KEY_ESCAPE = 41
local KEY_NAMES = {
	[40] = "Enter", [42] = "Backspace", [43] = "Tab", [44] = "Space", [45] = "-", [46] = "=", [47] = "[", [48] = "]",
	[49] = "\\", [51] = ";", [52] = "'", [53] = "Tilde", [54] = ",", [55] = ".", [56] = "/", [57] = "Caps Lock",
	[70] = "Print Screen", [71] = "Scroll Lock", [72] = "Pause", [73] = "Insert", [74] = "Home", [75] = "Page Up",
	[76] = "Delete", [77] = "End", [78] = "Page Down", [79] = "Right", [80] = "Left", [81] = "Down", [82] = "Up",
	[83] = "Num Lock", [84] = "Keypad /", [85] = "Keypad *", [86] = "Keypad -", [87] = "Keypad +", [88] = "Keypad Enter",
	[98] = "Keypad 0", [99] = "Keypad .",
	[224] = "Left Ctrl", [225] = "Left Shift", [226] = "Left Alt", [228] = "Right Ctrl", [229] = "Right Shift", [230] = "Right Alt",
}
for i = 0, 25 do KEY_NAMES[4 + i] = string.char(65 + i) end
for i = 1, 9 do KEY_NAMES[29 + i] = tostring(i); KEY_NAMES[88 + i] = "Keypad " .. i end
KEY_NAMES[39] = "0"
for i = 1, 12 do KEY_NAMES[57 + i] = "F" .. i end
local function key_name(code) return KEY_NAMES[code] or (T.shortcuts.unknown_key .. code) end
local binding = nil   -- the id of the shortcut waiting for a key
local function shortcut_ui(_, gui, _, im_id, setting)
	if folded.shortcuts then
		if binding == setting.id then binding = nil end
		return
	end
	local key = mod_id .. "." .. setting.id
	local code = tonumber(ModSettingGetNextValue(key))
	local waiting = binding == setting.id
	local shown = waiting and T.shortcuts.waiting or (code and key_name(code) or T.shortcuts.none)
	local clicked, right_clicked = GuiButton(gui, im_id, mod_setting_group_x_offset + GROUP_INDENT, 0, setting.ui_name .. ": " .. shown)
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	GuiTooltip(gui, setting.ui_description, setting.how)
	local function set(value)
		ModSettingSetNextValue(key, value, false)
		ModSettingSet(key, value)
		binding = nil
	end
	if right_clicked then
		set(setting.value_default)
	elseif clicked then
		binding = (not waiting) and setting.id or nil
	elseif waiting and not hovered then
		binding = nil
	elseif waiting and InputIsKeyJustDown then
		for k = 4, 231 do
			if k ~= KEY_ESCAPE and InputIsKeyJustDown(k) then
				set(tostring(k))
				break
			end
		end
	end
end
local function shortcut(id, usual)
	return { id = "key_" .. id, ui_name = T.key[id].name, ui_description = T.key[id].tip, value_default = usual or "",
		how = id == "open" and T.shortcuts.how_open or T.shortcuts.how,
		scope = MOD_SETTING_SCOPE_RUNTIME, ui_fn = shortcut_ui }
end

-- "Infinite Cellar" is switched off (files/cellar.lua's PC.INFINITE_SETTING, the same
-- switch): the line is put in the menu, above Panel Padding, only while this is true.
local INFINITE_SETTING = false
local infinite_line = {
	-- everything unlimited (files/cellar.lua: PC.infinite); what the cellar really holds is
	-- kept meanwhile
	id = "infinite",
	ui_name = T.infinite.name,
	ui_description = T.infinite.tip,
	value_default = false,
	scope = MOD_SETTING_SCOPE_RUNTIME,
}

mod_settings_version = 1
mod_settings =
{
	{
		-- (hidden: the page of the panel that is shown: view, mix or retrieve)
		id = "page",
		value_default = "view",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- the boxes of the panel's Browse Collection page, in their order (files/core.lua: PC.box): a
		-- click on a box changes its setting too. Hidden: no line in the menu (asked for in
		-- play: unneeded, the boxes are on the page); their shortcuts are in the menu
		id = "show_unowned",
		ui_name = T.show_unowned.name,
		ui_description = T.show_unowned.tip,
		value_default = true,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "merge_display",
		ui_name = T.merge_display.name,
		ui_description = T.merge_display.tip,
		value_default = true,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_gases",
		ui_name = T.show_gases.name,
		ui_description = T.show_gases.tip,
		value_default = true,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_fire",
		ui_name = T.show_fire.name,
		ui_description = T.show_fire.tip,
		value_default = true,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_liquids",
		ui_name = T.show_liquids.name,
		ui_description = T.show_liquids.tip,
		value_default = true,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_solids",
		ui_name = T.show_solids.name,
		ui_description = T.show_solids.tip,
		value_default = true,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_static",
		ui_name = T.show_static.name,
		ui_description = T.show_static.tip,
		value_default = true,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_misc",
		ui_name = T.show_misc.name,
		ui_description = T.show_misc.tip,
		value_default = true,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	-- (Mix Potions' own type boxes, kept apart from Browse Collection's: asked for in play)
	{ id = "mix_show_gases", ui_name = T.show_gases.name, ui_description = T.show_gases.tip, value_default = true, hidden = true, scope = MOD_SETTING_SCOPE_RUNTIME },
	{ id = "mix_show_fire", ui_name = T.show_fire.name, ui_description = T.show_fire.tip, value_default = true, hidden = true, scope = MOD_SETTING_SCOPE_RUNTIME },
	{ id = "mix_show_liquids", ui_name = T.show_liquids.name, ui_description = T.show_liquids.tip, value_default = true, hidden = true, scope = MOD_SETTING_SCOPE_RUNTIME },
	{ id = "mix_show_solids", ui_name = T.show_solids.name, ui_description = T.show_solids.tip, value_default = true, hidden = true, scope = MOD_SETTING_SCOPE_RUNTIME },
	{ id = "mix_show_static", ui_name = T.show_static.name, ui_description = T.show_static.tip, value_default = true, hidden = true, scope = MOD_SETTING_SCOPE_RUNTIME },
	{
		-- the space around and between what the panel holds (files/kit/panel.lua: PAD). The
		-- slider gives fractions; the panel takes the nearest whole number
		id = "panel_pad",
		ui_name = T.panel_pad.name,
		ui_description = T.panel_pad.tip,
		value_default = 4,
		value_min = 2,
		value_max = 8,
		value_display_formatting = " $0",
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- the space between the panel and the screen's edges, all four (files/ui/panel.lua;
		-- asked for in play): 0 for the panel the whole screen, its border just off it. To
		-- begin with: 10, the setting in use in play when its settings were made the usual
		-- ones (asked for in play). The slider gives fractions; the panel takes the nearest
		-- whole number
		id = "screen_pad",
		ui_name = T.screen_pad.name,
		ui_description = T.screen_pad.tip,
		value_default = 10,
		value_min = 0,
		value_max = 60,
		value_display_formatting = " $0",
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- the least width of a column of the list, its picture and names (files/ui/list.lua;
		-- asked for in play). To begin with: the width set in play, where the usual panel
		-- has four columns and the names of the gases, liquids and solids are whole. The
		-- slider gives fractions; the list takes the nearest whole number
		id = "column_width",
		ui_name = T.column_width.name,
		ui_description = T.column_width.tip,
		value_default = 130,
		value_min = 70,
		value_max = 320,
		value_display_formatting = " $0",
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	heading("shortcuts", T.shortcuts.heading),
	shortcut("open", "53"),
	shortcut("page_prev"),
	shortcut("page_next"),
	shortcut("search"),
	shortcut("mix"),
	shortcut("reset"),
	shortcut("show_unowned"),
	shortcut("merge_display"),
	shortcut("show_gases"),
	shortcut("show_fire"),
	shortcut("show_liquids"),
	shortcut("show_solids"),
	shortcut("show_static"),
	shortcut("show_misc"),
	{
		-- (hidden, with no line in the menu yet: the panel's layer; empty for the usual one)
		id = "panel_z",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "keep_log",
		ui_name = T.keep_log.name,
		ui_description = T.keep_log.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: the log's newest lines, handed over each time the game is paused; not shown yet)
		id = "log_view",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "version",
		ui_name = T.version.name,
		ui_description = T.version.tip,
		not_setting = true,
		ui_fn = function(_, gui, _, _, setting)
			GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
			GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
			GuiTooltip(gui, setting.ui_description, "")
		end,
	},
}

if INFINITE_SETTING then
	for i, setting in ipairs(mod_settings) do
		if setting.id == "panel_pad" then table.insert(mod_settings, i, infinite_line) break end
	end
end

function ModSettingsUpdate( init_scope )
	mod_settings_update( mod_id, mod_settings, init_scope )
end

function ModSettingsGuiCount()
	return mod_settings_gui_count( mod_id, mod_settings )
end

function ModSettingsGui( gui, in_main_menu )
	mod_settings_gui( mod_id, mod_settings, gui, in_main_menu )
end
