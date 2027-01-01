extends Node
## Autoload "Touch": the only place that knows about fingers.
##
## A tap becomes the "confirm" action, the same one Enter and A press. A drag becomes a distance, which the bucket
## collects once a step. It doesn't matter where your thumb lands, only how far it moves, like turning a dial.

## The finger that steers. A new one takes over, so switching thumbs just works.
var _finger: int = -1
var _dragged: float = 0.0


## How far the thumb has moved sideways since the last time anyone asked.
func take_drag() -> float:
	var distance: float = _dragged
	_dragged = 0.0
	return distance


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_finger = touch.index
			Input.action_press("confirm")
			Input.action_release("confirm")
		elif touch.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _finger:
			_dragged += drag.relative.x


func _notification(what: int) -> void:
	# The page may never hear a finger lift once you've switched away.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_finger = -1
		_dragged = 0.0
