extends Screen
## The whole board. It looks again every few seconds while it's open, so you can watch someone pass you.

var _shown: Array[Dictionary] = []


func _ready() -> void:
	%StandingsBack.pressed.connect(back.emit)
	%Invite.pressed.connect(_on_invite)
	Board.changed.connect(func() -> void: if visible: _fill())


func opened() -> void:
	%Invite.text = "Copy an invite link"
	Board.watch(true)
	_shown.clear()
	_fill()


func closed() -> void:
	Board.watch(false)


func _fill() -> void:
	if not Save.joined:
		go.emit("Sign")  # the board doesn't know this name any more
		return
	%GroupName.text = Save.group
	if not Board.online:
		%Note.text = "No connection.\nYour best is safe on this device."
	elif not Board.loaded:
		%Note.text = "Looking..."
	else:
		%Note.text = ""
	%Note.visible = %Note.text != ""
	if _shown == Board.players:
		return  # nothing new, so leave your scrolling alone
	_shown = Board.players.duplicate(true)
	for row: Node in %Rows.get_children():
		row.queue_free()
	var place: int = Board.my_place()
	for i: int in Board.players.size():
		var row: BoardRow = BoardRow.make(i + 1, Board.players[i], i == place)
		row.focus_mode = Control.FOCUS_ALL  # so arrows and a controller can scroll
		%Rows.add_child(row)
		if i == place:
			_bring_into_view.call_deferred(row)


func _bring_into_view(row: BoardRow) -> void:
	await get_tree().process_frame
	if is_instance_valid(row):
		%Scroll.ensure_control_visible(row)


func _on_invite() -> void:
	DisplayServer.clipboard_set(Page.invite_link(Save.group))
	%Invite.text = "Copied. Now send it to someone"
