class_name Climb
extends Resource
## How the game gets harder, kept apart from the code that plays it, like a typed JSON config in a React app.
## Open levels/climb.tres in the Inspector to change it.
##
## Eight levels make one lap, and then you start again at level 1, faster. The game counts waves, one per level,
## and never stops: wave 11 is lap 2, level 3. Each lap opens gentler than the last one closed, so there's room to
## breathe, and closes harder than any before it. Nobody reaches the end.

@export_group("Laps")
@export var levels: int = 8
## Each lap, every fall time is this much of the lap before.
@export_range(0.5, 1.0, 0.001) var lap_fall: float = 0.817
## The fall time never gets shorter than this, in seconds.
@export var shortest_fall: float = 0.55
## How far up the climb lap 2 starts, where 0 is the first level and 1 is the last. Each lap after that starts this
## much of the way from there to the top.
@export_range(0.0, 1.0, 0.05) var lap_start: float = 0.5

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


## 1 to 8.
func level_of(wave: int) -> int:
	return (wave - 1) % levels + 1


## 1 the first time through, then 2, and so on.
func lap_of(wave: int) -> int:
	@warning_ignore("integer_division")
	return (wave - 1) / levels + 1


func bombs(wave: int) -> int:
	return roundi(lerpf(first_bombs, last_bombs, how_far(wave)))


## Seconds between two bombs.
func gap(wave: int) -> float:
	return 1.0 / lerpf(first_rate, last_rate, how_far(wave))


func fall_time(wave: int) -> float:
	var seconds: float = lerpf(first_fall, last_fall, how_far(wave))
	return maxf(seconds * pow(lap_fall, lap_of(wave) - 1), shortest_fall)


func bomber_speed(wave: int) -> float:
	return lerpf(first_bomber, last_bomber, how_far(wave))


## How many levels back a miss sends you. Never out of this lap, because the lap before ended faster than this one
## starts.
func after_miss(wave: int, back: int) -> int:
	return maxi(wave - back, wave - level_of(wave) + 1)


## 0 at the first level, 1 at the last level of every lap.
func how_far(wave: int) -> float:
	var opens_at: float = 1.0 - pow(1.0 - lap_start, lap_of(wave) - 1)
	return lerpf(opens_at, 1.0, float(level_of(wave) - 1) / maxi(levels - 1, 1))
