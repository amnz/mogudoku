class_name SoundManager
extends Node

var enabled: bool = true
var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var next_player_idx: int = 0
var rng: RandomNumberGenerator = null


func _ready() -> void:
	self.rng = RandomNumberGenerator.new()
	self.rng.randomize()
	var sfx_names: Array[String] = ["tap_cross", "erase_cross", "mole_pop", "mole_hide", "error", "undo", "ui_click", "clear"]
	for sfx_name: String in sfx_names:
		var path: String = "res://assets/sfx/%s.wav" % [sfx_name]
		if ResourceLoader.exists(path):
			self.streams[sfx_name] = load(path)
	for _i in range(0, 6):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		self.add_child(p)
		self.players.append(p)


func play(sfx_name: String, pitch_jitter: float = 0.0) -> void:
	if not self.enabled:
		return
	if not self.streams.has(sfx_name):
		return
	var stream: AudioStream = self.streams[sfx_name]
	if stream == null:
		return
	var p: AudioStreamPlayer = self.players[self.next_player_idx]
	self.next_player_idx = (self.next_player_idx + 1) % self.players.size()
	p.stream = stream
	if pitch_jitter > 0.0:
		p.pitch_scale = 1.0 + self.rng.randf_range(-pitch_jitter, pitch_jitter)
	else:
		p.pitch_scale = 1.0
	p.play()


func play_pitched(sfx_name: String, pitch: float) -> void:
	if not self.enabled:
		return
	if not self.streams.has(sfx_name):
		return
	var stream: AudioStream = self.streams[sfx_name]
	if stream == null:
		return
	var p: AudioStreamPlayer = self.players[self.next_player_idx]
	self.next_player_idx = (self.next_player_idx + 1) % self.players.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.5, 2.2)
	p.play()
