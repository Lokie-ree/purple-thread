extends Node2D
## Two bars in the corner. The button around them is much bigger than they look.

@export var bar := Vector2(5.0, 18.0)
@export var apart: float = 11.0
@export var color: Color = Color(0.93, 0.91, 0.86, 0.6)


func _draw() -> void:
	for side: float in [-0.5, 0.5] as Array[float]:
		draw_rect(Rect2(Vector2(side * apart, 0.0) - bar / 2.0, bar), color)
