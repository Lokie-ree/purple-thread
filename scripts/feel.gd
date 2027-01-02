class_name Feel
extends Node2D
## Everything you see and hear when something happens. It listens to the game's signals and never changes the
## game, so you can turn any of this up or down without touching a rule.

@export var game: Game

@export_group("Sparks")
@export var center_sparks: int = 12
@export var edge_sparks: int = 4
@export var blast_sparks: int = 22
@export var spark_speed: float = 230.0
@export var spark_life: float = 0.45
@export var spark_fall: float = 500.0

@export_group("Rings")
@export var center_ring: float = 40.0
@export var blast_ring: float = 95.0
@export var ring_life: float = 0.35
## Rings when you pass your best.
@export var best_rings: int = 3

@export_group("Shake")
## How far the screen jumps, and how fast that dies down (per second).
@export var blast_shake: float = 7.0
@export var shake_fade: float = 22.0
@export var most_shake: float = 14.0

@export_group("Streak number")
@export var number_size: int = 20
@export var number_color: Color = Color("ffe9b0")
@export var earned_color: Color = Color("ffe9b0")

@export_group("Beat")
## Seconds between heartbeats on the first wave and at full pace. It tightens as the waves speed up.
@export var slow_beat: float = 0.62
@export var fast_beat: float = 0.3

var _sparks: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _shake: float = 0.0
var _multiplier: int = 1


func _ready() -> void:
	game.caught.connect(_on_caught)
	game.chain_started.connect(_on_chain_started)
	game.bomb_blew.connect(_on_bomb_blew)
	game.wave_started.connect(_on_wave_started)
	game.wave_cleared.connect(_on_wave_cleared)
	game.bucket_lost.connect(func(left: int) -> void: if left > 0: Sfx.play("bucket_lost"))
	game.bucket_earned.connect(_on_bucket_earned)
	game.game_lost.connect(func(_score: int, _is_best: bool) -> void: Sfx.play("lost"))
	game.best_passed.connect(_on_best_passed)
	game.lap_started.connect(func(_lap: int) -> void: Sfx.play("lap"))
	game.left.connect(_on_left)
	game.game_started.connect(func() -> void: Sfx.play("begin"))
	game.woke.connect(func() -> void: Sfx.play("begin"))


func _on_caught(at: Vector2, streak: int, _points: int) -> void:
	if streak > 0:
		Sfx.play_center(streak)
		_burst(at, center_sparks, 1.0)
		_ring(at, center_ring, Bomb.CORE)
	else:
		Sfx.play("edge")
		_burst(at, edge_sparks, 0.6)
	if game.multiplier() > _multiplier:
		Sfx.play("step_up")
	_multiplier = game.multiplier()


func _on_chain_started(_at: Vector2) -> void:
	_multiplier = 1
	Sfx.beat(0.0)


func _on_bomb_blew(at: Vector2) -> void:
	Sfx.play("blast")
	_burst(at, blast_sparks, 1.5)
	_ring(at, blast_ring, Bomb.PURPLE)
	_shake = minf(_shake + blast_shake, most_shake)


func _on_wave_started(wave: int) -> void:
	var climb: Climb = game.climb
	var pace: float = inverse_lerp(climb.first_rate, climb.last_rate, 1.0 / climb.gap(wave))
	Sfx.beat(lerpf(slow_beat, fast_beat, pace))


func _on_wave_cleared(_wave: int) -> void:
	Sfx.beat(0.0)
	Sfx.play("cleared")


func _on_bucket_earned(_left: int) -> void:
	Sfx.play("bucket_back")
	_ring(game.bucket.position, blast_ring, earned_color)


func _on_best_passed() -> void:
	Sfx.play("new_best")
	for i: int in best_rings:
		_ring(game.bucket.position, blast_ring * (1.0 + 0.5 * i), earned_color)


## A run that ends early leaves its streak and its beat behind.
func _on_left() -> void:
	_multiplier = 1
	Sfx.beat(0.0)


func _process(delta: float) -> void:
	Sfx.sizzle(game.danger())
	_shake = maxf(_shake - shake_fade * delta, 0.0)
	# Moves the whole world but not the score, which sits on its own CanvasLayer.
	get_viewport().canvas_transform = Transform2D(0.0, Vector2.from_angle(randf() * TAU) * _shake)
	for spark: Dictionary in _sparks:
		spark.life -= delta / spark_life
		spark.speed += Vector2.DOWN * spark_fall * delta
		spark.at += spark.speed * delta
	for ring: Dictionary in _rings:
		ring.life -= delta / ring_life
	_sparks = _sparks.filter(_is_alive)
	_rings = _rings.filter(_is_alive)
	queue_redraw()


func _is_alive(thing: Dictionary) -> bool:
	return thing.life > 0.0


func _burst(at: Vector2, count: int, strength: float) -> void:
	for i: int in count:
		var speed: Vector2 = Vector2.from_angle(randf() * TAU) * spark_speed * strength * randf_range(0.3, 1.0)
		_sparks.append({"at": at, "speed": speed, "life": randf_range(0.6, 1.0)})


func _ring(at: Vector2, size: float, color: Color) -> void:
	_rings.append({"at": at, "size": size, "color": color, "life": 1.0})


func _draw() -> void:
	for ring: Dictionary in _rings:
		var life: float = ring.life
		draw_arc(ring.at, ring.size * (1.0 - life * life), 0.0, TAU, 40, Color(ring.color, life), 3.0, true)
	for spark: Dictionary in _sparks:
		var life: float = spark.life
		draw_circle(spark.at, 1.0 + 2.5 * life, Color(Bomb.PURPLE.lerp(Bomb.CORE, life), life))
	if _multiplier > 1:
		var words: String = "x%d" % _multiplier
		var at: Vector2 = game.bucket.position
		draw_string(ThemeDB.fallback_font, at + Vector2(-40.0, -44.0), words, HORIZONTAL_ALIGNMENT_CENTER, 80.0, number_size, number_color)
