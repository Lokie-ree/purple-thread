extends Check
## Measures the bucket on every input: the same top speed, both ways, and no faster however hard you flick.


## Where the steering thumb is on the glass.
var _thumb := Vector2(180.0, 500.0)


func _ready() -> void:
	for device: String in ["touch", "keys", "dpad", "stick"] as Array[String]:
		for way: int in [1, -1] as Array[int]:
			await _measure(device, way)
	await _small_moves()
	await _second_finger()
	finish("SLIDE")


func _measure(device: String, way: int) -> void:
	await new_game()
	var bucket: Bucket = game.bucket
	bucket.put_at(0.0 if way == 1 else Game.WIDTH)
	bucket.position.x = clampf(bucket.position.x, 36.0, 324.0)
	bucket.put_at(bucket.position.x)
	_push(device, way)
	var fastest: float = 0.0
	var before: float = bucket.position.x
	var steps: int = 0
	while absf(bucket.position.x - (324.0 if way == 1 else 36.0)) > 0.01 and steps < 240:
		await get_tree().physics_frame
		fastest = maxf(fastest, absf(bucket.position.x - before) * Engine.physics_ticks_per_second)
		before = bucket.position.x
		steps += 1
	_push(device, 0)
	var crossing: float = Game.WIDTH / fastest
	expect(absf(crossing - 0.6) < 0.005, "%s %s: crosses a play area in %.3f s at top speed, wall to wall in %.2f s" % [device, "right" if way == 1 else "left", crossing, steps / 120.0])


func _push(device: String, way: int) -> void:
	match device:
		"touch":
			var touch := InputEventScreenTouch.new()
			touch.position = _thumb * _window_scale()
			touch.pressed = way != 0
			Input.parse_input_event(touch)
			if way != 0:
				_drag(way * 2000.0)  # a flick far faster than the bucket
		"keys":
			for side: int in [-1, 1] as Array[int]:
				var key := InputEventKey.new()
				key.physical_keycode = KEY_LEFT if side == -1 else KEY_D
				key.pressed = side == way
				Input.parse_input_event(key)
		"dpad":
			for side: int in [-1, 1] as Array[int]:
				var button := InputEventJoypadButton.new()
				button.button_index = JOY_BUTTON_DPAD_LEFT if side == -1 else JOY_BUTTON_DPAD_RIGHT
				button.pressed = side == way
				Input.parse_input_event(button)
		"stick":
			var stick := InputEventJoypadMotion.new()
			stick.axis = JOY_AXIS_LEFT_X
			stick.axis_value = way
			Input.parse_input_event(stick)
	Input.flush_buffered_events()


func _drag(distance: float) -> void:
	_thumb.x += distance
	var drag := InputEventScreenDrag.new()
	drag.position = _thumb * _window_scale()
	# What Godot's web build can send with two fingers down. Nothing may trust it.
	drag.relative = Vector2(-999.0, 0.0)
	Input.parse_input_event(drag)
	Input.flush_buffered_events()


func _window_scale() -> Vector2:
	return get_viewport().get_screen_transform().get_scale()


func _small_moves() -> void:
	await new_game()
	var bucket: Bucket = game.bucket
	_push("touch", 1)
	await wait(1.0)
	_drag(-10.0)
	await wait(0.1)
	expect(absf(bucket.position.x - 310.0) < 0.5, "touch: after a flick into the wall, 10 back moves 14 at once (at %.1f)" % bucket.position.x)
	_push("touch", 0)
	bucket.put_at(180.0)
	_push("keys", 1)
	await wait(0.06)
	_push("keys", 0)
	await wait(0.1)
	var nudge: float = bucket.position.x - 180.0
	expect(nudge > 2.0 and nudge < 24.0, "keys: a quick tap nudges %.1f, less than the center third (24)" % nudge)
	bucket.put_at(180.0)
	var half := InputEventJoypadMotion.new()
	half.axis = JOY_AXIS_LEFT_X
	half.axis_value = 0.6
	Input.parse_input_event(half)
	Input.flush_buffered_events()
	await wait(0.2)
	var before: float = bucket.position.x
	await wait(0.05)
	expect(absf((bucket.position.x - before) / 0.05 - 300.0) < 60.0, "stick: half a push is about half speed (%.0f of 600)" % ((bucket.position.x - before) / 0.05))
	_push("stick", 0)


## A palm or a second thumb brushes the glass and lifts, while the first thumb keeps steering.
func _second_finger() -> void:
	await new_game()
	_push("touch", 1)
	await wait(1.0)
	game.bucket.put_at(180.0)
	_touch(1, true)
	_drag(10.0)
	await wait(0.1)
	expect(absf(game.bucket.position.x - 194.0) < 0.5, "touch: the first thumb still steers under a resting palm (at %.1f)" % game.bucket.position.x)
	_touch(1, false)
	_drag(10.0)
	await wait(0.1)
	expect(absf(game.bucket.position.x - 208.0) < 0.5, "touch: and after the palm lifts (at %.1f)" % game.bucket.position.x)
	_push("touch", 0)


func _touch(finger: int, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = Vector2(300.0, 600.0)
	touch.pressed = down
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
