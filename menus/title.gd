extends Screen
## The title. The game waits behind it, and you can already slide.
## On a phone the first tap only wakes the sound, so there are no buttons until then.


func _ready() -> void:
	%Play.pressed.connect(play.emit)
	%TitleBoard.pressed.connect(func() -> void: go.emit("Standings" if Save.joined else "Sign"))
	%TitleSettings.pressed.connect(go.emit.bind("Settings"))


func opened() -> void:
	var asleep: bool = game.state == Game.State.ASLEEP
	%Wake.visible = asleep
	%Play.visible = not asleep
	%Pair.visible = not asleep
	%TitleBest.text = "Best  %s" % Words.with_commas(Save.best_score) if Save.best_score > 0 else ""
	%HomeScreen.visible = Page.in_iphone_browser()
