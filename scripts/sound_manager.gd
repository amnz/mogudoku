class_name SoundManager
extends Node

var enabled: bool = true
var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var next_player_idx: int = 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	var sfx_names: Array[String] = [
		"tap_cross",
		"erase_cross",
		"mole_pop",
		"mole_hide",
		"error",
		"undo",
		"ui_click",
		"clear",
	]
	for sname: String in sfx_names:
		var path: String = "res://assets/sfx/%s.wav" % sname
		if ResourceLoader.exists(path):
			streams[sname] = load(path)

	for _i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)


func play(sfx_name: String, pitch_jitter: float = 0.0) -> void:
	if not enabled:
		return
	if not streams.has(sfx_name):
		return
	var stream := streams[sfx_name] as AudioStream
	if stream == null:
		return
	var p: AudioStreamPlayer = players[next_player_idx]
	next_player_idx = (next_player_idx + 1) % players.size()
	p.stream = stream
	if pitch_jitter > 0.0:
		p.pitch_scale = 1.0 + rng.randf_range(-pitch_jitter, pitch_jitter)
	else:
		p.pitch_scale = 1.0
	p.play()


func play_pitched(sfx_name: String, pitch: float) -> void:
	if not enabled:
		return
	if not streams.has(sfx_name):
		return
	var stream := streams[sfx_name] as AudioStream
	if stream == null:
		return
	var p: AudioStreamPlayer = players[next_player_idx]
	next_player_idx = (next_player_idx + 1) % players.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.5, 2.2)
	p.play()
