extends Check
## The two audio buses, and a sound for everything that happens.


func _ready() -> void:
	for bus: StringName in [Sfx.MUSIC, Sfx.EFFECTS] as Array[StringName]:
		expect(AudioServer.get_bus_index(bus) > 0 and AudioServer.get_bus_send(AudioServer.get_bus_index(bus)) == &"Master", "there's a %s bus, and it feeds Master" % bus)
	var lost: Array[String] = []
	for player: AudioStreamPlayer in Sfx.get_children():
		if AudioServer.get_bus_index(player.bus) <= 0:
			lost.append(player.name)
	expect(lost.is_empty(), "every sound is in one of them")
	expect(Sfx._players["beat"].bus == Sfx.MUSIC and Sfx._players["blast"].bus == Sfx.EFFECTS, "the beat is music, a blast is an effect")
	var heard: Dictionary[String, int] = {}
	Sfx.played.connect(func(sound: String) -> void: heard[sound] = heard.get(sound, 0) + 1)
	await new_game(3)
	await confirm("keys")
	var robot := Robot.new()
	robot.game = game
	robot.device = "touch"
	game.add_child(robot)
	await wait(4.0)
	expect(Sfx._sizzle.playing, "the fuse sizzles while a bomb falls")
	while game.wave == 1:
		await get_tree().physics_frame
	robot.let_go()
	robot.queue_free()
	game.bucket.width = 0.0
	game.bucket.forgiveness = -1000.0
	while game.state != Game.State.OVER:
		await get_tree().physics_frame
	await wait(0.1)
	expect(not Sfx._sizzle.playing, "and stops when nothing is falling")
	for sound: String in ["begin", "beat", "off_beat", "center_0", "center_5", "step_up", "cleared", "blast", "bucket_lost", "lost"] as Array[String]:
		expect(heard.has(sound), "heard %s (%d)" % [sound, heard.get(sound, 0)])
	finish("SOUND")
