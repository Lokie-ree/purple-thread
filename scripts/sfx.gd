extends Node
## Autoload "Sfx": every sound in the game, by name. Sfx.play("blast") works from any script.
##
## Each sound goes into an audio bus. A bus is one slider on a mixing desk: turn "Effects" down and every effect
## gets quieter at once, without touching the others. Open the Audio tab at the bottom of the editor to see them.
## In React terms, it's a context provider for volume.

const Tone = preload("res://scripts/tone.gd")
const MUSIC: StringName = &"Music"
const EFFECTS: StringName = &"Effects"
## Center catches climb this scale, in half steps: a five-note one, so no two notes clash.
const CLIMB: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
## How many copies of one sound can ring at once.
const COPIES: int = 4

## Every sound says its name as it plays, so a check can listen in.
signal played(sound: String)

@export_group("Loudness (decibels, 0 = full, -6 = about half)")
@export var center_db: float = -8.0
@export var edge_db: float = -11.0
@export var step_up_db: float = -10.0
@export var blast_db: float = -3.0
@export var bucket_lost_db: float = -8.0
@export var bucket_back_db: float = -6.0
@export var cleared_db: float = -11.0
@export var lost_db: float = -6.0
@export var begin_db: float = -10.0
@export var press_db: float = -14.0
@export var new_best_db: float = -5.0
@export var lap_db: float = -8.0
@export var beat_db: float = -9.0
## How loud a slider at 10 is, where 1 is how the sounds were mixed. At 8, where sliders start, it sounds as mixed.
@export var loudest: float = 1.25
@export_group("Sizzle")
## How loud the fuse is as a bomb leaves his hands, and when it reaches you.
@export var far_sizzle_db: float = -32.0
@export var near_sizzle_db: float = -13.0

var _players: Dictionary[String, AudioStreamPlayer] = {}
var _sizzle: AudioStreamPlayer
var _beat_gap: float = 0.0
var _beat_in: float = 0.0
var _off_beat: bool = false


func _ready() -> void:
	# One pluck played at different speeds: twelve half steps is an octave, which is twice the speed.
	var pluck: AudioStreamWAV = Tone.blip(523.0, 523.0, 0.3)
	for i: int in CLIMB.size():
		_add("center_%d" % i, EFFECTS, pluck, center_db, pow(2.0, CLIMB[i] / 12.0))
	_add("edge", EFFECTS, Tone.thud(300.0, 220.0, 0.09, 1600.0, 0.4), edge_db)
	_add("step_up", EFFECTS, Tone.tune([1047.0, 1568.0] as Array[float], 0.3, 0.07), step_up_db)
	_add("blast", EFFECTS, Tone.thud(120.0, 38.0, 0.5, 1400.0, 0.65), blast_db)
	_add("bucket_lost", EFFECTS, Tone.blip(300.0, 90.0, 0.4), bucket_lost_db)
	_add("bucket_back", EFFECTS, Tone.sparkle([784.0, 1047.0, 1319.0, 1568.0] as Array[float], 0.5, 0.06, 1, 0.2, 0.4), bucket_back_db)
	_add("cleared", EFFECTS, Tone.tune([523.0, 784.0] as Array[float], 0.35, 0.09), cleared_db)
	_add("lost", EFFECTS, Tone.tune([392.0, 311.0, 262.0, 196.0] as Array[float], 0.6, 0.14), lost_db)
	_add("begin", EFFECTS, Tone.tune([392.0, 523.0] as Array[float], 0.3, 0.08), begin_db)
	_add("press", EFFECTS, Tone.blip(620.0, 700.0, 0.07), press_db)
	_add("new_best", EFFECTS, Tone.sparkle([659.0, 784.0, 988.0, 1319.0, 1568.0] as Array[float], 0.6, 0.07, 2, 0.22, 0.45), new_best_db)
	_add("lap", EFFECTS, Tone.tune([523.0, 659.0, 784.0, 1047.0] as Array[float], 0.45, 0.09), lap_db)
	# Grit on top of the low note, because a phone's tiny speaker can't play the low part.
	_add("beat", MUSIC, Tone.thud(170.0, 95.0, 0.14, 700.0, 0.3), beat_db)
	_add("off_beat", MUSIC, Tone.thud(125.0, 75.0, 0.14, 600.0, 0.3), beat_db)
	_sizzle = AudioStreamPlayer.new()
	_sizzle.stream = Tone.sizzle()
	_sizzle.bus = EFFECTS
	add_child(_sizzle)
	# Menus make sounds too, and they're open while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_volume(MUSIC, Save.music)
	set_volume(EFFECTS, Save.effects)


## Turns a whole bus up or down, from 0 to 10. Decibels aren't a straight line, so linear_to_db does the math: half as
## tall a wave is 6 decibels less.
func set_volume(bus: StringName, notch: int) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, notch == 0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(notch / 10.0, 0.01) * loudest))


func play(sound: String) -> void:
	_players[sound].play()
	played.emit(sound)


## The longer the streak, the higher the note.
func play_center(streak: int) -> void:
	play("center_%d" % clampi(streak - 1, 0, CLIMB.size() - 1))


## Seconds between heartbeats. 0 stops them.
func beat(seconds: float) -> void:
	_beat_gap = seconds
	_beat_in = 0.0
	_off_beat = false


## Say every frame how close the nearest bomb is: 0 for none, 1 at the bucket.
func sizzle(closeness: float) -> void:
	if closeness <= 0.0:
		if _sizzle.playing:
			_sizzle.stop()
		return
	_sizzle.volume_db = lerpf(far_sizzle_db, near_sizzle_db, closeness)
	if not _sizzle.playing:
		_sizzle.play()


func _process(delta: float) -> void:
	if get_tree().paused:
		_sizzle.stop()
		return
	if _beat_gap <= 0.0:
		return
	_beat_in -= delta
	if _beat_in <= 0.0:
		_beat_in = maxf(_beat_in + _beat_gap, 0.0)
		play("off_beat" if _off_beat else "beat")
		_off_beat = not _off_beat


## Stops the one sound that loops. A browser stops the game when you leave, but not a loop, so this can't wait for
## the next frame.
func hush() -> void:
	_sizzle.stop()


func _add(sound: String, bus: StringName, stream: AudioStreamWAV, volume_db: float, pitch: float = 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.max_polyphony = COPIES
	add_child(player)
	_players[sound] = player
