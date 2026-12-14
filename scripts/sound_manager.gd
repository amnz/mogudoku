class_name SoundManager
extends Node

const BGM_VOLUME_DB: float = -9.5
const BGM_SILENT_DB: float = -48.0

var enabled: bool = true
var bgm_enabled: bool = true
var bgm_paused: bool = false
var current_bgm: String = ""
var desired_bgm: String = ""
var streams: Dictionary = {}
var bgm_streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var bgm_player_a: AudioStreamPlayer = null
var bgm_player_b: AudioStreamPlayer = null
var active_bgm_slot: int = 0
var bgm_fade_tween: Tween = null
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
	var bgm_paths: Dictionary[String, String] = {"home": "res://assets/bgm/home_meadow.ogg", "puzzle": "res://assets/bgm/puzzle_bossa.ogg"}
	for bgm_key in bgm_paths:
		var bgm_path = bgm_paths[bgm_key]
		if ResourceLoader.exists(bgm_path):
			var stream = load(bgm_path)
			if stream is AudioStreamOggVorbis:
				var ogg: AudioStreamOggVorbis = stream
				ogg.loop = true
			self.bgm_streams[bgm_key] = stream
	for _i in range(0, 6):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		self.add_child(p)
		self.players.append(p)
	self.bgm_player_a = AudioStreamPlayer.new()
	self.bgm_player_a.volume_db = BGM_SILENT_DB
	self.add_child(self.bgm_player_a)
	self.bgm_player_b = AudioStreamPlayer.new()
	self.bgm_player_b.volume_db = BGM_SILENT_DB
	self.add_child(self.bgm_player_b)


func _get_active_bgm_player() -> AudioStreamPlayer:
	return self.bgm_player_a if self.active_bgm_slot == 0 else self.bgm_player_b


func _get_inactive_bgm_player() -> AudioStreamPlayer:
	return self.bgm_player_b if self.active_bgm_slot == 0 else self.bgm_player_a


func play_bgm(bgm_name: String, fade_sec: float = 0.75) -> void:
	self.desired_bgm = bgm_name
	if not self.bgm_enabled:
		return
	if bgm_name == "":
		self.stop_bgm(fade_sec)
		return
	if not self.bgm_streams.has(bgm_name):
		return
	var stream: AudioStream = self.bgm_streams[bgm_name]
	if stream == null:
		return
	var active: AudioStreamPlayer = self._get_active_bgm_player()
	if self.current_bgm == bgm_name and active != null and active.playing:
		if not self.bgm_paused and active.stream_paused:
			active.stream_paused = false
		return
	if self.bgm_fade_tween != null and self.bgm_fade_tween.is_valid():
		self.bgm_fade_tween.kill()
		self.bgm_fade_tween = null
	var outgoing: AudioStreamPlayer = active
	var incoming: AudioStreamPlayer = self._get_inactive_bgm_player()
	if incoming == null:
		return
	self.active_bgm_slot = 1 if self.active_bgm_slot == 0 else 0
	self.current_bgm = bgm_name
	incoming.stop()
	incoming.stream = stream
	incoming.stream_paused = self.bgm_paused
	incoming.volume_db = -36.0 if fade_sec > 0.0 else BGM_VOLUME_DB
	incoming.play()
	if fade_sec <= 0.0:
		if outgoing != null and outgoing.playing:
			outgoing.stop()
			outgoing.volume_db = BGM_SILENT_DB
		return
	var tw: Tween = self.create_tween().set_parallel(true)
	self.bgm_fade_tween = tw
	tw.tween_property(incoming, "volume_db", BGM_VOLUME_DB, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if outgoing != null and outgoing.playing:
		var out_dur: float = maxf(0.15, fade_sec * 0.85)
		tw.tween_property(outgoing, "volume_db", BGM_SILENT_DB, out_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.finished.connect(func() -> void:
			if outgoing != self._get_active_bgm_player():
				outgoing.stop()
				outgoing.volume_db = BGM_SILENT_DB)


func stop_bgm(fade_sec: float = 0.28) -> void:
	self.current_bgm = ""
	if self.bgm_fade_tween != null and self.bgm_fade_tween.is_valid():
		self.bgm_fade_tween.kill()
		self.bgm_fade_tween = null
	if fade_sec <= 0.0:
		if self.bgm_player_a != null:
			self.bgm_player_a.stop()
			self.bgm_player_a.volume_db = BGM_SILENT_DB
		if self.bgm_player_b != null:
			self.bgm_player_b.stop()
			self.bgm_player_b.volume_db = BGM_SILENT_DB
		return
	var any_playing: bool = false
	var tw: Tween = self.create_tween().set_parallel(true)
	if self.bgm_player_a != null and self.bgm_player_a.playing:
		any_playing = true
		tw.tween_property(self.bgm_player_a, "volume_db", BGM_SILENT_DB, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if self.bgm_player_b != null and self.bgm_player_b.playing:
		any_playing = true
		tw.tween_property(self.bgm_player_b, "volume_db", BGM_SILENT_DB, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if not any_playing:
		tw.kill()
		return
	self.bgm_fade_tween = tw
	tw.finished.connect(func() -> void:
		if self.current_bgm == "":
			if self.bgm_player_a != null:
				self.bgm_player_a.stop()
				self.bgm_player_a.volume_db = BGM_SILENT_DB
			if self.bgm_player_b != null:
				self.bgm_player_b.stop()
				self.bgm_player_b.volume_db = BGM_SILENT_DB)


func set_bgm_enabled(on: bool) -> void:
	self.bgm_enabled = on
	if on:
		if self.desired_bgm != "":
			self.play_bgm(self.desired_bgm, 0.45)
	else:
		self.stop_bgm(0.25)


func set_bgm_paused(paused: bool) -> void:
	self.bgm_paused = paused
	if self.bgm_player_a != null:
		self.bgm_player_a.stream_paused = paused
	if self.bgm_player_b != null:
		self.bgm_player_b.stream_paused = paused


func ensure_bgm_playing() -> void:
	if not self.bgm_enabled or self.bgm_paused or self.desired_bgm == "":
		return
	var active: AudioStreamPlayer = self._get_active_bgm_player()
	if active == null or not active.playing or self.current_bgm != self.desired_bgm:
		self.play_bgm(self.desired_bgm, 0.45)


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
