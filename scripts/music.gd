extends Node
## Musik latar. "base" mengikuti tempat (siang, malam, tenda); "mood" menimpanya sebentar (tegang, menang).

const VOLUME := -13.0

var _players: Array[AudioStreamPlayer] = []
var _front := 0
var _base := ""
var _mood := ""
var current := ""

func _ready() -> void:
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = -60.0
		player.finished.connect(player.play)
		add_child(player)
		_players.append(player)

func base(track: String) -> void:
	_base = track
	_apply()

func mood(track: String) -> void:
	_mood = track
	_apply()

func _apply() -> void:
	var track := _mood if _mood != "" else _base
	if track == current:
		return
	current = track
	_front = 1 - _front
	var player := _players[_front]
	player.stream = load("res://assets/sounds/music_%s.wav" % track)
	player.play()

func _process(delta: float) -> void:
	for i in _players.size():
		var goal := VOLUME if i == _front else -60.0
		_players[i].volume_db = move_toward(_players[i].volume_db, goal, delta * 45.0)
		if i != _front and _players[i].volume_db <= -59.0:
			_players[i].stop()
