class_name SignScreen
extends Screen
## Typing your group and your nickname, one letter at a time.
##
## It has its own letters instead of the phone's keyboard, because a game drawn on one big canvas can't count on the
## phone's keyboard opening. It also means a controller can sign up. Real keys work too.

enum Step {
	GROUP,  ## Typing the group's code.
	NAME,  ## Typing your nickname.
	TAKEN,  ## Someone has that name. Is it you?
}

const LINES: Array[String] = ["1234567890", "QWERTYUIOP", "ASDFGHJKL'", "ZXCVBNM-.&"]
const SHORTEST_GROUP: int = 3

@export var longest: int = 12
@export var key_size := Vector2(31.0, 44.0)

## Which step to open on: "name", "group", or empty for whatever's missing. Settings sets this.
var start_at: String = ""

var _step: Step = Step.GROUP
var _typed: String = ""
var _group: String = ""
var _keys: Array[Button] = []
var _only_group: bool = false
var _waiting: bool = false
## True once you move the outline yourself. Then Enter and Space press what it's on, instead of finishing or spacing.
var _walking: bool = false


func _ready() -> void:
	for line: String in LINES:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 3)
		%Keys.add_child(row)
		for letter: String in line:
			var key := Button.new()
			key.text = letter
			key.custom_minimum_size = key_size
			key.theme_type_variation = &"Key"
			key.pressed.connect(_type.bind(letter))
			row.add_child(key)
			_keys.append(key)
	%Space.pressed.connect(_type.bind(" "))
	%Erase.pressed.connect(_erase)
	_keys.append_array([%Space, %Erase] as Array[Button])
	%Done.pressed.connect(_done)
	%SignBack.pressed.connect(func() -> void: if not step_back(): back.emit())


func opened() -> void:
	_waiting = false
	_walking = false
	_group = Save.group
	_only_group = start_at == "group"
	_go_to(Step.GROUP if _group == "" or start_at == "group" else Step.NAME)
	start_at = ""


func step_back() -> bool:
	if _waiting:
		return true  # an answer is on its way, and it has to land on the step that asked
	if _step == Step.TAKEN:
		_go_to(Step.NAME)
		return true
	if _step == Step.NAME and _group != Save.group:
		_go_to(Step.GROUP)
		return true
	return false


func _go_to(step: Step) -> void:
	_step = step
	match step:
		Step.GROUP:
			_typed = _group
			%SignTitle.text = "Your group"
			%SignHint.text = "Type the code you were sent,\nor make one up and share it."
			%Done.text = "Next"
		Step.NAME:
			_typed = Save.nickname
			%SignTitle.text = "Your nickname"
			%SignHint.text = "One that %s will know is you." % _group
			%Done.text = "Done"
		Step.TAKEN:
			%SignTitle.text = "%s is taken" % _typed
			%SignHint.text = "Someone in %s already has that name.\nIs it you, on another device?" % _group
			%Done.text = "That's me"
	%Keys.visible = step != Step.TAKEN
	%LastRow.visible = step != Step.TAKEN
	%Space.disabled = step == Step.GROUP
	_show_typed()


func _show_typed() -> void:
	%Typed.text = _typed + ("_" if _step != Step.TAKEN and _typed.length() < longest else "")
	%SignBack.disabled = _waiting
	%Done.disabled = _waiting or _typed.strip_edges().length() < (SHORTEST_GROUP if _step == Step.GROUP else 1)


func _type(letter: String) -> void:
	if _waiting or _step == Step.TAKEN or _typed.length() >= longest:
		return
	if _step == Step.GROUP and Board.tidy_group(letter) == "":
		return
	if letter == " " and (_typed == "" or _typed.ends_with(" ")):
		return
	_typed += letter
	_show_typed()


func _erase() -> void:
	if _waiting or _step == Step.TAKEN:
		return
	_typed = _typed.left(-1)
	_show_typed()


func _done() -> void:
	if %Done.disabled:
		return
	_typed = _typed.strip_edges()
	if _step == Step.GROUP:
		_group = _typed
		if _only_group and Save.nickname != "":
			_typed = Save.nickname
			_join(false)
		else:
			_go_to(Step.NAME)
	else:
		_join(_step == Step.TAKEN)


func _join(its_me: bool) -> void:
	_waiting = true
	%SignHint.text = "One moment..."
	_show_typed()
	var answer: String = await Board.join(_group, _typed, its_me)
	_waiting = false
	if not visible:
		return
	match answer:
		"ok":
			Sfx.play("step_up")
			go.emit("Standings")
			return
		"taken":
			_go_to(Step.TAKEN)
			return
		"full":
			%SignHint.text = "That board is full. Try another group."
		"offline":
			%SignHint.text = "No connection. Try again in a bit.\nYour best is safe on this device."
		_:
			%SignHint.text = "The board can't use that one. Try another."
	if _only_group and _step == Step.GROUP:
		_typed = _group
	_show_typed()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		_on_real_key(event as InputEventKey)
	# A letter counts when the finger lands, not when it lifts, so two thumbs can overlap and still type in order.
	# Nothing else may act on that finger, or on the mouse click Godot makes up from it, or you'd get the letter twice.
	elif event is InputEventScreenTouch:
		var key: Button = _key_at(event.position)
		if key != null:
			if event.pressed and not key.disabled:
				key.pressed.emit()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION and _key_at(event.position) != null:
		get_viewport().set_input_as_handled()


func _key_at(at: Vector2) -> Button:
	for key: Button in _keys:
		if key.is_visible_in_tree() and key.get_global_rect().has_point(at):
			return key
	return null


func _on_real_key(event: InputEventKey) -> void:
	for way: StringName in [&"ui_left", &"ui_right", &"ui_up", &"ui_down", &"ui_focus_next", &"ui_focus_prev"] as Array[StringName]:
		if event.is_action(way):
			_walking = true
			return
	if _walking and event.is_action("ui_accept"):
		return
	var letter: String = char(event.unicode).to_upper() if event.unicode > 31 else ""
	if event.keycode == KEY_BACKSPACE:
		_erase()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if not event.echo:
			_done()
	elif letter == " " or (letter != "" and LINES.any(func(line: String) -> bool: return letter in line)):
		_walking = false
		_type(letter)
	else:
		return
	get_viewport().set_input_as_handled()
