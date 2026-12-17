-- Potion Cellar: what runs each frame. The game's callbacks (init.lua hands them over:
-- PC.run_frame and, while the game is paused, PC.paused_frame) run a frame: the mouse buttons,
-- the player entity, the cellar's key, and while the cellar is open the panel's drawing.
--
-- The cellar is opened and closed with a key of its own, not with the inventory (asked for in
-- play: the panel is at its best wide, over most of the screen, and a press on it over the
-- inventory also took hold of the wand or spell under it, which a mod can't prevent). The key
-- opens it only while the inventory is closed. While it is open the game's world is darkened
-- as it is with the inventory open, and the player's controls are off, as they are while the
-- filter box has the keyboard: with the inventory closed the game would fire the held wand at
-- a click on the panel.

local gui = nil
local ready = false               -- the first frame with a player has been run
local was_open = false
local inventory_pause = false     -- the game is paused by the inventory being open

-- The key: the one left of 1 (` and ~ on most keyboards), by its place on the keyboard.
PC.KEY_OPEN = 53
local key_was_down = false
PC.cellar_open = false

-- The darkening. The game darkens its world while the inventory is open, under all of its
-- interface (the wands, the items, the health bars and the rest stay as they are), and fades
-- it in and out. Read in the game's program: each frame it moves the player's
-- InventoryGuiComponent.mBackgroundOverlayAlpha a part of the way (7 times the frame's length:
-- 7/60) to 0.5 with the inventory open and to 0 with it closed, and gives the world's drawing
-- black of that strength. So while the cellar is open the mod writes that value: what the
-- game has now, moved the same part of the way to 0.5, and made as much larger as the game's
-- own step towards 0 will take off it again. Closed, the mod writes nothing and the game
-- fades it out.
local DARK, DARK_STEP = 0.5, 7 / 60
local function darken(player)
	local c = EntityGetFirstComponentIncludingDisabled(player, "InventoryGuiComponent")
	if not c then return end
	local now = ComponentGetValue2(c, "mBackgroundOverlayAlpha") or 0
	local wanted = now + (DARK - now) * DARK_STEP
	ComponentSetValue2(c, "mBackgroundOverlayAlpha", math.min(1, wanted / (1 - DARK_STEP)))
end

-- While the cellar is open the controls stay off, whatever the filter box does with them.
local kit_set_controls = PC.set_controls
function PC.set_controls(player, on)
	if on and PC.cellar_open then return end
	kit_set_controls(player, on)
end

-- What the player was holding down as the controls went off stays as it was in the game's
-- record of the controls (its fields were read in the game), so each is written as let go:
-- a key held while the cellar's key is pressed is not to go on moving or firing.
local HELD = {
	"mButtonDownFire", "mButtonDownFire2", "mButtonDownLeft", "mButtonDownRight", "mButtonDownUp", "mButtonDownDown",
	"mButtonDownJump", "mButtonDownFly", "mButtonDownKick", "mButtonDownThrow", "mButtonDownAction", "mButtonDownInteract",
}
local function open_cellar(player)
	PC.cellar_open = true
	kit_set_controls(player, false)
	local cc = EntityGetFirstComponentIncludingDisabled(player, "ControlsComponent")
	for _, field in ipairs(cc and HELD or {}) do pcall(ComponentSetValue2, cc, field, false) end
	PC.log("cellar opened")
end
local function close_cellar(player)
	PC.cellar_open = false
	PC.log("cellar closed")
end

local function with_player()
	local player = PC.get_player()
	if player == nil then return end
	if not ready then
		-- (a run saved while the search box had the keyboard gets its controls back)
		PC.restore_controls(player)
		PC.load_cellar()
		ready = true
	end
	-- the key, as it goes down; not while the filter box has the keyboard. It opens the
	-- cellar only with the inventory closed (seen in play: opened over the inventory, the
	-- inventory stayed open under it)
	local key_down = InputIsKeyDown(PC.KEY_OPEN)
	if key_down and not key_was_down and not (PC.ui and PC.ui.search_focus) then
		if PC.cellar_open then
			close_cellar(player)
		elseif not GameIsInventoryOpen() then
			open_cellar(player)
		end
	end
	key_was_down = key_down
	local open = PC.cellar_open
	PC.keep_held_item(player, open)
	-- (an item that was in the player's hand when it was stored is moved once the game has
	-- put it away, the cellar open or not)
	PC.store_pending(player)
	PC.infinite_frame()
	if open then
		darken(player)
		-- the page shown, for this frame's drawing: a click on another page's name counts from here
		PC.page_frame()
		PC.page_boxes()
		PC.player_now, PC.gui_now = player, gui
		-- (a drag on a substance's line ends when the button is let go, whatever is drawn then)
		if PC.widgets.grabbed("pick") and not PC.buttons.left then
			PC.widgets.let_go()
			PC.save_cellar()
		end
		PC.start_ui_frame()
		PC.read_mouse(gui)
		PC.widgets.read_panel_z()
		local sw, sh = GuiGetScreenDimensions(gui)
		PC.list.measure(gui)
		PC.draw_panel(gui, player, sw, sh)
	elseif was_open then
		-- (closed in the middle of a drag on a substance's line: what was picked is kept)
		if PC.widgets.grabbed("pick") then PC.save_cellar() end
		PC.kit_ui_closed()
		PC.restore_controls(player)
	end
	was_open = open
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
