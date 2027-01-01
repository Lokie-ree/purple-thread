class_name Robot
extends Node
## A scripted player. It sends real touch, key or stick events, the same ones your hands would, so a check covers
## the whole way in. It goes just before the game each step.

var game: Game
## "touch", "keys" or "stick".
var device: String = "touch"
## How many seconds behind it sees things. People are about 0.2.
var delay: float = 0.0
## How far off its aim can be, as a share of the bucket.
var wobble: float = 0.0
## Its hand speed on touch, as a share of the bucket's top speed.
var hand: float = 1.0
## How close is close enough, before it lets go of a key.
var close_enough: float = 2.0
var dice := RandomNumberGenerator.new()

var _seen: Array[float] = []
var _aims: Dictionary[int, float] = {}
var _key: int = 0
## Where its thumb is on the glass.
var _thumb := Vector2(180.0, 500.0)


func _ready() -> void:
	process_physics_priority = -10
	dice.seed = 7
	if device == "touch":
		_finger(true)


func _physics_process(delta: float) -> void:
	_seen.append(_goal())
	var late: int = int(delay / delta)
	if _seen.size() <= late:
		return
	var goal: float = _seen[_seen.size() - 1 - late]
	if _seen.size() > 600:
		_seen = _seen.slice(-200)
	var away: float = goal - game.bucket.position.x
	match device:
		"touch":
			var most: float = game.bucket.top_speed * Game.WIDTH * delta * hand
			_drag(clampf(away, -most, most) / game.bucket.thumb_gain)
		"keys":
			_press(0 if absf(away) < close_enough else (1 if away > 0.0 else -1))
		"stick":
			_tilt(clampf(away / 25.0, -1.0, 1.0))
	Input.flush_buffered_events()


## Under the lowest bomb that can still be caught.
func _goal() -> float:
	for bomb: Bomb in game.falling():
		if bomb.position.y < game.mouth_y() + game.bucket.height:
			var id: int = bomb.get_instance_id()
			if not _aims.has(id):
				_aims[id] = dice.randfn(0.0, wobble) * game.bucket.width
			return bomb.position.x + _aims[id]
	return game.bucket.position.x if _seen.is_empty() else _seen[-1]


## Hands off for good, so no key stays down for the next game.
func let_go() -> void:
	set_physics_process(false)
	match device:
		"touch": _finger(false)
		"keys": _press(0)
		"stick": _tilt(0.0)
	Input.flush_buffered_events()


func _finger(down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = down
	event.position = _thumb * _window_scale()
	Input.parse_input_event(event)


func _drag(distance: float) -> void:
	_thumb.x += distance
	var event := InputEventScreenDrag.new()
	event.position = _thumb * _window_scale()
	Input.parse_input_event(event)


## Events arrive in window pixels, and Godot turns them into game units on the way in.
func _window_scale() -> Vector2:
	return get_viewport().get_screen_transform().get_scale()


func _press(way: int) -> void:
	if way == _key:
		return
	for side: int in [-1, 1] as Array[int]:
		if side != way and side != _key:
			continue
		var event := InputEventKey.new()
		event.physical_keycode = KEY_A if side == -1 else KEY_RIGHT
		event.pressed = side == way
		Input.parse_input_event(event)
	_key = way


func _tilt(amount: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	# Past the deadzone, a small push is a slow slide.
	event.axis_value = 0.0 if absf(amount) < 0.04 else signf(amount) * lerpf(0.2, 1.0, absf(amount))
	Input.parse_input_event(event)
