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
	var climb: Climb = game.climb
	var lap: float = 0.0
	for wave: int in range(1, climb.levels + 1):
		lap += (climb.bombs(wave) - 1) * climb.gap(wave) + climb.fall_time(wave) + game.breath
	print("  lap 1: %.0f s. Fall time %.2f s, then %.2f at wave 8, %.2f at wave 24" % [lap, climb.fall_time(1), climb.fall_time(8), climb.fall_time(24)])
	expect(absf(lap - 60.0) < 10.0, "the first lap takes about a minute")
	expect(absf(climb.fall_time(24) - 0.8) < 0.03, "the wall falls in about 0.8 s")
	var slower: bool = range(1, 200).all(func(wave: int) -> bool: return climb.bomber_speed(wave) < game.bucket.top_speed)
	expect(slower, "the bomber is slower than the bucket on every wave up to 200")
	expect(climb.level_of(8) == 8 and climb.level_of(9) == 1 and climb.lap_of(8) == 1 and climb.lap_of(9) == 2, "level 8 is followed by lap 2, level 1")
	for done: int in range(1, 6):
		var opens: int = done * climb.levels + 1
		expect(climb.fall_time(opens) > climb.fall_time(opens - 1) * 0.85 and climb.bombs(opens) < climb.bombs(opens - 1), "lap %d opens with fewer bombs: %.2f s to fall, after %.2f" % [done + 1, climb.fall_time(opens), climb.fall_time(opens - 1)])
		expect(climb.fall_time(opens + 7) <= climb.fall_time(opens - 1), "and ends at least as fast as the lap before, %.2f s" % climb.fall_time(opens + 7))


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
