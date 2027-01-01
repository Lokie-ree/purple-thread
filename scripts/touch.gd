extends Node
## Autoload "Touch": the only place that knows about fingers.
##
## A tap becomes the "confirm" action, the same one Enter and A press. A drag becomes a distance, which the bucket
## collects once a step. It doesn't matter where your thumb lands, only how far it moves, like turning a dial.

var _dragged: float = 0.0


## How far the thumb has moved sideways since the last time anyone asked.
func take_drag() -> float:
	var distance: float = _dragged
	_dragged = 0.0
	return distance


## Every finger that moves steers, so a palm resting on the glass does nothing, and switching thumbs just works.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		Input.action_press("confirm")
		Input.action_release("confirm")
	elif event is InputEventScreenDrag:
		_dragged += (event as InputEventScreenDrag).relative.x


func _notification(what: int) -> void:
	# A slide from before you switched away shouldn't land when you come back.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_dragged = 0.0
