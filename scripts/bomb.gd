class_name Bomb
extends Node2D
## One falling bomb. It knows how far along its fall it is, and the game decides what that means.

const RADIUS: float = 11.0
## Purple belongs only to bombs, their threads and their blasts.
const PURPLE := Color("a94dff")
const CORE := Color("e6c9ff")
const SPARK := Color("fff2ff")

@export_group("Thread")
@export var thread_length: float = 46.0
@export var thread_sway: float = 5.0
@export var thread_points: int = 10

## 0 in the bomber's hands, 1 at the mouth of the bucket, more than 1 on the way to the ground.
var fallen: float = 0.0

var _time: float = 0.0


static func draw_ball(canvas: CanvasItem, at: Vector2, strength: float) -> void:
	canvas.draw_circle(at, RADIUS * 1.9, Color(PURPLE, 0.16 * strength), true, -1.0, true)
	canvas.draw_circle(at, RADIUS, Color(PURPLE, strength), true, -1.0, true)
	canvas.draw_circle(at + Vector2(-3.0, -3.0), RADIUS * 0.4, Color(CORE, strength), true, -1.0, true)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# The thread trails behind, and burns down as the bomb falls.
	var length: float = thread_length * lerpf(1.0, 0.35, clampf(fallen, 0.0, 1.0))
	var line := PackedVector2Array()
	for i: int in thread_points:
		var share: float = float(i) / (thread_points - 1)
		var sway: float = sin(_time * 9.0 + share * 5.0) * thread_sway * share
		line.append(Vector2(sway, -RADIUS - length * share))
	draw_polyline(line, PURPLE.lightened(0.25), 2.5, true)
	draw_circle(line[-1], 3.5 + 1.5 * sin(_time * 40.0), SPARK, true, -1.0, true)
	draw_ball(self, Vector2.ZERO, 1.0)
