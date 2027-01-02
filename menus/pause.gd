extends Screen
## Paused. You left, or you asked.


func _ready() -> void:
	%Resume.pressed.connect(resume.emit)
	%PauseSettings.pressed.connect(go.emit.bind("Settings"))
	%Quit.pressed.connect(quit.emit)


func opened() -> void:
	%PauseScore.text = "%s\n%s" % [Words.with_commas(game.score), Words.level(game.wave)]
