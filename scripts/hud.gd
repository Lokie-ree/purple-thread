class_name Hud
extends CanvasLayer
## The few words on screen: your score, and what to press. Real menus come at gate 2.

@export var game: Game
## How much the score swells on a catch, and the seconds it takes to settle.
@export var swell: float = 1.12
@export var settle: float = 0.15

var _tween: Tween

@onready var _score: Label = %Score
@onready var _prompt: Label = %Prompt
@onready var _shade: ColorRect = %Shade


func _ready() -> void:
	game.score_changed.connect(_show_score)
	game.woke.connect(func() -> void: _ask("%s to begin" % _press()))
	game.game_started.connect(func() -> void: _ask(""))
	game.game_lost.connect(_show_loss)
	_score.visible = false
	# The game above this node is ready after it is, so wait until it knows whether it's asleep.
	await game.ready
	_ask("Tap to wake the sound" if game.state == Game.State.ASLEEP else "%s to begin" % _press())


func _press() -> String:
	return "Tap" if DisplayServer.is_touchscreen_available() else "Press Enter or A"


func _ask(words: String) -> void:
	_prompt.text = words
	_shade.visible = false


func _show_score(score: int) -> void:
	_score.visible = true
	_score.text = with_commas(score)
	_score.pivot_offset = _score.size / 2.0
	if _tween != null:
		_tween.kill()
	_score.scale = Vector2.ONE * (swell if score > 0 else 1.0)
	_tween = create_tween()
	_tween.tween_property(_score, "scale", Vector2.ONE, settle)


func _show_loss(score: int) -> void:
	_ask("You scored\n%s\n\n%s to go again" % [with_commas(score), _press()])
	_shade.visible = true
	_score.visible = false


static func with_commas(number: int) -> String:
	var digits: String = str(number)
	var at: int = digits.length() - 3
	while at > 0:
		digits = digits.insert(at, ",")
		at -= 3
	return digits
