-- Potion Cellar's mod settings, in the game's mod_settings format. The mod reads them as
-- "potion_cellar.<id>" (PC.setting, in files/kit/base.lua).
-- This file has to stand on its own: the settings menu can't load the mod's own files for a
-- Workshop subscriber. Only the game's own files can be loaded here. So the menu's text is
-- written here, in T, and not in files/text.lua.
dofile("data/scripts/lib/mod_settings.lua")

-- The mod's version, the same as in files/version.lua (tests/panel.lua checks they agree).
local VERSION = "0.1.0"

local mod_id = "potion_cellar"

-- The menu's text: each setting's name and its tooltip.
local T = {
	panel_collapsed = {
		name = "Collapse Panel",
		tip = "Whether the POTION CELLAR panel is expanded or collapsed\nto just a title bar.",
	},
	show_options = {
		name = "Show Panel Options",
		tip = "Show the options section of the POTION CELLAR panel",
	},
	show_gases = {
		name = "Show Gases",
		tip = "List the gases. A flask holds a gas as it holds a liquid.",
	},
	show_liquids = {
		name = "Show Liquids",
		tip = "List the liquids.",
	},
	show_solids = {
		name = "Show Powders",
		tip = "List the powders: what a pouch can hold.",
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
		name = "Merge Functionally Identical Items",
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
	column_width = {
		name = "Column Width",
		tip = "The least width of a column in the POTION CELLAR panel's list.\nThe list has as many columns as fit, sharing its width alike.",
	},
	-- (a button. While the panel is where it is to begin with, the button is grey and its
	-- tooltip ends with at_default)
	reset_panel = {
		name = "Reset Panel Position And Size",
		tip = "The POTION CELLAR panel can be dragged around by its title bar,\nand resized by dragging the bottom and right edges.\nThis button resets the size and position to the default.",
		at_default = "(The panel is already at its default size and position.)",
	},
	keep_log = {
		name = "Keep A Log",
		tip = "Keep a log of the mod's behaviour, for debugging and reporting issues.",
	},
	version = { name = "Version " .. VERSION, tip = "The version of Potion Cellar Inventory that is installed." },
}

mod_settings_version = 1
mod_settings =
{
	{
		-- whether the panel is collapsed to its title bar: the arrow on it changes it too
		id = "panel_collapsed",
		ui_name = T.panel_collapsed.name,
		ui_description = T.panel_collapsed.tip,
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- whether the panel shows its options, the filter box: the button on its title bar changes it too
		id = "show_options",
		ui_name = T.show_options.name,
		ui_description = T.show_options.tip,
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: the page of the panel that is shown: store, mix_flask, mix_pouch or retrieve)
		id = "page",
		value_default = "store",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- the boxes of the panel's Store Items page, in their order (files/core.lua: PC.box): a
		-- click on a box changes its setting too
		id = "show_gases",
		ui_name = T.show_gases.name,
		ui_description = T.show_gases.tip,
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
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_misc",
		ui_name = T.show_misc.name,
		ui_description = T.show_misc.tip,
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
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
		-- everything unlimited (files/cellar.lua: PC.infinite); what the cellar really holds is
		-- kept meanwhile
		id = "infinite",
		ui_name = T.infinite.name,
		ui_description = T.infinite.tip,
		value_default = false,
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
		-- the panel back in its usual place, at its usual size (asked for in play): the three
		-- hidden settings under this one emptied. A button while one of them holds something;
		-- grey text otherwise
		id = "reset_panel",
		ui_name = T.reset_panel.name,
		ui_description = T.reset_panel.tip,
		not_setting = true,
		ui_fn = function(_, gui, _, im_id, setting)
			local keys = { mod_id .. ".panel_pos", mod_id .. ".panel_width", mod_id .. ".panel_height" }
			local kept = false
			for _, key in ipairs(keys) do
				local v = ModSettingGetNextValue(key)
				if v ~= nil and v ~= "" then kept = true end
			end
			if kept then
				if GuiButton(gui, im_id, mod_setting_group_x_offset, 0, setting.ui_name) then
					for _, key in ipairs(keys) do
						ModSettingSetNextValue(key, "", false)
						ModSettingSet(key, "")
					end
				end
				GuiTooltip(gui, setting.ui_description, "")
			else
				GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
				GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
				GuiTooltip(gui, setting.ui_description, T.reset_panel.at_default)
			end
		end,
	},
	{
		-- (hidden: where the panel was dragged to, "x,y"; empty for its usual place)
		id = "panel_pos",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: how wide the panel was made by dragging its right edge; empty for its usual width)
		id = "panel_width",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: how tall the panel was made by dragging its bottom edge; empty for its usual height)
		id = "panel_height",
		value_default = "",
		hidden = true,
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

function ModSettingsUpdate( init_scope )
	mod_settings_update( mod_id, mod_settings, init_scope )
end

function ModSettingsGuiCount()
	return mod_settings_gui_count( mod_id, mod_settings )
end

function ModSettingsGui( gui, in_main_menu )
	mod_settings_gui( mod_id, mod_settings, gui, in_main_menu )
end
