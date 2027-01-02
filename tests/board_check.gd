extends Check
## The leaderboard, from real touches on the letters to the answer coming back. It talks to a stand-in that runs the
## real server code: node server/test/stand_in.ts 8799, then run this.

const STAND_IN: String = "http://127.0.0.1:8799"


func _ready() -> void:
	var friend: Dictionary = {"name": "ROSE", "group": "PORCH", "device": "f".repeat(32), "score": 900, "wave": 4, "seconds": 31}
	ProjectSettings.set_setting(Board.ADDRESS, STAND_IN)
	var hello: Dictionary = await Board._ask("mutation", "board:join", friend.merged({"itsMe": false, "was": ""}))
	if hello.is_empty():
		expect(false, "the stand-in answers at %s. Start it first" % STAND_IN)
		finish("BOARD")
		return
	await new_game()
	Save.keep_best(400, 2, 15)
	await _sign_up()
	await _pass_someone(friend)
	await _offline()
	await _new_phone()
	await _other_group()
	await _renamed_elsewhere()
	await _invite()
	await _enter_on_back()
	finish("BOARD")


func _sign() -> SignScreen:
	return menus().get_node("Sign")


func _press(button: BaseButton) -> void:
	for down: bool in [true, false] as Array[bool]:
		var touch := InputEventScreenTouch.new()
		touch.position = middle_of(button)
		touch.pressed = down
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _type(words: String) -> void:
	for letter: String in words:
		for key: Button in _sign()._keys:
			if key.text == letter:
				await _press(key)


func _clear() -> void:
	while _sign()._typed != "":
		await _press(_sign().get_node("%Erase"))


func _until(happened: Callable) -> bool:
	for i: int in 600:
		if happened.call():
			return true
		await get_tree().physics_frame
	return false


func _names() -> Array:
	return Board.players.map(func(player: Dictionary) -> String: return "%s %d" % [player.name, player.score])


func _sign_up() -> void:
	menus().open("Sign")
	await get_tree().process_frame
	await get_tree().process_frame
	await _type("PO")
	expect(_sign().get_node("%Done").disabled, "a group code needs three letters")
	await _type("RCH")
	expect(_sign()._typed == "PORCH", "one touch types one letter (%s)" % _sign()._typed)
	await _press(_sign().get_node("%Done"))
	await get_tree().process_frame
	await _type("ROSE")
	await _press(_sign().get_node("%Done"))
	expect(await _until(func() -> bool: return _sign()._step == SignScreen.Step.TAKEN), "a name someone has asks if it's you")
	await _press(_sign().get_node("%SignBack"))
	await get_tree().process_frame
	await _clear()
	await _type("FERN")
	await _press(_sign().get_node("%Done"))
	expect(await _until(func() -> bool: return menus().top().name == "Standings"), "a new name goes straight to the board")
	expect(str(_names()) == '["ROSE 900", "FERN 400"]', "with the best from before you signed: %s" % [_names()])
	expect(Board.above(Save.best_score).name == "ROSE", "and it knows who is just above you")


func _pass_someone(friend: Dictionary) -> void:
	# Two looks: one the moment the board opens, one a little later. A friend scores in between.
	await wait(0.5)
	await Board._ask("mutation", "board:send", {"group": "PORCH", "name": "ROSE", "device": friend.device, "score": 1500, "wave": 5, "seconds": 40})
	expect(await _until(func() -> bool: return str(_names()) == '["ROSE 1500", "FERN 400"]'), "a friend's new score shows up by itself while the board is open")
	menus()._only("Title")
	Save.keep_best(2000, 6, 50)
	game.game_lost.emit(2000, true)
	expect(await _until(func() -> bool: return str(_names()) == '["FERN 2000", "ROSE 1500"]'), "losing a game sends your new best: %s" % [_names()])
	expect(Save.sent == 2000, "and remembers it was sent")


func _offline() -> void:
	ProjectSettings.set_setting(Board.ADDRESS, "http://127.0.0.1:9")
	menus()._only("Title")
	Save.keep_best(2500, 7, 60)
	game.game_lost.emit(2500, true)
	expect(await _until(func() -> bool: return not Board.online), "with no connection, the end screen says so")
	expect(Save.best_score == 2500 and Save.sent == 2000 and Save.joined, "and the best waits on the device")
	await wait(0.4)
	await confirm("touch")
	expect(game.is_running(), "Play again works as usual")
	menus()._quit()
	ProjectSettings.set_setting(Board.ADDRESS, STAND_IN)
	menus().open("Standings")
	expect(await _until(func() -> bool: return Save.sent == 2500), "back online, it goes out by itself")
	expect(str(_names()) == '["FERN 2500", "ROSE 1500"]', "and the board has it: %s" % [_names()])


## A fresh phone, or the home screen copy on an iPhone, starts with nothing saved.
func _new_phone() -> void:
	DirAccess.remove_absolute(Save.path)
	Save.device = ""
	Save.load_all()
	expect(await Board.join("PORCH", "FERN", false) == "taken", "a new phone can't take your name by accident")
	expect(await Board.join("PORCH", "FERN", true) == "ok" and Save.best_score == 2500, "but 'That's me' brings your best back")
	expect(await Board.join("PORCH", "FERNY", false) == "ok", "and it can pick another name")
	expect(_names().has("FERNY 2500") and _names().has("FERN 2500"), "which leaves the first one alone, because another device made it: %s" % [_names()])


func _other_group() -> void:
	expect(await Board.join("ATTIC", "FERNY", false) == "ok" and str(_names()) == '["FERNY 2500"]', "another group is a different board: %s" % [_names()])
	expect(Board.tidy_group("po-rch 7!") == "PORCH7", "a messy code in a link is tidied")


## Another device changed the name you both use.
func _renamed_elsewhere() -> void:
	Save.nickname = "GONE"
	menus()._only("Title")
	menus().open("Standings")
	expect(await _until(func() -> bool: return menus().top() is SignScreen), "a name that's gone from the board asks you to join again")
	menus().go_back()
	expect(menus().top().name == "Title" and not Save.joined, "and Back leaves, instead of going in circles")


func _invite() -> void:
	Board.accept_invite("porch")
	expect(Save.group == "PORCH", "an invite link puts you in its group")
	Save.group = "ATTIC"
	Board.accept_invite("porch")
	expect(Save.group == "ATTIC", "opening the same link again doesn't undo a change you made")


## Arrow to Back, then press Enter. It goes back, and doesn't sign you up.
func _enter_on_back() -> void:
	menus().open("Sign")
	_sign()._typed = "FERN"
	_sign()._show_typed()
	(_sign().get_node("%SignBack") as Button).grab_focus()
	for code: Key in [KEY_RIGHT, KEY_LEFT, KEY_ENTER] as Array[Key]:
		for down: bool in [true, false] as Array[bool]:
			var key := InputEventKey.new()
			key.keycode = code
			key.physical_keycode = code
			key.pressed = down
			Input.parse_input_event(key)
			Input.flush_buffered_events()
			await get_tree().process_frame
	expect(menus().top().name == "Title" and not Save.joined, "Enter on Back goes back")
