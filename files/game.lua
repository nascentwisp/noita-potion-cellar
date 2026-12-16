-- Potion Cellar: what runs each frame. The game's callbacks (init.lua hands them over:
-- PC.run_frame and, while the game is paused, PC.paused_frame) run a frame: the mouse buttons,
-- the player entity, the held item, and with the inventory open the panel's drawing.

local gui = nil
local ready = false               -- the first frame with a player has been run
local inventory_was_open = false
local inventory_pause = false     -- the game is paused by the inventory being open

local function with_player()
	local player = PC.get_player()
	if player == nil then return end
	if not ready then
		-- (a run saved while the search box had the keyboard gets its controls back)
		PC.restore_controls(player)
		PC.load_cellar()
		ready = true
	end
	local open = GameIsInventoryOpen()
	PC.keep_held_item(player, open)
	if open then
		-- (a drag on a substance's line ends when the button is let go, whatever is drawn then)
		if PC.widgets.grabbed("pick") and not PC.buttons.left then
			PC.widgets.let_go()
			PC.save_cellar()
		end
		PC.start_ui_frame()
		PC.read_mouse(gui)
		PC.widgets.read_panel_z()
		local sw, sh = GuiGetScreenDimensions(gui)
		PC.draw_panel(gui, player, sw, sh)
	elseif inventory_was_open then
		PC.kit_ui_closed()
		PC.restore_controls(player)
	end
	inventory_was_open = open
end

-- One frame (OnWorldPostUpdate). The GUI's frame is started every frame, also with nothing to
-- draw: a GUI left without one keeps its last frame's widgets under the mouse.
function PC.run_frame()
	if gui == nil then gui = GuiCreate() end
	GuiStartFrame(gui)
	PC.frame = PC.frame + 1
	PC.read_buttons()
	with_player()
	PC.flush_log()
end

-- The game was paused or went on (OnPausedChanged).
function PC.paused_changed(is_paused, is_inventory_pause)
	inventory_pause = is_paused and is_inventory_pause
	-- the pause screen (where the mod settings are opened): they could show the log's newest lines
	if is_paused and not is_inventory_pause then PC.publish_log() end
end

-- A frame while the game is paused (OnPausePreUpdate). If the game is set to pause while the
-- inventory is open, world updates stop, so the mod runs from here instead.
function PC.paused_frame()
	if inventory_pause then
		PC.run_frame()
	elseif gui ~= nil then
		GuiStartFrame(gui)
	end
end
