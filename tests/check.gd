class_name Check
extends Node
## What every check shares: a real copy of the game, and a running count of what's wrong.

const MAIN: PackedScene = preload("res://scenes/main.tscn")

var wrong: int = 0
var game: Game


func _enter_tree() -> void:
	# A real best on this computer stays out of it, and every check starts as a new player.
	Save.path = "user://check.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.load_all()
	# And no check ever reaches the real board.
	ProjectSettings.set_setting(Board.ADDRESS, "")


func new_game(seed_number: int = 1) -> void:
	if game != null:
		game.queue_free()
		await get_tree().physics_frame
	game = MAIN.instantiate() as Game
	add_child(game)
	game.dice.seed = seed_number
	if game.state == Game.State.ASLEEP:
		game.state = Game.State.READY
		game.woke.emit()
	# The title comes up a moment after the game does.
	while menus().top() == null:
		await get_tree().process_frame
	await get_tree().process_frame


func expect(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  WRONG ", what)
	if not ok:
		wrong += 1


func finish(title: String) -> void:
	print("%s CHECK %s" % [title, "PASSED" if wrong == 0 else "FAILED"])
	get_tree().quit(mini(wrong, 1))


func wait(seconds: float) -> void:
	for i: int in ceili(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


## The game's menus.
func menus() -> Menus:
	return game.get_node("Menus")


## Where on the glass a button is, in window pixels, which is how touches arrive.
func middle_of(control: Control) -> Vector2:
	return control.get_global_rect().get_center() * get_viewport().get_screen_transform().get_scale()


## Presses the main button the way this device does: a finger on it, or Space or A while it has the focus.
func confirm(device: String) -> void:
	var events: Array[InputEvent] = []
	for down: bool in [true, false] as Array[bool]:
		match device:
			"touch":
				var touch := InputEventScreenTouch.new()
				var on_top: Screen = menus().top()
				touch.position = Vector2(180.0, 500.0) * get_viewport().get_screen_transform().get_scale() if on_top == null else middle_of(on_top.first)
				touch.pressed = down
				events.append(touch)
			"keys":
				var key := InputEventKey.new()
				key.keycode = KEY_SPACE
				key.physical_keycode = KEY_SPACE
				key.pressed = down
				events.append(key)
			"stick":
				var button := InputEventJoypadButton.new()
				button.button_index = JOY_BUTTON_A
				button.pressed = down
				events.append(button)
	for event: InputEvent in events:
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().physics_frame
