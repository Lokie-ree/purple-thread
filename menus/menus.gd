class_name Menus
extends CanvasLayer
## Shows one menu screen at a time, and remembers the way back, like a small router.
##
## Pausing is one line in Godot: get_tree().paused = true. Every node stops, except the ones whose Process Mode says
## Always. This node says so, and the screens inside it inherit that, so menus still work while the game holds still.

@export var game: Game
## After you resume, the seconds before bombs move again, so your thumb can get back to the glass.
@export var ready_time: float = 0.8

## The screens open now. The last one is on top, and the others are the way back.
var _stack: Array[Screen] = []
var _ready_in: float = 0.0

@onready var _shade: ColorRect = %Shade
@onready var _get_ready: Label = %GetReady


func _ready() -> void:
	for screen: Screen in _screens():
		screen.game = game
		screen.visible = false
		screen.play.connect(_play)
		screen.resume.connect(resume)
		screen.quit.connect(_quit)
		screen.back.connect(go_back)
		screen.go.connect(open)
	for button: Node in find_children("*", "BaseButton", true, false):
		(button as BaseButton).pressed.connect(func() -> void: Sfx.play("press"))
	game.arranged.connect(_fit)
	game.woke.connect(func() -> void: _only("Title"))
	game.game_lost.connect(_on_lost)
	Page.when_hidden(_on_leave)
	# The game above this node is ready after it is, so wait until it knows whether it's asleep.
	await game.ready
	_fit()
	_only("Title")


func _screens() -> Array[Screen]:
	var list: Array[Screen] = []
	for child: Node in get_children():
		if child is Screen:
			list.append(child as Screen)
	return list


## Keeps every screen clear of a notch.
func _fit() -> void:
	for screen: Screen in _screens():
		screen.offset_top = game.notch


## The screen on top, or null while you play.
func top() -> Screen:
	return null if _stack.is_empty() else _stack[-1]


## Opens a screen over the one that's up. Going back returns to it. A screen that's already open comes back instead,
## so you can't walk in circles.
func open(screen_name: String) -> void:
	var screen := get_node(screen_name) as Screen
	if not _stack.is_empty():
		_stack[-1].closed()
	# Signing up leads to the board, and a board that doesn't know you leads to signing up. Neither is a place to go
	# back to from the other.
	if top() is SignScreen or (top() != null and top().name == "Standings" and screen is SignScreen):
		_stack.pop_back()
	var at: int = _stack.find(screen)
	if at >= 0:
		_stack.resize(at)
	_stack.append(screen)
	_show_top()


func go_back() -> void:
	if _stack.size() < 2:
		return
	_stack.pop_back().closed()
	_show_top()


func _only(screen_name: String) -> void:
	_close_all()
	open(screen_name)


func _close_all() -> void:
	if not _stack.is_empty():
		_stack[-1].closed()
	_stack.clear()
	_show_top()


func _show_top() -> void:
	for screen: Screen in _screens():
		screen.visible = screen == top()
	_shade.visible = top() != null and top().name != "Title"
	if top() == null:
		return
	top().opened()
	if top().first != null:
		# The outline only helps people using keys or a controller.
		top().first.grab_focus(DisplayServer.is_touchscreen_available())


func _play() -> void:
	_close_all()
	game.start()


func _on_lost(_score: int, _is_best: bool) -> void:
	_only("Over")


func _quit() -> void:
	get_tree().paused = false
	game.leave()
	Board.sync()
	_only("Title")


func pause() -> void:
	if not game.is_running():
		return
	_ready_in = 0.0
	_get_ready.visible = false
	if top() != null:
		return
	get_tree().paused = true
	Sfx.hush()
	open("Pause")


func resume() -> void:
	_close_all()
	_get_ready.visible = true
	_ready_in = ready_time


func _process(delta: float) -> void:
	if _ready_in <= 0.0:
		return
	_ready_in -= delta
	if _ready_in <= 0.0:
		_get_ready.visible = false
		Touch.take_drag()  # a slide while it held still isn't saved up
		get_tree().paused = false


## Locking the phone or switching away freezes the run, and the sound with it.
func _on_leave() -> void:
	Sfx.hush()
	pause()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT) and is_node_ready():
		_on_leave()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and top() == null:
		pause()
		get_viewport().set_input_as_handled()
	elif (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")) and top() != null:
		if top().step_back():
			pass
		elif top().name == "Pause":
			resume()
		elif top().name == "Over":
			_quit()
		else:
			go_back()
		get_viewport().set_input_as_handled()
