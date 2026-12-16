-- Potion Cellar: what every part of the mod shares that is its own: its version, its text and
-- the filter box's text. The mod settings, the run's values, the log, messages and the mouse
-- buttons are the panel kit's (files/kit/base.lua), which adds them to PC.

PC.VERSION = POTION_CELLAR_VERSION or "?"   -- files/version.lua

-- Every piece of text a player reads in the game is in files/text.lua (POTION_CELLAR_TEXT),
-- which says where each is shown: the code asks for a piece by its name there,
-- PC.text.panel.title, and writes none itself.
PC.text = POTION_CELLAR_TEXT
PC.prepare_text(PC.text)

-- The filter box's text: only the substances whose name holds it are listed. It isn't kept
-- from game to game.
PC.filter_text = PC.filter_text or ""
function PC.set_filter(text)
	PC.filter_text = text or ""
end

-- The panel's boxes, each a mod setting of the same name (settings.lua), all ticked unless
-- unticked: "Show unowned" (the substances there is none of are listed too, faded), "Show potions" (the liquids are listed, and the
-- flask's line of each powder the game fills flasks with), "Show gases" (the gases: they
-- have the flask for their picture too, and a box of their own all the same), "Show powders"
-- (the powders: what has a pouch), "Merge functional variants" (the
-- materials of one name are one line) and "Merge color variants" (a material and its colours
-- are one line). A click on a box says so in a message.
PC.BOXES = { "show_unowned", "show_potions", "show_gases", "show_powders", "merge_variants", "merge_colors" }
function PC.box(id) return PC.setting(id) ~= false end
function PC.set_box(id, on)
	PC.set_setting(id, on)
	PC.log(PC.text.name[id] .. (on and " ticked" or " unticked"))
	PC.message(PC.fill(on and PC.text.message.ticked or PC.text.message.unticked, { box = PC.text.name[id] }))
end
