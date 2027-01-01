extends Check
## Plays one game by itself, to record or watch. Add -- and a player from players_report: delay, wobble, hand.
## godot --path . --fixed-fps 60 --write-movie demo.avi --quit-after 2400 res://tests/demo.tscn


func _ready() -> void:
	await new_game(4)
	await wait(1.0)
	await confirm("touch")
	var robot := Robot.new()
	robot.game = game
	robot.delay = 0.1
	robot.wobble = 0.15
	game.add_child(robot)
	while game.state != Game.State.OVER:
		await get_tree().physics_frame
