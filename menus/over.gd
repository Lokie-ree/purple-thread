extends Screen
## The end screen: what you scored, who is just above you, and a big button to go again.

## Rows of the board to show around you.
@export var rows_shown: int = 3
## Buttons don't answer this soon after losing (seconds), so a stray tap can't skip the score.
@export var guard: float = 0.35

var _score: int = 0
var _is_best: bool = false
## Seconds left before buttons answer.
var _guard_left: float = 0.0


func _ready() -> void:
	%Again.pressed.connect(func() -> void: _if_ready(play.emit))
	%OverBoard.pressed.connect(func() -> void: _if_ready(go.emit.bind("Standings" if Save.joined else "Sign")))
	%ToTitle.pressed.connect(func() -> void: _if_ready(quit.emit))
	Board.changed.connect(func() -> void: if visible: _fill_board())
	# The screen hears about the loss before menus.gd opens it.
	(get_parent() as Menus).game.game_lost.connect(_on_lost)


func _on_lost(score: int, is_best: bool) -> void:
	_score = score
	_is_best = is_best
	_guard_left = guard


func _process(delta: float) -> void:
	_guard_left -= delta


func _if_ready(action: Callable) -> void:
	if _guard_left <= 0.0:
		action.call()


func opened() -> void:
	%Score.text = Words.with_commas(_score)
	%Run.text = "%s, %s" % [Words.level(game.top_wave), Words.clock(int(game.seconds))]
	%OverBest.text = "New best" if _is_best else "Best  %s" % Words.with_commas(Save.best_score)
	Board.watch(true)
	_fill_board()


func closed() -> void:
	Board.watch(false)


func step_back() -> bool:
	return _guard_left > 0.0


func _fill_board() -> void:
	for row: Node in %Near.get_children():
		row.queue_free()
	%OverBoard.text = "Leaderboard" if Save.joined else "Join the board"
	%Gap.text = ""
	if not Save.joined:
		return
	if not Board.online:
		%Gap.text = "No connection.\nYour best is safe on this device."
		return
	var place: int = Board.my_place()
	if place < 0:
		return
	var from: int = clampi(place - rows_shown + 2, 0, maxi(Board.players.size() - rows_shown, 0))
	from = mini(from, place)
	for i: int in range(from, mini(from + rows_shown, Board.players.size())):
		%Near.add_child(BoardRow.make(i + 1, Board.players[i], i == place))
	var rival: Dictionary = Board.above(Save.best_score)
	if not rival.is_empty():
		%Gap.text = "%s is %s ahead of your best" % [rival.name, Words.with_commas(int(rival.score) - Save.best_score)]
	elif Board.players.size() > 1 and place == 0:
		%Gap.text = "You lead %s" % Save.group
