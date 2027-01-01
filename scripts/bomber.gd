class_name Bomber
extends Node2D
## The man on the barrel. He rolls along the top, turning when he feels like it, and the game drops a bomb from
## wherever he is.

@export_group("Rolling")
## How far he rolls before he thinks about turning, in play areas.
@export var shortest_roll: float = 0.15
@export var longest_roll: float = 0.65
## How often he turns around instead of carrying on.
@export_range(0.0, 1.0, 0.05) var turn_chance: float = 0.7
## He stays this far from the walls, so the middle of the bucket can reach every bomb.
@export var wall_room: float = 36.0

@export_group("Shape")
@export var barrel_radius: float = 17.0
@export var coat: Color = Color("b5532a")
@export var skin: Color = Color("d9a27c")
@export var mustache: Color = Color("3b2a22")
@export var barrel: Color = Color("6b4a32")
@export var band: Color = Color("a08a6a")

var field_width: float = 360.0
## The game's dice, so a check can play the same wave twice.
var dice: RandomNumberGenerator
## True while he has a bomb ready in his hands.
var holding: bool = true:
	set(value):
		holding = value
		queue_redraw()

var _goal: float = -1.0
var _facing: float = 1.0
var _turned: float = 0.0


func put_at(x: float) -> void:
	position.x = x
	_goal = x
	reset_physics_interpolation()


## speed is in play areas per second.
func step(delta: float, speed: float) -> void:
	if is_equal_approx(position.x, _goal):
		_pick_goal()
	var before: float = position.x
	position.x = move_toward(position.x, _goal, speed * field_width * delta)
	_turned += (position.x - before) / barrel_radius
	queue_redraw()


func _pick_goal() -> void:
	if dice.randf() < turn_chance:
		_facing = -_facing
	var far: float = dice.randf_range(shortest_roll, longest_roll) * field_width
	var left: float = wall_room
	var right: float = field_width - wall_room
	# Turn back if the wall is too close to be worth rolling to.
	var room: float = (right - position.x) if _facing > 0.0 else (position.x - left)
	if room < shortest_roll * field_width:
		_facing = -_facing
	_goal = clampf(position.x + _facing * far, left, right)


func _draw() -> void:
	# The barrel, seen from its end, so the rolling shows. Its center is this node's origin.
	draw_circle(Vector2.ZERO, barrel_radius, barrel, true, -1.0, true)
	draw_arc(Vector2.ZERO, barrel_radius - 1.5, 0.0, TAU, 32, band, 3.0, true)
	for i: int in 3:
		var spoke := Vector2.from_angle(_turned + i * PI / 3.0) * (barrel_radius - 4.0)
		draw_line(-spoke, spoke, band, 2.0, true)
	# Him, balanced on top and leaning the way he rolls.
	var lean: float = _facing * 3.0
	draw_circle(Vector2(lean * 0.4, -barrel_radius - 13.0), 16.0, coat, true, -1.0, true)
	draw_circle(Vector2(lean, -barrel_radius - 32.0), 10.0, skin, true, -1.0, true)
	draw_line(Vector2(lean - 9.0, -barrel_radius - 28.0), Vector2(lean + 9.0, -barrel_radius - 28.0), mustache, 4.0, true)
	draw_line(Vector2(lean - 7.0, -barrel_radius - 36.0), Vector2(lean - 2.0, -barrel_radius - 34.0), mustache, 2.0, true)
	draw_line(Vector2(lean + 7.0, -barrel_radius - 36.0), Vector2(lean + 2.0, -barrel_radius - 34.0), mustache, 2.0, true)
	if holding:
		Bomb.draw_ball(self, Vector2(0.0, barrel_radius + 10.0), 1.0)
