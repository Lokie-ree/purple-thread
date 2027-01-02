extends Screen
## Two sliders, one for each audio bus, and your name and group on the board.


func _ready() -> void:
	%Music.value_changed.connect(_on_music)
	%Effects.value_changed.connect(_on_effects)
	%Name.pressed.connect(_sign.bind("name"))
	%Group.pressed.connect(_sign.bind("group"))
	%SettingsBack.pressed.connect(back.emit)


func opened() -> void:
	# This only fills them in. It doesn't count as moving them, so nothing plays.
	%Music.set_value_no_signal(Save.music)
	%Effects.set_value_no_signal(Save.effects)
	%Name.text = "Name:  %s" % (Save.nickname if Save.nickname != "" else "none yet")
	%Group.text = "Group:  %s" % (Save.group if Save.group != "" else "none yet")
	# Mid-run isn't the time to type.
	%Name.visible = not game.is_running()
	%Group.visible = not game.is_running()


func closed() -> void:
	Save.store()


func _on_music(value: float) -> void:
	Save.music = int(value)
	Sfx.set_volume(Sfx.MUSIC, Save.music)
	Sfx.play("beat")


func _on_effects(value: float) -> void:
	Save.effects = int(value)
	Sfx.set_volume(Sfx.EFFECTS, Save.effects)
	Sfx.play("center_3")


func _sign(step: String) -> void:
	var screen: SignScreen = get_node("../Sign")
	screen.start_at = step
	go.emit("Sign")
