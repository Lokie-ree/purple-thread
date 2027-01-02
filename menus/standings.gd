extends Screen
## The whole board. It looks again every few seconds while it's open, so you can watch someone pass you.

const INVITE: String = "Send an invite"

var _shown: Array[Dictionary] = []


func _ready() -> void:
	%StandingsBack.pressed.connect(back.emit)
	%Invite.pressed.connect(_on_invite)
	Board.changed.connect(func() -> void: if visible: _fill())


func opened() -> void:
	Board.watch(true)
	_shown.clear()
	_fill()
	%Invite.text = INVITE
	# Once the screen has settled, tell the page where the button is.
	await get_tree().process_frame
	await get_tree().process_frame
	if visible:
		Page.offer_invite(%Invite.get_global_rect(), get_viewport_rect().size, Save.group, _on_invited)


func closed() -> void:
	Board.watch(false)
	Page.stop_offering()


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
	var at: Control = get_viewport().gui_get_focus_owner()
	var focus_place: int = at.get_index() if at is BoardRow else -1
	for row: Node in %Rows.get_children():
		%Rows.remove_child(row)
		row.queue_free()
	var place: int = Board.my_place()
	for i: int in Board.players.size():
		var row: BoardRow = BoardRow.make(i + 1, Board.players[i], i == place)
		row.focus_mode = Control.FOCUS_ALL  # so arrows and a controller can scroll
		%Rows.add_child(row)
		if i == focus_place:
			row.grab_focus()
		elif i == place and focus_place < 0:
			_bring_into_view.call_deferred(row)


func _bring_into_view(row: BoardRow) -> void:
	await get_tree().process_frame
	if is_instance_valid(row):
		%Scroll.ensure_control_visible(row)


func _on_invite() -> void:
	Page.invite()


## The page says how it went, because only the page knows.
func _on_invited(how: String) -> void:
	match how:
		"copied": %Invite.text = "Link copied"
		"failed": %Invite.text = "Tell them the code: %s" % Save.group
		_: %Invite.text = INVITE
