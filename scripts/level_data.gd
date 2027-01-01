class_name LevelData
extends Resource
## The numbers behind one level, kept apart from the code that plays it, like a typed JSON config in a React app.
## Open levels/level_1.tres in the Inspector to change them.
##
## A level sends wave after wave. Each one is a step faster, and after the last step it keeps creeping up, so
## nobody reaches the end.

@export_group("Steps")
## How many waves it takes to get from the first numbers below to the last ones.
@export var steps: int = 8
## After the last step, each wave's fall time is this much of the one before it.
@export_range(0.9, 1.0, 0.001) var creep: float = 0.975
## The fall time never gets shorter than this, in seconds.
@export var shortest_fall: float = 0.55

@export_group("Bombs")
@export var first_bombs: int = 8
@export var last_bombs: int = 35
## Bombs dropped each second.
@export var first_rate: float = 1.6
@export var last_rate: float = 6.3

@export_group("Speeds")
## Seconds from the bomber's hands to the mouth of the bucket. It's the same for every bomb in a wave.
@export var first_fall: float = 2.0
@export var last_fall: float = 1.2
## Bomber speed, in play areas per second. Keep it under the bucket's top speed, or a wave can't be caught.
@export var first_bomber: float = 0.5
@export var last_bomber: float = 1.62


func bombs(wave: int) -> int:
	return roundi(lerpf(first_bombs, last_bombs, _how_far(wave)))


## Seconds between two bombs.
func gap(wave: int) -> float:
	return 1.0 / lerpf(first_rate, last_rate, _how_far(wave))


func fall_time(wave: int) -> float:
	var seconds: float = lerpf(first_fall, last_fall, _how_far(wave))
	return maxf(seconds * pow(creep, maxi(wave - steps, 0)), shortest_fall)


func bomber_speed(wave: int) -> float:
	return lerpf(first_bomber, last_bomber, _how_far(wave))


## 0 on the first wave, 1 from the last step on.
func _how_far(wave: int) -> float:
	return clampf(float(wave - 1) / maxi(steps - 1, 1), 0.0, 1.0)
