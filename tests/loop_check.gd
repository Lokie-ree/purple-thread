extends Check
## Missing, the chain, three buckets, losing, going again, and earning a bucket back.

## The end screen ignores presses for this long.
const GUARD: float = 0.35

var _log: Array[String] = []


func _ready() -> void:
	for device: String in ["touch", "keys", "stick"] as Array[String]:
		await _lose_and_go_again(device)
	await _score_and_streak()
	await _earn_a_bucket()
	await _late_save()
	await _first_tap()
	await _miss_in_lap_two()
	await _best()
	finish("LOOP")


func _watch() -> void:
	_log.clear()
	game.chain_started.connect(func(_at: Vector2) -> void: _log.append("chain"))
	game.bomb_blew.connect(func(_at: Vector2) -> void: _log.append("blew"))
	game.bucket_lost.connect(func(_left: int) -> void: _log.append("lost"))


## Waits for something to be true, and says how many seconds that took.
func _until(happened: Callable, longest: float = 30.0) -> float:
	var steps: int = 0
	while not happened.call() and steps < longest * 120.0:
		await get_tree().physics_frame
		steps += 1
	return steps / 120.0


func _lose_and_go_again(device: String) -> void:
	await new_game()
	_watch()
	await confirm(device)
	game.bucket.width = 0.0  # a bucket that can't catch
	game.bucket.forgiveness = -1000.0
	await _until(func() -> bool: return _log.has("chain"))
	var in_air: int = game.falling().size()
	await _until(func() -> bool: return _log.has("lost"))
	expect(_log.count("blew") == in_air and in_air > 1, "%s: a miss sets off all %d bombs on screen" % [device, in_air])
	expect(game.bucket.count == 2 and game.falling().is_empty(), "%s: and costs one bucket" % device)
	await _until(func() -> bool: return _log.count("lost") == 2)
	# From the third bomb hitting the ground to the next bomb falling, pressing as soon as you can.
	await _until(func() -> bool: return _log.count("chain") == 3)
	var seconds: float = await _until(func() -> bool: return game.state == Game.State.OVER)
	expect(game.bucket.count == 0, "%s: the third miss ends the game" % device)
	await confirm(device)
	expect(game.state == Game.State.OVER, "%s: a stray press right after losing doesn't skip the score" % device)
	await wait(GUARD)
	await confirm(device)
	expect(game.state != Game.State.OVER and game.bucket.count == 3 and game.score == 0, "%s: one press starts again with three buckets" % device)
	seconds += GUARD + 4.0 / 120.0 + await _until(func() -> bool: return not game.falling().is_empty())
	expect(seconds <= 2.0, "%s: %.2f s from the last loss to the next bomb (2 at most)" % [device, seconds])


func _score_and_streak() -> void:
	await new_game()
	await confirm("keys")
	var points: Array[int] = []
	var streaks: Array[int] = []
	game.caught.connect(func(_at: Vector2, streak: int, gain: int) -> void:
		points.append(gain)
		streaks.append(streak))
	# Under each bomb: six in the center, one at the edge, then the center again.
	while points.size() < 8:
		var list: Array[Bomb] = game.falling()
		if not list.is_empty():
			game.bucket.put_at(list[0].position.x + (25.0 if points.size() == 6 else 0.0))
		await get_tree().physics_frame
	expect(str(streaks) == "[1, 2, 3, 4, 5, 6, 0, 1]", "center catches build a streak, and an edge catch ends it: %s" % [streaks])
	expect(str(points) == "[10, 10, 10, 10, 20, 20, 10, 10]", "a streak of 5 doubles the points: %s" % [points])


func _earn_a_bucket() -> void:
	await new_game()
	await confirm("keys")
	game.bucket.count = 1
	game.score = game.bucket_cost - 10
	await _until(func() -> bool:
		var list: Array[Bomb] = game.falling()
		if not list.is_empty():
			game.bucket.put_at(list[0].position.x)
		return game.score >= game.bucket_cost)
	expect(game.bucket.count == 2, "%d points earn a bucket back" % game.bucket_cost)


## Whatever looks like a bucket catches like one: slide under a bomb that's already level with the spares.
func _late_save() -> void:
	for spares: int in [2, 0] as Array[int]:
		await new_game()
		await confirm("keys")
		game.bucket.count = spares + 1
		game.bucket.put_at(36.0)
		await _until(func() -> bool: return not game.falling().is_empty() and game.falling()[0].position.y > game.mouth_y() + 45.0)
		game.bucket.put_at(game.falling()[0].position.x)
		await get_tree().physics_frame
		await get_tree().physics_frame
		expect((game.score > 0) == (spares > 0), "a bomb level with %d spares is %s" % [spares, "caught" if spares > 0 else "past saving"])


func _first_tap() -> void:
	await new_game()
	# Slide while it's asleep, then tap.
	var robot := Robot.new()
	robot.game = game
	game.add_child(robot)
	robot.set_physics_process(false)
	await wait(0.1)
	game.state = Game.State.ASLEEP
	menus()._only("Title")
	robot._drag(60.0)
	robot.let_go()
	await confirm("touch")
	await wait(0.2)
	expect(game.bucket.position.x == 180.0, "sliding before the first tap isn't saved up")
	expect(game.state == Game.State.READY, "on a phone, the first tap only wakes the sound")
	await confirm("touch")
	expect(game.state == Game.State.BREATH, "and the second one begins")


## A miss sends you back two levels, but never into the lap before, which was faster.
func _miss_in_lap_two() -> void:
	for at: Array in [[6, 4], [1, 1], [12, 10], [10, 9], [9, 9]]:
		expect(game.climb.after_miss(at[0], game.ease_back) == at[1], "a miss on %s goes back to %s" % [Words.level(at[0]), Words.level(at[1])])


## The best is kept, passing it is news once, and leaving early still counts.
func _best() -> void:
	await new_game()
	Save.best_score = 0
	var passed: Array[int] = [0]
	game.best_passed.connect(func() -> void: passed[0] += 1)
	for run: int in 2:
		await confirm("keys")
		await _until(func() -> bool:
			var list: Array[Bomb] = game.falling()
			if not list.is_empty():
				game.bucket.put_at(list[0].position.x)
			return game.score >= 30 * (run + 1))
		game.leave()
		menus()._only("Title")
		expect(Save.best_score == game.score and passed[0] == run, "run %d: the best is %d, and passing the old one was news %d times" % [run + 1, Save.best_score, passed[0]])
	Save.load_all()
	expect(Save.best_score == game.score and Save.best_wave == 1 and Save.best_seconds > 0, "and it's still there after closing the game")
