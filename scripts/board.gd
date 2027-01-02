extends Node
## Autoload "Board": the leaderboard. It's the only script that talks to the internet.
##
## HTTPRequest is Godot's fetch(). You start a request, and it sends a signal when the answer is in, so
## "await request.request_completed" reads just like "await fetch(...)". The server's side is in server/convex.
##
## The game never waits for any of this. With no connection your best stays on the device, marked as not sent, and
## goes out the next time the board answers.

## New rows are in, or the connection came or went.
signal changed

## Where the board lives. It's a full address, so the game works wherever its page is hosted.
const ADDRESS: String = "purple_thread/board/address"

## Seconds before giving up on an answer.
@export var patience: float = 8.0
@export_group("Looking again")
## Seconds between looks while a board is on screen. Each look waits a little longer than the one before, up to the
## slowest, so a phone left on the table doesn't keep asking.
@export var first_look: float = 4.0
@export var slowest_look: float = 60.0
@export_range(1.0, 2.0, 0.05) var slow_down: float = 1.15

## Everyone in your group, best first: {name, score, wave, seconds}.
var players: Array[Dictionary] = []
## False when the last try got no answer.
var online: bool = true
## True once this board has answered. Until then there's nothing to show.
var loaded: bool = false

var _watching: bool = false
var _look_in: float = 0.0
var _look_gap: float = 0.0
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# An invite link puts you in its group. You still pick your own name.
	accept_invite(Page.invited_to())
	if Save.best_score > Save.sent:
		sync.call_deferred()


func accept_invite(typed: String) -> void:
	var invite: String = tidy_group(typed)
	if invite.length() < 3 or invite == Save.invite:
		return
	Save.invite = invite
	if invite != Save.group:
		Save.group = invite
		Save.joined = false
		Save.sent = -1
	Save.store()


## Call with true when a board comes on screen, and false when it goes.
func watch(on: bool) -> void:
	_watching = on
	_look_gap = first_look
	_look_in = 0.0


func _process(delta: float) -> void:
	if not _watching or not Save.joined or _busy:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = _look_gap
		_look_gap = minf(_look_gap * slow_down, slowest_look)
		sync()


## Sends your best if the board doesn't have it yet, and otherwise just reads.
func sync() -> void:
	if not Save.joined or _busy:
		return
	_busy = true
	var mine: int = Save.best_score
	var group: String = Save.group
	var nickname: String = Save.nickname
	var answer: Dictionary
	if mine > Save.sent:
		answer = await _ask("mutation", "board:send", _me().merged(_best()))
	else:
		answer = await _ask("query", "board:read", {"group": group})
	_busy = false
	if group != Save.group or nickname != Save.nickname:
		return  # you changed boards while it was on its way
	if answer.is_empty():
		changed.emit()
		return
	if answer.get("status") == "missing":
		Save.joined = false
		Save.store()
	elif answer.get("status", "ok") == "ok":
		_take(answer)
		if mine > Save.sent:
			Save.sent = mine
		# The name was changed or taken down from somewhere else, so this device has to join again.
		Save.joined = my_place() >= 0
		Save.store()
	changed.emit()


## Puts a name on a group's board. The answer is "ok", "taken", "full", "bad", or "offline".
func join(group: String, nickname: String, its_me: bool) -> String:
	var ask: Dictionary = {"group": group, "name": nickname, "device": Save.device, "itsMe": its_me, "was": ""}
	if Save.joined and group == Save.group:
		ask["was"] = Save.nickname
	var mine: int = Save.best_score
	var answer: Dictionary = await _ask("mutation", "board:join", ask.merged(_best()))
	if answer.is_empty():
		changed.emit()
		return "offline"
	var status: String = answer.get("status", "bad")
	if status == "ok":
		Save.group = group
		Save.nickname = nickname
		Save.joined = true
		Save.sent = mine
		_take(answer)
		Save.store()
		changed.emit()
	return status


## Your place on the board, 0 for the top. -1 if you aren't on it.
func my_place() -> int:
	for i: int in players.size():
		if players[i].name == Save.nickname:
			return i
	return -1


## The person just above a score, or nothing if nobody is.
func above(score: int) -> Dictionary:
	var found: Dictionary = {}
	for player: Dictionary in players:
		if int(player.score) > score and player.name != Save.nickname:
			found = player
	return found


static func tidy_group(typed: String) -> String:
	return RegEx.create_from_string("[^A-Z0-9]").sub(typed.to_upper(), "", true).left(12)


func _me() -> Dictionary:
	return {"group": Save.group, "name": Save.nickname, "device": Save.device}


func _best() -> Dictionary:
	return {"score": Save.best_score, "wave": Save.best_wave, "seconds": Save.best_seconds}


func _take(answer: Dictionary) -> void:
	players.assign(answer.players)
	loaded = true
	# A new phone, or a fresh home screen copy, gets your best back from the board.
	var place: int = my_place()
	if place >= 0:
		var me: Dictionary = players[place]
		if Save.keep_best(int(me.score), int(me.wave), int(me.seconds)):
			Save.sent = Save.best_score


## One question, one answer. Empty means no answer came.
func _ask(kind: String, path: String, args: Dictionary) -> Dictionary:
	var address: String = ProjectSettings.get_setting(ADDRESS, "")
	if address.is_empty():
		online = false
		return {}
	var request := HTTPRequest.new()
	request.timeout = patience
	add_child(request)
	var body: String = JSON.stringify({"path": path, "args": args, "format": "json"})
	var started: Error = request.request("%s/api/%s" % [address, kind], ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if started != OK:
		request.queue_free()
		online = false
		return {}
	# [what went wrong, the HTTP code, headers, body]
	var reply: Array = await request.request_completed
	request.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] != 200:
		online = false
		return {}
	var data: Variant = JSON.parse_string((reply[3] as PackedByteArray).get_string_from_utf8())
	if data is not Dictionary or data.get("status") != "success" or data.get("value") is not Dictionary:
		online = false
		return {}
	online = true
	return data.value
