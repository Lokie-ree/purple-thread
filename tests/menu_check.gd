extends Check
## Every menu on every input: in, out, and back, with no dead ends. Pausing freezes everything, and so does leaving.


func _ready() -> void:
	for device: String in ["touch", "keys", "stick"] as Array[String]:
		await _pause(device)
	await _leave()
	await _walk_with_keys()
	await _stray_palm()
	await _new_grip()
	await _notch()
	await _settings()
	finish("MENU")


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


## Touches arrive in window pixels.
func _scale() -> Vector2:
	return get_viewport().get_screen_transform().get_scale()


func _touch(at: Vector2, finger: int = 0) -> void:
	for down: bool in [true, false] as Array[bool]:
		var touch := InputEventScreenTouch.new()
		touch.index = finger
		touch.position = at
		touch.pressed = down
		await _send(touch)


func _key(code: Key) -> void:
	for down: bool in [true, false] as Array[bool]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		await _send(key)


func _button(number: JoyButton) -> void:
	for down: bool in [true, false] as Array[bool]:
		var button := InputEventJoypadButton.new()
		button.button_index = number
		button.pressed = down
		await _send(button)


func _ask_to_pause(device: String) -> void:
	match device:
		"touch":
			var spot: TouchScreenButton = game.get_node("Hud/PauseSpot")
			spot.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS  # this computer has no touchscreen
			await get_tree().process_frame
			# With a second finger, because the first one is steering.
			await _touch(spot.get_global_transform_with_canvas().origin * get_viewport().get_screen_transform().get_scale(), 1)
		"keys": await _key(KEY_ESCAPE)
		"stick": await _button(JOY_BUTTON_START)


func _top() -> String:
	return "" if menus().top() == null else String(menus().top().name)


func _pause(device: String) -> void:
	await new_game()
	await get_tree().process_frame
	expect(_top() == "Title", "%s: the title comes up" % device)
	var presses: Array[int] = [0]
	menus().get_node("%Play").pressed.connect(func() -> void: presses[0] += 1)
	await confirm(device)
	expect(presses[0] == 1, "%s: one press counts once (%d)" % [device, presses[0]])
	expect(_top() == "" and game.is_running(), "%s: Play starts a game" % device)
	await wait(2.0)
	await _ask_to_pause(device)
	expect(_top() == "Pause" and get_tree().paused, "%s: pausing opens the pause screen" % device)
	var bomb: float = game.falling()[0].fallen
	var seconds: float = game.seconds
	await wait(0.5)
	expect(game.falling()[0].fallen == bomb and game.seconds == seconds and not Sfx._sizzle.playing, "%s: bombs, clock and sizzle all hold still" % device)
	await confirm(device)
	expect(_top() == "" and get_tree().paused, "%s: Resume gives you a moment first" % device)
	await wait(0.4)
	expect(get_tree().paused, "%s: still holding" % device)
	await wait(0.6)
	expect(not get_tree().paused and game.falling()[0].fallen > bomb, "%s: then the bombs move again" % device)


func _leave() -> void:
	await new_game()
	await confirm("keys")
	await wait(2.0)
	menus().notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	expect(_top() == "Pause" and get_tree().paused, "switching away pauses")
	await confirm("keys")
	await wait(0.2)
	menus().notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await wait(1.0)
	expect(_top() == "Pause" and get_tree().paused, "switching away again while it says Ready pauses again")
	menus().get_node("%Quit").pressed.emit()
	await get_tree().physics_frame
	await get_tree().physics_frame
	expect(_top() == "Title" and not get_tree().paused and game.falling().is_empty() and game.bucket.count == 3, "ending the run goes to a clean title")
	menus().notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	expect(_top() == "Title" and not get_tree().paused, "switching away from the title does nothing")


func _walk_with_keys() -> void:
	await new_game()
	await get_tree().process_frame
	await _button(JOY_BUTTON_DPAD_DOWN)
	await _button(JOY_BUTTON_DPAD_RIGHT)
	await _button(JOY_BUTTON_A)
	if _top() != "Settings":  # which of the two is nearer to Play is Godot's choice
		await _button(JOY_BUTTON_B)
		await _button(JOY_BUTTON_DPAD_DOWN)
		await _button(JOY_BUTTON_A)
	expect(_top() == "Settings", "a D-pad walks from Play to Settings (at %s)" % _top())
	await _button(JOY_BUTTON_DPAD_LEFT)
	expect(Save.music == 7, "left turns the music down (to %d)" % Save.music)
	await _button(JOY_BUTTON_B)
	expect(_top() == "Title", "B goes back")
	menus().open("Sign")
	await get_tree().process_frame
	await _key(KEY_ESCAPE)
	expect(_top() == "Title", "Esc leaves the name screen")


## Any finger or palm that lands used to count as a tap. In a menu, only a press on a button does.
func _stray_palm() -> void:
	await new_game()
	await get_tree().process_frame
	await _touch(Vector2(10.0, 600.0) * _scale())
	await _touch(Vector2(350.0, 330.0) * _scale(), 1)
	expect(_top() == "Title", "a palm beside the buttons does nothing")


func _settings() -> void:
	await new_game()
	menus().open("Settings")
	await get_tree().process_frame
	menus().get_node("%Music").value = 3
	menus().get_node("%Effects").value = 0
	menus().go_back()
	Save.load_all()
	expect(Save.music == 3 and Save.effects == 0, "volumes are remembered")
	expect(AudioServer.is_bus_mute(AudioServer.get_bus_index(Sfx.EFFECTS)), "and effects at 0 are silent")


## Lift your thumb during a pause and put it down somewhere else. The bucket stays where it was.
func _new_grip() -> void:
	await new_game()
	await confirm("keys")
	await wait(0.6)
	await _hold(100.0)
	menus().pause()
	await _hold(100.0, false)
	menus().resume()
	await _hold(300.0)
	await wait(1.2)
	var before: float = game.bucket.position.x
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(301.0, 600.0) * _scale()
	await _send(drag)
	await wait(0.3)
	expect(absf(game.bucket.position.x - before) < 3.0, "a thumb that lands somewhere new after a pause doesn't throw the bucket (%.1f)" % (game.bucket.position.x - before))
	await _hold(301.0, false)


func _hold(x: float, down: bool = true) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(x, 600.0) * _scale()
	touch.pressed = down
	await _send(touch)


func _notch() -> void:
	await new_game()
	game.notch = 50.0
	game.arranged.emit()
	expect(menus().top().offset_top == 50.0 and (game.get_node("Hud") as Hud).offset.y == 50.0, "the score and the menus move down with a notch")
