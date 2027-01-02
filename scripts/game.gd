class_name Game
extends Node2D
## The referee. It moves everything in a fixed order, decides what's a catch and what's a miss, keeps the score,
## and sends signals. It never makes a sound or a spark itself: scripts/feel.gd listens for that.
##
## A signal is like a React callback prop, except the one sending it never needs to know who is listening.

signal wave_started(wave: int)
signal wave_cleared(wave: int)
## The next wave opens a new lap.
signal lap_started(lap: int)
## streak is how many center catches in a row, this one included. 0 means it was an edge catch.
signal caught(at: Vector2, streak: int, points: int)
## A bomb reached the ground. Every other bomb on screen goes off next, one bomb_blew each.
signal chain_started(at: Vector2)
signal bomb_blew(at: Vector2)
signal bucket_lost(left: int)
signal bucket_earned(left: int)
signal woke
signal game_started
## is_best says whether this run is now the one the device remembers.
signal game_lost(score: int, is_best: bool)
## You just went past your old best, with bombs still falling.
signal best_passed
## Back to the title, with no run going.
signal left
signal score_changed(score: int)
## The screen changed size, and everything is in its new place.
signal arranged

enum State {
	ASLEEP,  ## Waiting for the first tap, which only wakes the sound.
	READY,  ## The title screen. You can already slide.
	PLAYING,  ## Bombs are falling.
	CHAIN,  ## You missed, and everything is going off.
	BREATH,  ## A short rest before the next wave.
	OVER,  ## No buckets left.
}

const BOMB: PackedScene = preload("res://scenes/bomb.tscn")
const WIDTH: float = 360.0

@export var climb: Climb

@export_group("Places")
## How far down the bomber rolls. Under a notch, he and the score move down by the height of it.
@export var bomber_down: float = 128.0
## Where a bomb leaves his hands, measured from him.
@export var drop_below: float = 27.0
## How far the bucket's mouth is from the bottom of the screen. Leaves room for a thumb.
@export var mouth_up: float = 150.0
## How far under the mouth the ground is.
@export var ground_below: float = 84.0

@export_group("Buckets")
@export var buckets_at_start: int = 3
## Points that earn the first bucket back. Each one after that costs this much more than the last.
@export var bucket_cost: int = 5000

@export_group("Scoring")
## An edge catch is worth this times the wave's number.
@export var catch_points: int = 10
## Center catches in a row that raise the multiplier by one.
@export var streak_step: int = 5
@export var highest_multiplier: int = 4

@export_group("Timing (seconds)")
## Rest before each wave.
@export var breath: float = 0.9
## Before the first wave of a game. Short, because nothing slow stands between losing and trying again.
@export var first_breath: float = 0.35
## Between two bombs in a chain. A long chain hurries up, so it never takes longer than longest_chain.
@export var chain_gap: float = 0.08
@export var longest_chain: float = 0.5
## Still moment after the last one goes off.
@export var chain_rest: float = 0.45
## How many levels a miss sends you back, so the next one starts gently. Never out of the lap you're in.
@export var ease_back: int = 2

var state: State = State.READY
var score: int = 0
## Counts up forever. climb turns it into a lap and a climb.
var wave: int = 1
## The furthest wave of this run. A miss sends you back, but not this.
var top_wave: int = 1
## How long this run has lasted, in seconds.
var seconds: float = 0.0
var streak: int = 0
## How much of the top of the screen is under a notch.
var notch: float = 0.0
## The dice behind the bomber's path. Give it a seed to play the same game twice.
var dice := RandomNumberGenerator.new()

var _timer: float = 0.0
var _to_drop: int = 0
var _drop_in: float = 0.0
var _next_bucket_at: int = 0
var _buckets_earned: int = 0
var _chain_wait: float = 0.0
## The best to beat in this run. 0 once you have, or when there wasn't one.
var _to_beat: int = 0

@onready var field: Node2D = %Field
@onready var bucket: Bucket = %Bucket
@onready var bomber: Bomber = %Bomber
@onready var _bombs: Node2D = %Bombs


func _ready() -> void:
	dice.randomize()
	bomber.dice = dice
	bomber.field_width = WIDTH
	bucket.field_width = WIDTH
	get_viewport().size_changed.connect(_arrange)
	_arrange()
	bucket.put_at(WIDTH / 2.0)
	bomber.put_at(WIDTH / 2.0)
	bucket.count = buckets_at_start
	if DisplayServer.is_touchscreen_available():
		state = State.ASLEEP


## The play area is always 360 wide, in the middle, and as tall as the screen.
func _arrange() -> void:
	var view: Vector2 = get_viewport_rect().size
	notch = Page.top_share() * view.y
	field.position = Vector2((view.x - WIDTH) / 2.0, 0.0)
	bomber.position.y = bomber_y()
	bucket.position.y = mouth_y()
	for node: Node2D in [field, bomber, bucket]:
		node.reset_physics_interpolation()
	Page.say_where_bomb_is(((bomber_y() + drop_below) / view.y - 0.5) * 100.0)
	arranged.emit()


func bomber_y() -> float:
	return bomber_down + notch


func mouth_y() -> float:
	return get_viewport_rect().size.y - mouth_up


