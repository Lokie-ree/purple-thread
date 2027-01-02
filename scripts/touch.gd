extends Node
## Autoload "Touch": the only place that knows about fingers.
##
## A tap becomes the "confirm" action, the same one Enter and A press. A drag becomes a distance, which the bucket
## collects once a step. It doesn't matter where your thumb lands, only how far it moves, like turning a dial.

var _dragged: float = 0.0
## Where each finger was last, by its number.
var _last_x: Dictionary[int, float] = {}


func _ready() -> void:
	# Keep following fingers while the game is paused. Otherwise a thumb that lifts and lands during a pause looks like
	# one long slide.
	process_mode = Node.PROCESS_MODE_ALWAYS


## How far the thumb has moved sideways since the last time anyone asked.
func take_drag() -> float:
	var distance: float = _dragged
	_dragged = 0.0
	return distance


## Every finger that moves steers, so a palm resting on the glass does nothing, and switching thumbs just works.
##
## Each finger is measured from where that same finger was. Godot's own answer, event.relative, can be measured from
## another finger when two are down in a web build, and that throws the bucket across the screen.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_last_x[touch.index] = touch.position.x
			Input.action_press("confirm")
			Input.action_release("confirm")
		else:
			_last_x.erase(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_dragged += drag.position.x - _last_x.get(drag.index, drag.position.x)
		_last_x[drag.index] = drag.position.x


func _notification(what: int) -> void:
	# A slide from before you switched away shouldn't land when you come back.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_dragged = 0.0
		_last_x.clear()
