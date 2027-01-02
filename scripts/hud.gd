class_name Hud
extends CanvasLayer
## What you see while you play: your score, the level, big news, and the pause corner. The menus are in menus/.

@export var game: Game
## How much the score swells on a catch, and the seconds it takes to settle.
@export var swell: float = 1.12
@export var settle: float = 0.15
## Seconds big news stays up, and how long it takes to fade.
@export var news_time: float = 0.7
@export var news_fade: float = 0.5
## How far the middle of the pause button is from the top right corner.
@export var corner := Vector2(34.0, 36.0)

var _tween: Tween
var _news_tween: Tween

@onready var _score: Label = %Score
@onready var _level: Label = %Level
@onready var _news: Label = %News
@onready var _pause: TouchScreenButton = %PauseSpot


func _ready() -> void:
	game.score_changed.connect(_show_score)
	game.wave_started.connect(func(wave: int) -> void: _level.text = Words.level(wave))
	game.lap_started.connect(func(lap: int) -> void: _tell("Lap %d" % lap))
	game.best_passed.connect(func() -> void: _tell("New best"))
	game.game_started.connect(_on_started)
	game.game_lost.connect(func(_points: int, _is_best: bool) -> void: _show_all(false))
	game.left.connect(_show_all.bind(false))
	get_viewport().size_changed.connect(_fit)
	await game.ready
	_fit()


func _fit() -> void:
	offset.y = game.notch
	# In the corner of the play area, so on a wide screen it stays near the game.
	_pause.position = Vector2(game.field.position.x + Game.WIDTH - corner.x, corner.y)


func _on_started() -> void:
	_level.text = Words.level(1)
	_news.modulate.a = 0.0
	_show_all(true)


func _show_all(on: bool) -> void:
	_score.visible = on
	_level.visible = on
	_pause.visible = on
	if not on:
		_news.modulate.a = 0.0


func _tell(words: String) -> void:
	_news.text = words
	_news.modulate.a = 1.0
	if _news_tween != null:
		_news_tween.kill()
	_news_tween = create_tween()
	_news_tween.tween_property(_news, "modulate:a", 0.0, news_fade).set_delay(news_time)


func _show_score(score: int) -> void:
	_score.text = Words.with_commas(score)
	_score.pivot_offset = _score.size / 2.0
	if _tween != null:
		_tween.kill()
	_score.scale = Vector2.ONE * (swell if score > 0 else 1.0)
	_tween = create_tween()
	_tween.tween_property(_score, "scale", Vector2.ONE, settle)