func _physics_process(delta: float) -> void:
	if state == State.ASLEEP:
		Touch.take_drag()  # a slide before the first tap isn't saved up
		if Input.is_action_just_pressed("confirm"):
			state = State.READY
			woke.emit()
		return
	bucket.step(delta)
	if is_running():
		seconds += delta
	match state:
		State.PLAYING:
			_play(delta)
		State.CHAIN:
			_blow_up(delta)
		State.BREATH:
			_timer -= delta
			if _timer <= 0.0:
				_start_wave()


## True from the first wave to the last loss. Only then is there anything to pause.
func is_running() -> bool:
	return state in [State.PLAYING, State.CHAIN, State.BREATH]


## The menus call this for Play and Play again.
func start() -> void:
	_clear()
	score = 0
	wave = 1
	top_wave = 1
	seconds = 0.0
	streak = 0
	_to_beat = Save.best_score
	_buckets_earned = 0
	_next_bucket_at = bucket_cost
	score_changed.emit(score)
	game_started.emit()
	_rest(first_breath)


## Back to the title. A run you leave early still counts if it's your best.
func leave() -> void:
	if is_running():
		Save.keep_best(score, top_wave, int(seconds))
	_clear()
	state = State.READY
	left.emit()


func _clear() -> void:
	for bomb: Bomb in falling():
		bomb.queue_free()
	bucket.count = buckets_at_start
	bomber.holding = true


func _rest(how_long: float) -> void:
	state = State.BREATH
	_timer = how_long


func _start_wave() -> void:
	state = State.PLAYING
	_to_drop = climb.bombs(wave)
	_drop_in = 0.0
	top_wave = maxi(top_wave, wave)
	wave_started.emit(wave)


func _play(delta: float) -> void:
	if _to_drop > 0:
		bomber.step(delta, climb.bomber_speed(wave))
		_drop_in -= delta
		if _drop_in <= 0.0:
			_drop_in += climb.gap(wave)
			_drop()
	# The oldest bomb is the lowest, because they all fall at the same speed.
	for bomb: Bomb in falling():
		bomb.fallen += delta / climb.fall_time(wave)
		_place(bomb)
		var below: float = bomb.position.y - mouth_y()
		if bucket.catches(bomb.position):
			_catch(bomb)
		elif below >= ground_below:
			_miss(bomb)
			return
	if _to_drop == 0 and falling().is_empty():
		wave_cleared.emit(wave)
		wave += 1
		bomber.holding = true
		if climb.level_of(wave) == 1:
			lap_started.emit(climb.lap_of(wave))
		_rest(breath)


## Every bomb in the air, lowest first.
func falling() -> Array[Bomb]:
	var list: Array[Bomb] = []
	for node: Node in _bombs.get_children():
		if not node.is_queued_for_deletion():
			list.append(node as Bomb)
	return list


## 0 when nothing is falling, 1 when a bomb is at the mouth of the bucket.
func danger() -> float:
	var list: Array[Bomb] = falling()
	return 0.0 if list.is_empty() else clampf(list[0].fallen, 0.0, 1.0)


func _drop() -> void:
	_to_drop -= 1
	bomber.holding = _to_drop > 0
	var bomb := BOMB.instantiate() as Bomb
	_bombs.add_child(bomb)
	bomb.position.x = bomber.position.x
	_place(bomb)
	bomb.reset_physics_interpolation()


func _place(bomb: Bomb) -> void:
	bomb.position.y = lerpf(bomber_y() + drop_below, mouth_y(), bomb.fallen)


## Points for the next catch, before counting the catch itself.
func multiplier() -> int:
	@warning_ignore("integer_division")
	return mini(1 + streak / streak_step, highest_multiplier)


func _catch(bomb: Bomb) -> void:
	streak = streak + 1 if bucket.is_center(bomb.position.x) else 0
	var points: int = catch_points * wave * multiplier()
	bomb.queue_free()
	score += points
	score_changed.emit(score)
	caught.emit(bomb.position, streak, points)
	if _to_beat > 0 and score > _to_beat:
		_to_beat = 0
		best_passed.emit()
	if score >= _next_bucket_at:
		_buckets_earned += 1
		_next_bucket_at += bucket_cost * (_buckets_earned + 1)
		if bucket.count < buckets_at_start:
			bucket.count += 1
			bucket_earned.emit(bucket.count)


func _miss(bomb: Bomb) -> void:
	state = State.CHAIN
	streak = 0
	bomber.holding = false
	chain_started.emit(bomb.position)
	_chain_wait = minf(chain_gap, longest_chain / falling().size())
	_timer = 0.0


## Sets the bombs off one at a time, lowest first, then takes the bucket.
func _blow_up(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	var left: Array[Bomb] = falling()
	if not left.is_empty():
		bomb_blew.emit(left[0].position)
		left[0].queue_free()
		_timer = _chain_wait if left.size() > 1 else chain_rest
		return
	bucket.count -= 1
	bucket_lost.emit(bucket.count)
	if bucket.count == 0:
		state = State.OVER
		game_lost.emit(score, Save.keep_best(score, top_wave, int(seconds)))
		return
	wave = climb.after_miss(wave, ease_back)
	bomber.holding = true
	_rest(breath)
