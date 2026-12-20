-- Potion Cellar: what runs each frame. The game's callbacks (init.lua hands them over:
-- PC.run_frame and, while the game is paused, PC.paused_frame) run a frame: the mouse buttons,
-- the player entity, the cellar's key, and while the cellar is open the panel's drawing.
--
-- The cellar is opened and closed with a key of its own, not with the inventory (asked for in
-- play: the panel is at its best wide, over most of the screen, and a press on it over the
-- inventory also took hold of the wand or spell under it, which a mod can't prevent). The
-- inventory opening closes it, and the key with the inventory open closes the inventory and
-- then opens it (see Closing the inventory, below). While it
-- is open the game's world is darkened as it is with the inventory open, and, as with the
-- inventory open, a left click fires no wand while the player can still walk, fly and kick
-- (asked for in play: at first the controls were all off): see The cover, below, and after
-- it what is done about a fire button already held as the cellar opens. The camera doesn't
-- move with the mouse meanwhile, as it doesn't with the inventory open: see The camera.

local gui = nil
local ready = false               -- the first frame with a player has been run
local was_open = false
local inventory_pause = false     -- the game is paused by the inventory being open

-- The key: to begin with the one left of 1 (` and ~ on most keyboards), by its place on the
-- keyboard; another can be set in the mod settings (PC.key_of, files/keys.lua).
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

-- The cover. With the inventory closed the game fires the held wand at a left click, on the
-- panel too: the kit's pictures don't take the mouse. A widget of a mod's that the mouse is
-- on does take the left click from the game (measured in play, in the sister mod: with an
-- unseen square under the mouse no wand fired, the inventory closed). So while the cellar is
-- open an unseen square as large as the screen is under the mouse, and the player's controls
-- stay on: only the filter box switches them off, while it has the keyboard (the kit's).
-- The square is in a GUI of its own, as the measured one was, so that nothing of the panel's
-- has it for a neighbour. That GUI's frame is started every frame (PC.run_frame,
-- PC.paused_frame), the cellar open or not: a GUI left without a frame keeps its last
-- frame's widgets under the mouse, and the wand would never fire again (seen in play, in
-- the sister mod).
local cover_gui = nil
local COVER_Z = -1000000
local function start_cover_frame()
	if cover_gui == nil then cover_gui = GuiCreate() end
	GuiStartFrame(cover_gui)
end
local function draw_cover(sw, sh)
	-- (the game counts an image as under the mouse within a square as wide as it is drawn)
	local side = math.max(sw, sh)
	GuiZSetForNextWidget(cover_gui, COVER_Z)
	GuiImage(cover_gui, 1, 0, 0, PC.widgets.HITBOX, 1, side / PC.widgets.HITBOX_SIZE, side / PC.widgets.HITBOX_SIZE)
end

-- A fire button held as the cellar opens. The cover takes only a click that begins on it, so
-- a button already held went on firing the wand, or spraying the flask (seen in play; the
-- inventory opening stops it). Read in the game's program: each frame the controls shift
-- what the fire button is into mButtonDownDelayLineFire and give mButtonDownFire the bit of
-- that line that is input_latency_frames old, and with the inventory open they take the
-- mouse's two buttons as let go, by a flag of the inventory's that a mod can't set without
-- opening it. So while the button held at the opening stays held, the mod keeps the input
-- delay at 1 and the fire buttons' lines empty each frame: the game then gives the fire
-- button the line's second bit, which is never set. The other buttons reach the game a
-- frame later meanwhile, and the controls stay on. It ends when the button is let go (the
-- line's first bit is what the game last read of the button) or the cellar closes, and the
-- delay is 0 again. A delay that is not 0 at the opening is something else's and is left
-- alone. The run has it written down while the delay is the mod's, so that a run saved
-- meanwhile gets its 0 back when it is loaded.
local FIRE_LINES = { "mButtonDownDelayLineFire", "mButtonDownDelayLineFire2" }
local DELAY = "input_latency_frames"
local HELD_KEY = PC.kit.run .. "fire_held"
local held_back = nil     -- the player whose held fire button is kept from the game
local held_frames = 0     -- for how many frames so far
local function controls_of(player) return EntityGetFirstComponentIncludingDisabled(player, "ControlsComponent") end
local function fire_held(cc)
	for _, line in ipairs(FIRE_LINES) do
		if (ComponentGetValue2(cc, line) or 0) % 2 == 1 then return true end
	end
	return false
end
local function give_fire_back(player, why)
	local cc = controls_of(player)
	if cc then ComponentSetValue2(cc, DELAY, 0) end
	held_back = nil
	PC.set_run_value(HELD_KEY, "")
	PC.log("held fire button: " .. why .. ", the game has it again")
end
local function hold_fire_back(player)
	local cc = controls_of(player)
	if not cc or not fire_held(cc) or (ComponentGetValue2(cc, DELAY) or 0) ~= 0 then return end
	held_back, held_frames = player, 0
	PC.set_run_value(HELD_KEY, "1")
	PC.log("held fire button: kept from the game until it is let go")
end
local function held_fire_frame(player, open)
	if held_back == nil then return end
	local cc = controls_of(player)
	if not open then return give_fire_back(player, "the cellar closed") end
	if player ~= held_back or not cc then return give_fire_back(player, "another player entity") end
	if not fire_held(cc) then return give_fire_back(player, "let go") end
	-- (for the log, once: what the game made of the first frame's writing)
	held_frames = held_frames + 1
	if held_frames == 2 then
		PC.log("held fire button: the game's input delay reads " .. tostring(ComponentGetValue2(cc, DELAY))
			.. ", its fire button " .. (ComponentGetValue2(cc, "mButtonDownFire") and "down" or "not down"))
	end
	ComponentSetValue2(cc, DELAY, 1)
	for _, line in ipairs(FIRE_LINES) do ComponentSetValue2(cc, line, 0) end
end

-- The camera. With the inventory closed the game moves the camera a little with the mouse,
-- towards where the player aims; with the inventory open it doesn't, and with the cellar open
-- it did (seen in play: the world moved behind the panel as the mouse did). Read in the
-- game's program: each frame the player's camera is PlatformShooterPlayerComponent's
-- mSmoothedCameraPosition, which follows the player, and, while move_camera_with_aim is set,
-- what the aim adds: mSmoothedAimingVector times mCameraDistanceLerped with a mouse, the
-- vector alone with a gamepad (mHasGamepadControlsPrev). The vector follows the mouse, and
-- with the inventory open its steps are made nothing, by a flag of the inventory's that a mod
-- can't set without opening it. (The game's free camera, GameSetCameraFree, is its debug one:
-- keys move it and it makes a light of its own.) So while the cellar is open the mod has
-- move_camera_with_aim off: the camera is where the player is, whatever the mouse does, and
-- still follows a player who walks. So that the camera doesn't jump, what the aim added is
-- added to the smoothed place as the switch goes off, which the game then brings to the
-- player at its own pace; and as the switch goes on again the vector is made nothing, so the
-- aim adds nothing at first: the camera goes on from where it is, and the game turns it to
-- the mouse at its own pace, or holds it there while the inventory is open (seen in play:
-- with the vector left as it stood, the inventory opened from the cellar had the camera go
-- to where the mouse pointed before the cellar opened). A switch that is off already as the
-- cellar opens is something else's and is left alone. The run has it written down while the switch is off by the mod, so that a
-- run saved meanwhile gets it back when it is loaded, and so does a player entity that went
-- away with it off (the player changed into something else) when it is the player's again.
local CAMERA = "PlatformShooterPlayerComponent"
local AIM, PLACE, VECTOR, DISTANCE, PAD = "move_camera_with_aim", "mSmoothedCameraPosition", "mSmoothedAimingVector",
	"mCameraDistanceLerped", "mHasGamepadControlsPrev"
local CAMERA_KEY = PC.kit.run .. "camera_held"
local camera_held = nil   -- the player whose camera the mod keeps from following the aim
local function camera_of(player) return EntityGetFirstComponentIncludingDisabled(player, CAMERA) end
-- What the aim adds to the camera's place, and the smoothed place; nil when one can't be read.
local function aim_part(c)
	local vx, vy = ComponentGetValue2(c, VECTOR)
	local px, py = ComponentGetValue2(c, PLACE)
	local d = ComponentGetValue2(c, PAD) and 1 or ComponentGetValue2(c, DISTANCE)
	for _, n in ipairs({ vx or false, vy or false, px or false, py or false, d or false }) do
		if type(n) ~= "number" or n ~= n then return nil end
	end
	return vx * d, vy * d, px, py
end
-- The smoothed place with the aim's part added; the part, for the log.
local function add_aim_to_place(c)
	local ax, ay, px, py = aim_part(c)
	if not ax then return "not read" end
	ComponentSetValue2(c, PLACE, px + ax, py + ay)
	return string.format("%.1f, %.1f", ax, ay)
end
local function hold_camera(player)
	local c = camera_of(player)
	if not c or ComponentGetValue2(c, AIM) ~= true then return end
	local part = add_aim_to_place(c)
	ComponentSetValue2(c, AIM, false)
	camera_held = player
	PC.set_run_value(CAMERA_KEY, "1")
	PC.log("camera: kept from following the aim (what the aim added: " .. part .. ")")
end
-- The switch on again, on the player there is now and only where it is off. Another entity
-- than the one it was switched off for, with its switch on: the run keeps it written down.
local function give_camera_back(player, why)
	local same = camera_held == nil or camera_held == player
	camera_held = nil
	local c = camera_of(player)
	if c and ComponentGetValue2(c, AIM) == false then
		ComponentSetValue2(c, AIM, true)
		ComponentSetValue2(c, VECTOR, 0, 0)
		PC.set_run_value(CAMERA_KEY, "")
		PC.log("camera: " .. why .. ", it follows the aim again, from where it is")
	elseif same and GlobalsGetValue(CAMERA_KEY, "") ~= "" then
		PC.set_run_value(CAMERA_KEY, "")
		PC.log("camera: " .. why .. ", and the game has it following the aim already")
	end
end
local function camera_frame(player, open)
	if camera_held ~= nil then
		if not open then
			give_camera_back(player, "the cellar closed")
		elseif player ~= camera_held then
			PC.log("camera: another player entity than the one it was held for")
			give_camera_back(player, "another player entity")
		end
	elseif not open and GlobalsGetValue(CAMERA_KEY, "") == "1" then
		local c = camera_of(player)
		if c and ComponentGetValue2(c, AIM) == false then give_camera_back(player, "left held before") end
	end
end

-- The body another mod gives a dead player: Entangled Worlds (read in its files) keeps the
-- player's entity in a run value on a death, kills it and gives the player another entity,
-- tagged ew_notplayer and with the player's tag too, which it kills in turn on a revive.
-- What the cellar keeps is under the player's own entity (files/items.lua), and an item kept
-- under the other would go with it. So the cellar isn't opened in such a body, and closes
-- when the player comes to be in one (asked for in play). The tag it has, or nil.
local DEAD_BODY_TAGS = { "ew_notplayer" }
local function dead_body(player)
	for _, tag in ipairs(DEAD_BODY_TAGS) do
		if EntityHasTag(player, tag) then return tag end
	end
	return nil
end

-- Opened, the panel has focus at once, as after a press on it (asked for in play: the wheel
-- scrolled the list only after a click on the panel). A press elsewhere still takes it away.
local function open_cellar(player)
	PC.cellar_open = true
	PC.ui.panel_focus = true
	PC.log("cellar opened")
	PC.sound("open")
	hold_fire_back(player)
	hold_camera(player)
end
-- (quiet: closed by the inventory opening, which has the game's own sound)
local function close_cellar(player, quiet)
	PC.cellar_open = false
	PC.log("cellar closed")
	if not quiet then PC.sound("close") end
end

-- Closing the inventory, for the key pressed while it is open (asked for in play: the
-- inventory's key already closed the cellar and opened the inventory). Read in the game's
-- program: the inventory's own update opens or closes it (InventoryGuiComponent.mActive)
-- when ControlsComponent.mButtonFrameInventory, which the controls set to the frame's number
-- as the inventory's key goes down, is the frame's number (the counter GameGetFrameNum
-- reads); closing, it also does what it does to a wand edited in the inventory. So the mod
-- writes a frame's number there, as a press of the inventory's key would, and the game
-- closes it its own way. Which number: in play the frame's own did nothing (the log had it
-- each time), so the inventory's update comes before the mod in a frame, and the mod writes
-- the next frame's number, which the next update has whichever of the two comes first. A
-- counter that has stood still since (as it might while the game is paused) gets its own
-- number written instead. The cellar opens once the game says the inventory is closed; if
-- it hasn't within a few frames the mod stops waiting, and the log says so, with the frame
-- numbers. Either way the field then gets back what it held before (the frame of the
-- inventory key's last real press), so that a counter standing still doesn't have the game
-- open the inventory again. Not while a mouse button is held: something may be being
-- dragged in the inventory.
local CLOSE_WAIT = 4
local closing_inventory = nil   -- { at: the frame's number when asked, left: frames to wait, again: asked anew, before: the field's value }
local function close_inventory(player)
	local cc = controls_of(player)
	if not cc then return end
	if PC.button_held() then
		PC.log("the key with the inventory open and a mouse button held: nothing done")
		return
	end
	local now = GameGetFrameNum()
	closing_inventory = { at = now, left = CLOSE_WAIT, before = ComponentGetValue2(cc, "mButtonFrameInventory") or 0 }
	ComponentSetValue2(cc, "mButtonFrameInventory", now + 1)
	PC.log("the key with the inventory open: the game told its inventory key was pressed, to close it")
end
-- Each frame while waiting (before the key is read, so not in the frame it was asked).
local function wait_for_inventory(player)
	local c = closing_inventory
	if not c then return end
	local cc = controls_of(player)
	local function done()
		closing_inventory = nil
		if cc then ComponentSetValue2(cc, "mButtonFrameInventory", c.before) end
	end
	if PC.cellar_open then return done() end
	if not GameIsInventoryOpen() then
		done()
		open_cellar(player)
		return
	end
	if cc and not c.again and GameGetFrameNum() == c.at then
		ComponentSetValue2(cc, "mButtonFrameInventory", c.at)
		c.again = true
	end
	c.left = c.left - 1
	if c.left <= 0 then
		done()
		PC.log("the inventory did not close after the key: the cellar stays closed (frame numbers: asked at " .. c.at
			.. ", now " .. GameGetFrameNum() .. ")")
	end
end

local function with_player()
	local player = PC.get_player()
	if player == nil then return end
	if not ready then
		-- (a run saved while the search box had the keyboard gets its controls back)
		PC.restore_controls(player)
		-- (and one saved while a held fire button was kept from the game, its input delay)
		if GlobalsGetValue(HELD_KEY, "") == "1" then give_fire_back(player, "the run was saved meanwhile") end
		PC.load_cellar()
		ready = true
	end
	-- (the inventory closing after the key: the cellar opens)
	wait_for_inventory(player)
	-- the key, as it goes down, also while the filter box has the keyboard (asked for in
	-- play: it did nothing then; the box types nothing for this key, and gives the keyboard
	-- back as the cellar closes, below). It opens the cellar only with the inventory closed
	-- (seen in play: opened over the inventory, the inventory stayed open under it); with it
	-- open it has the game close it first (Closing the inventory, above). A key set in the mod
	-- settings that the box reads (a letter) is typed there instead while it has the keyboard
	local open_key = PC.key_of("open")
	local key_down = InputIsKeyDown(open_key) and not (PC.ui.search_focus and PC.search_reads(open_key))
	local dead = dead_body(player)
	if key_down and not key_was_down then
		if PC.cellar_open then
			close_cellar(player)
		elseif dead then
			PC.log("the key in another mod's body for a dead player (" .. dead .. "): not opened")
			PC.message(PC.text.message.dead)
		elseif not GameIsInventoryOpen() then
			open_cellar(player)
		elseif not closing_inventory then
			close_inventory(player)
		end
	end
	key_was_down = key_down
	-- (the controls are on while the cellar is open, so the inventory's key works: the
	-- inventory takes the cellar's place)
	if PC.cellar_open and GameIsInventoryOpen() then
		PC.log("the inventory opened")
		close_cellar(player, true)
	end
	if PC.cellar_open and dead then
		PC.log("the player is in another mod's body for a dead player (" .. dead .. ")")
		close_cellar(player)
	end
	local open = PC.cellar_open
	held_fire_frame(player, open)
	camera_frame(player, open)
	PC.keep_held_item(player, open)
	-- (an item that was in the player's hand when it was stored is moved once the game has
	-- put it away, the cellar open or not)
	PC.store_pending(player)
	-- (an item given back or made: taken in hand once it is carried)
	PC.equip_pending(player)
	PC.infinite_frame()
	if open then
		darken(player)
		-- the keyboard shortcuts; then the page shown, for this frame's drawing: a click on
		-- another page's name counts from here
		PC.run_shortcuts(player)
		PC.page_frame()
		PC.page_boxes()
		PC.panel_place()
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
		draw_cover(sw, sh)
		PC.draw_panel(gui, player, sw, sh)
		-- (a line's tooltip, which the list asked for: after the panel, outside its fade-in)
		PC.tooltip.draw(gui, sw, sh)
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
	start_cover_frame()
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
		start_cover_frame()
	end
end
