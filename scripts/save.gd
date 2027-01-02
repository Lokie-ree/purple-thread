extends Node
## Autoload "Save": what this device remembers. Your best run, your volumes, and your name and group on the board.
##
## It's one small text file in user://, a folder Godot gives every game. In a browser that folder lives in the
## page's own storage, so think of this as localStorage with sections.

## Checks point this somewhere else, so they never touch a real best.
var path: String = "user://save.cfg"

var best_score: int = 0
## The furthest wave of your best run, and how many seconds it lasted.
var best_wave: int = 0
var best_seconds: int = 0

## 0 to 10, one for each slider in Settings.
var music: int = 8
var effects: int = 8

var nickname: String = ""
var group: String = ""
## The group code from the last invite link you opened, so opening the same link again doesn't undo a change.
var invite: String = ""
## A random token that says "same device as before" to the board. It isn't tied to who you are.
var device: String = ""
## True once the board has your name.
var joined: bool = false
## The best score the board has confirmed. If it's lower than yours, there's one to send.
var sent: int = -1


func _ready() -> void:
	load_all()


func load_all() -> void:
	var file := ConfigFile.new()
	file.load(path)  # on the first run there's no file, and every line below gets its default
	best_score = file.get_value("best", "score", 0)
	best_wave = file.get_value("best", "wave", 0)
	best_seconds = file.get_value("best", "seconds", 0)
	music = file.get_value("sound", "music", 8)
	effects = file.get_value("sound", "effects", 8)
	nickname = file.get_value("board", "nickname", "")
	group = file.get_value("board", "group", "")
	device = file.get_value("board", "device", "")
	invite = file.get_value("board", "invite", "")
	joined = file.get_value("board", "joined", false)
	sent = file.get_value("board", "sent", -1)
	if device.is_empty():
		device = Crypto.new().generate_random_bytes(16).hex_encode()


func store() -> void:
	var file := ConfigFile.new()
	file.set_value("best", "score", best_score)
	file.set_value("best", "wave", best_wave)
	file.set_value("best", "seconds", best_seconds)
	file.set_value("sound", "music", music)
	file.set_value("sound", "effects", effects)
	file.set_value("board", "nickname", nickname)
	file.set_value("board", "group", group)
	file.set_value("board", "device", device)
	file.set_value("board", "invite", invite)
	file.set_value("board", "joined", joined)
	file.set_value("board", "sent", sent)
	file.save(path)


## Keeps a run if it's your best. Says whether it was.
func keep_best(score: int, wave: int, seconds: int) -> bool:
	if score <= best_score:
		return false
	best_score = score
	best_wave = wave
	best_seconds = seconds
	store()
	return true
