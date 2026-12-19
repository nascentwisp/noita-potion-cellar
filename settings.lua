-- Potion Cellar's mod settings, in the game's mod_settings format. The mod reads them as
-- "potion_cellar.<id>" (PC.setting, in files/kit/base.lua).
-- This file has to stand on its own: the settings menu can't load the mod's own files for a
-- Workshop subscriber. Only the game's own files can be loaded here. So the menu's text is
-- written here, in T, and not in files/text.lua.
dofile("data/scripts/lib/mod_settings.lua")

-- The mod's version, the same as in files/version.lua (tests/panel.lua checks they agree).
local VERSION = "1.0.0"

local mod_id = "potion_cellar"

-- The menu's text: each setting's name and its tooltip.
local T = {
	show_gases = {
		name = "Show Gases",
		tip = "List the gases. A flask holds a gas as it holds a liquid.",
	},
	show_fire = {
		name = "Show Fire",
		tip = "List the fires and sparks. Only reactions inside a flask make them.",
	},
	show_liquids = {
		name = "Show Liquids",
		tip = "List the liquids.",
	},
	show_solids = {
		name = "Show Powders",
		tip = "List the powders: what a pouch can hold.",
	},
	show_static = {
		name = "Show Solids",
		tip = "List the solids, such as rock. Only reactions inside a flask make them.",
	},
	show_misc = {
		name = "Show Misc Items",
		tip = "List the stored items that are neither a flask nor a pouch.",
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
		tip = "The cellar has every substance, container and item without end.\nWhat you really stored is still counted: the cellar holds that again\nonce this is off.",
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
		-- (hidden: the page of the panel that is shown: view, mix_flask, mix_pouch or retrieve)
		id = "page",
		value_default = "view",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- the boxes of the panel's Browse Cellar page, in their order (files/core.lua: PC.box): a
		-- click on a box changes its setting too
		id = "show_unowned",
		ui_name = T.show_unowned.name,
		ui_description = T.show_unowned.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "merge_display",
		ui_name = T.merge_display.name,
		ui_description = T.merge_display.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_gases",
		ui_name = T.show_gases.name,
		ui_description = T.show_gases.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_fire",
		ui_name = T.show_fire.name,
		ui_description = T.show_fire.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_liquids",
		ui_name = T.show_liquids.name,
		ui_description = T.show_liquids.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_solids",
		ui_name = T.show_solids.name,
		ui_description = T.show_solids.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_static",
		ui_name = T.show_static.name,
		ui_description = T.show_static.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_misc",
		ui_name = T.show_misc.name,
		ui_description = T.show_misc.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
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
