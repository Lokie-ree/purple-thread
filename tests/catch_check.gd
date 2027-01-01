extends Check
## The fairness rule. A scripted player catches every bomb in 24 waves (the Brief's three laps of eight) on each
## input, and never once faster than the bucket can go.

const WAVES: int = 24
## Different bomber paths for each input.
const PATHS: int = 2


func _ready() -> void:
	# Add -- touch, keys or stick to play only that one.
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	await new_game()
	_read_numbers()
	var seed_number: int = 1
	for device: String in ["touch", "keys", "stick"] as Array[String]:
		if asked.is_empty() or device in asked:
			for path: int in PATHS:
				await _play(device, WAVES, seed_number + path)
		seed_number += PATHS
	finish("CATCH")


func _read_numbers() -> void:
	var level: LevelData = game.level
	var lap: float = 0.0
	for wave: int in range(1, 9):
		lap += (level.bombs(wave) - 1) * level.gap(wave) + level.fall_time(wave) + game.breath
	print("  first 8 waves: %.0f s. Fall time %.2f s, then %.2f at wave 8, %.2f at wave 24" % [lap, level.fall_time(1), level.fall_time(8), level.fall_time(24)])
	expect(absf(lap - 60.0) < 10.0, "the first 8 waves take about a minute")
	expect(absf(level.fall_time(24) - 0.8) < 0.03, "the wall falls in about 0.8 s")
	var slower: bool = range(1, 200).all(func(wave: int) -> bool: return level.bomber_speed(wave) < game.bucket.top_speed)
	expect(slower, "the bomber is slower than the bucket on every wave up to 200")


func _play(device: String, waves: int, seed_number: int) -> void:
	await new_game(seed_number)
	var caught: Array[int] = [0, 0]
	var missed: Array[int] = [0]
	game.caught.connect(func(_at: Vector2, streak: int, _points: int) -> void: caught[0 if streak > 0 else 1] += 1)
	game.chain_started.connect(func(_at: Vector2) -> void: missed[0] += 1)
	await confirm(device)
	var robot := Robot.new()
	robot.game = game
	robot.device = device
	game.add_child(robot)
	var steps: int = 0
	while game.wave <= waves and missed[0] == 0 and steps < 120 * 600:
		await get_tree().physics_frame
		steps += 1
	robot.let_go()
	expect(missed[0] == 0 and game.wave > waves, "%s: %d waves in %.0f s, %d caught (%d in the center), %d missed. Score %d" % [device, game.wave - 1, steps / 120.0, caught[0] + caught[1], caught[0], missed[0], game.score])
