-- Potion Cellar: entry point. Loads the mod's files (each one's first lines say what it holds)
-- and hands the game's callbacks to them: files/game.lua has what runs each frame.

-- The mod's one table. The panel kit's files (files/kit/: the same files as the sister mod
-- Spellbook Inventory has, brought over by dev/sync_kit.sh and never edited here) add to the
-- table they are given, and know the mod by this.
PC = PC or {}
PC.kit = {
	mod = "potion_cellar", name = "Potion Cellar", run = "potion_cellar_",
	log_settings = { "page", "show_gases", "show_liquids", "show_solids", "show_static", "show_fire", "show_misc", "show_unowned", "merge_display", "infinite", "panel_pad" },
}
KIT_HOST = PC

for _, file in ipairs({
	"version", "text",                       -- the version; every text players read
	"kit/base", "kit/player",                -- the kit: settings, the run's values, the log, messages, mouse buttons; the player
	"core", "material_defaults", "texture_colors", "materials",   -- the mod's text and the filter's; the game's own values for a material's properties; the colours of its materials' pictures; what its files say of each material
	"flask_fills",                              -- which materials the game's scripts fill a flask with
	"wiki_labels",                              -- what the Noita wiki calls each material of a shared name
	"substances", "cellar",                     -- the game's liquids, powders and gases, and what a flask's reactions make of them; what the cellar holds
	"item_files", "game_items",                 -- the game's files of the items a player carries; what each is called and its picture
	"items", "game", "keys",                    -- the player's items; each frame's order; the keyboard shortcuts
	"kit/widgets", "kit/mouse", "kit/search", "kit/list_view", "kit/panel",   -- the kit: drawing helpers, the mouse, the panel with its search box and its list's view
	"ui/tooltip", "ui/list", "ui/store", "ui/mix", "ui/pages", "ui/panel",   -- the list's tooltip; the list in the panel; the item slots' row under the list and the Mix page's part beside it; the pages' names; what the panel holds
}) do
	dofile_once("mods/potion_cellar/files/" .. file .. ".lua")
end

function OnWorldPostUpdate() PC.run_frame() end
function OnPausedChanged(is_paused, is_inventory_pause) PC.paused_changed(is_paused, is_inventory_pause) end
function OnPausePreUpdate() PC.paused_frame() end
