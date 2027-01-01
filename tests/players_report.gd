extends Check
## Not a pass or fail. Three scripted players each play whole games on touch, and this prints how long they last.
## Delay is how late they turn to the next bomb. People see it coming, so it's shorter than a reaction time, and
## it's a guess until someone has played. Add -- clumsy, steady or sharp to watch only that one.
## They show what's possible, never what's fun.

const GAMES: int = 3
const PLAYERS: Array[Dictionary] = [
	{"name": "clumsy", "delay": 0.20, "wobble": 0.28, "hand": 0.55},
	{"name": "steady", "delay": 0.12, "wobble": 0.18, "hand": 0.8},
	{"name": "sharp", "delay": 0.09, "wobble": 0.12, "hand": 1.0},
]


func _ready() -> void:
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	for player: Dictionary in PLAYERS:
		if not asked.is_empty() and player.name not in asked:
			continue
		var lines: Array[String] = []
		for number: int in GAMES:
			lines.append(await _play(player, number + 1))
		print("%s: %s" % [player.name, "  ".join(lines)])
	get_tree().quit()


func _play(player: Dictionary, number: int) -> String:
	await new_game(number)
	await confirm("touch")
	var robot := Robot.new()
	robot.game = game
	robot.delay = player.delay
	robot.wobble = player.wobble
	robot.hand = player.hand
	game.add_child(robot)
	robot.dice.seed = number
	var top: int = 1
	var steps: int = 0
	while game.state != Game.State.OVER and steps < 120 * 300:
		await get_tree().physics_frame
		top = maxi(top, game.wave)
		steps += 1
	robot.let_go()
	return "%ds/w%d/%dk" % [steps / 120, top, game.score / 1000]
