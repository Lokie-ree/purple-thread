class_name Words
extends RefCounted
## Turns numbers into the words you read.

const CLIMB: Climb = preload("res://levels/climb.tres")


## 12340 becomes 12,340.
static func with_commas(number: int) -> String:
	var digits: String = str(number)
	var at: int = digits.length() - 3
	while at > 0:
		digits = digits.insert(at, ",")
		at -= 3
	return digits


## Wave 3 is "Level 3". Wave 11 is "Lap 2, level 3".
static func level(wave: int) -> String:
	var lap: int = CLIMB.lap_of(wave)
	return "Level %d" % CLIMB.level_of(wave) if lap == 1 else "Lap %d, level %d" % [lap, CLIMB.level_of(wave)]


## 72 seconds is 1:12.
static func clock(seconds: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [seconds / 60, seconds % 60]
