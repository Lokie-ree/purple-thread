class_name Check
extends Node
## What every check shares: a real copy of the game, and a running count of what's wrong.

const MAIN: PackedScene = preload("res://scenes/main.tscn")

var wrong: int = 0
var game: Game


func new_game(seed_number: int = 1) -> void:
	if game != null:
		game.queue_free()
		await get_tree().physics_frame
	game = MAIN.instantiate() as Game
	add_child(game)
	game.dice.seed = seed_number
	game.state = Game.State.READY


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


## Presses confirm the way this device does.
func confirm(device: String) -> void:
	var events: Array[InputEvent] = []
	for down: bool in [true, false] as Array[bool]:
		match device:
			"touch":
				var touch := InputEventScreenTouch.new()
				touch.position = Vector2(180.0, 500.0)
				touch.pressed = down
				events.append(touch)
			"keys":
				var key := InputEventKey.new()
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
