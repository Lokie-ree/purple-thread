extends Check
## Takes a picture of every screen, to look at. Not a pass or fail.
## Needs a window: xvfb-run godot --path . --resolution 360x740 res://tests/look.tscn -- [folder]
## --resolution sets the phone's shape. Add board's stand-in address to see real rows: see CLAUDE.md.

var _folder: String = "/tmp"


func _ready() -> void:
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	if not asked.is_empty():
		_folder = asked[0]
	await new_game()
	var menus: Menus = game.get_node("Menus")
	Board.players.assign([
		{"name": "ROSE", "score": 48210, "wave": 17, "seconds": 131}, {"name": "UNCLE BUCK", "score": 31940, "wave": 11, "seconds": 92},
		{"name": "MOSS", "score": 12480, "wave": 7, "seconds": 55}, {"name": "FERN", "score": 11020, "wave": 6, "seconds": 49},
		{"name": "W.W.W.W.W.W.", "score": 2100, "wave": 3, "seconds": 20}, {"name": "JUNE", "score": 0, "wave": 0, "seconds": 0}])
	Save.best_score = 11020
	await _take("title")
	menus.open("Settings")
	await _take("settings")
	menus.open("Sign")
	await _take("sign_group")
	(menus.get_node("Sign") as SignScreen)._typed = "PORCH"
	menus.get_node("Sign")._show_typed()
	menus.get_node("Sign")._done()
	await _take("sign_name")
	menus.get_node("Sign")._typed = "FERN"
	menus.get_node("Sign")._go_to(SignScreen.Step.TAKEN)
	await _take("sign_taken")
	game.score = 8340
	game.top_wave = 5
	game.seconds = 42.0
	game.game_lost.emit(8340, false)
	await _take("over_new")
	Save.group = "PORCH"
	Save.nickname = "FERN"
	Save.joined = true
	Board.loaded = true
	menus._only("Over")
	Board.watch(false)
	Board.online = true
	menus.get_node("Over")._fill_board()
	await _take("over")
	menus.open("Standings")
	Board.watch(false)
	await _take("standings")
	menus._play()
	await wait(4.0)
	await _take("playing")
	game.lap_started.emit(2)
	await _take("lap")
	menus.pause()
	await _take("pause")
	get_tree().quit()


func _take(shot: String) -> void:
	for i: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, shot])
