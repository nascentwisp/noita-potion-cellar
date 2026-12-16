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
