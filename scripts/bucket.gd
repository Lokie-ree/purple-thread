class_name Bucket
extends Node2D
## The bucket you slide. Your spare ones ride underneath, so the lives are where you're already looking.

@export_group("Sliding")
## Play areas per second, the same on every input. 1.667 crosses the play area in 0.6 seconds.
@export var top_speed: float = 1.667
## How far the bucket goes for each bit your thumb goes. Above 1, a thumb can cover the screen without stretching.
@export var thumb_gain: float = 1.4
## Seconds for a key or stick to reach top speed, so a quick tap is a small nudge. Letting go stops it at once.
@export var ramp: float = 0.12

@export_group("Shape")
## Width of the mouth. One fifth of the 360 wide play area.
@export var width: float = 72.0
@export var height: float = 26.0
## Share of the mouth that counts as the center.
@export_range(0.1, 1.0, 0.01) var center_share: float = 0.333
## Extra reach past each rim. A bomb is 11 from middle to edge, so if it looks like it touches, it counts.
@export var forgiveness: float = 11.0
@export var spare_gap: float = 7.0
## How big a spare is, next to the bucket on top.
@export_range(0.1, 1.0, 0.05) var spare_width: float = 0.8
@export_range(0.1, 1.0, 0.05) var spare_height: float = 0.55

@export_group("Colors")
@export var body: Color = Color("c9c2b0")
@export var inside: Color = Color("2a2c38")
## The mark under the middle third.
@export var center_mark: Color = Color("ffe9b0")
@export var spare: Color = Color("6d6a66")

## How many are left, this one included.
var count: int = 3:
	set(value):
		count = value
		queue_redraw()
## Set by the game: how wide the play area is.
var field_width: float = 360.0

var _thumb_goal: float = 0.0
var _speed: float = 0.0


func put_at(x: float) -> void:
	position.x = x
	_thumb_goal = x
	_speed = 0.0
	Touch.take_drag()
	reset_physics_interpolation()


func step(delta: float) -> void:
	var top: float = top_speed * field_width
	# The goal stops at the walls, so turning back from one answers at once.
	_thumb_goal = _inside(_thumb_goal + Touch.take_drag() * thumb_gain)
	var push: float = Input.get_axis("slide_left", "slide_right")
	if push == 0.0:
		_speed = 0.0
		position.x = move_toward(position.x, _thumb_goal, top * delta)
		return
	if signf(push) != signf(_speed):
		_speed = 0.0
	_speed = move_toward(_speed, push * top, top * delta / ramp)
	position.x = _inside(position.x + _speed * delta)
	_thumb_goal = position.x


## Would a bomb here go in? Whatever looks like a bucket catches like one, so a late slide into the spares still
## saves it.
func catches(at: Vector2) -> bool:
	var below: float = at.y - position.y
	if below < 0.0 or below > _spare_top(count - 1) - spare_gap:
		return false
	var wide: float = width if below <= height else width * spare_width
	return absf(at.x - position.x) <= wide / 2.0 + forgiveness


## How far under the mouth a spare starts. The first spare is number 0.
func _spare_top(number: int) -> float:
	return height + spare_gap + number * (height * spare_height + spare_gap)


func is_center(x: float) -> bool:
	return absf(x - position.x) <= width * center_share / 2.0


func _inside(x: float) -> float:
	return clampf(x, width / 2.0, field_width - width / 2.0)


func _draw() -> void:
	for i: int in count - 1:
		_draw_bucket(_spare_top(i), width * spare_width, height * spare_height, spare)
	if count > 0:
		_draw_bucket(0.0, width, height, body)
		draw_rect(Rect2(-width / 2.0 + 4.0, 0.0, width - 8.0, 4.0), inside)
		draw_rect(Rect2(-width * center_share / 2.0, height * 0.45, width * center_share, 3.0), center_mark)


func _draw_bucket(top: float, wide: float, tall: float, color: Color) -> void:
	var half: float = wide / 2.0
	draw_colored_polygon([Vector2(-half, top), Vector2(half, top), Vector2(half * 0.82, top + tall), Vector2(-half * 0.82, top + tall)], color)
