class_name Backdrop
extends Node2D
## The dark behind everything. It reaches past the screen's edges, so a shake never shows a gap, and on a wide
## screen it fills the space on both sides of the play area.

@export var game: Game
@export var far: Color = Color("080a12")
@export var near: Color = Color("10131f")
@export var ground: Color = Color("1a1e2b")
@export var edge: Color = Color(1.0, 1.0, 1.0, 0.05)
@export var overlap: float = 40.0


func _ready() -> void:
	get_viewport().size_changed.connect(queue_redraw)


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(-Vector2.ONE * overlap, view + Vector2.ONE * overlap * 2.0), far)
	var left: float = (view.x - Game.WIDTH) / 2.0
	draw_rect(Rect2(left, -overlap, Game.WIDTH, view.y + overlap * 2.0), near)
	var ground_y: float = view.y - game.mouth_up + game.ground_below
	draw_rect(Rect2(-overlap, ground_y, view.x + overlap * 2.0, view.y - ground_y + overlap), ground)
	if left > 0.0:
		draw_line(Vector2(left, -overlap), Vector2(left, ground_y), edge, 1.0)
		draw_line(Vector2(left + Game.WIDTH, -overlap), Vector2(left + Game.WIDTH, ground_y), edge, 1.0)
