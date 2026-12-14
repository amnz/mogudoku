class_name StatsManager
extends RefCounted

const SAVE_PATH: String = "user://mogudoku_stats.json"
const SESSION_PATH: String = "user://mogudoku_session.json"
const SESSION_SCHEMA_VERSION: int = 1
const TOTAL_STAGES: int = 30
const DAILY_RADIUS: int = 4
const FREE_RADII: Array[int] = [2, 3, 4, 5]

var data: Dictionary = {
	"settings": {
		"auto_x": false,
		"haptics": true,
		"sfx": true,
		"bgm": true,
		"last_hex_radius": 3,
		"seen_howto": false
	},
	"hex_sizes": {},
	"hex_stages": {},
	"hex_daily": {},
	"sizes": {},
	"stages": {},
	"daily": {}
}
var _cached_session: Dictionary = {}
var _session_loaded: bool = false


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		var parsed_dict: Dictionary = parsed
		if parsed_dict.has("settings") and typeof(parsed_dict["settings"]) == TYPE_DICTIONARY:
			var s_dict: Dictionary = parsed_dict["settings"]
			for k in s_dict:
				var v = s_dict[k]
				self.data["settings"][k] = v
		for section_key: String in ["hex_sizes", "hex_stages", "hex_daily", "sizes", "stages", "daily"]:
			if parsed_dict.has(section_key) and typeof(parsed_dict[section_key]) == TYPE_DICTIONARY:
				self.data[section_key] = parsed_dict[section_key]


func save_data() -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(self.data, "\t"))
	file.close()


func get_setting(key: String, default_val):
	return self.data["settings"].get(key, default_val)


func set_setting(key: String, val) -> void:
	self.data["settings"][key] = val
	self.save_data()


func has_any_hex_clear() -> bool:
	if not self.data["hex_stages"].is_empty():
		return true
	if not self.data["hex_daily"].is_empty():
		return true
	return self.data["hex_sizes"].values().any(func(st: Dictionary) -> bool: return int(st.get("clears", 0)) > 0)


func get_medal_progress() -> Dictionary[String, int]:
	var daily: int = self.get_daily_total_clears()
	var stars: int = self.get_stages_star_count()
	var progress: Dictionary[String, int] = {
		"clears": self.get_stages_cleared_count() + daily,
		"no_mistake": stars,
		"all_widths": 0,
		"daily": daily,
		"stars": stars,
		"moles": daily * (2 * DAILY_RADIUS + 1)
	}
	for radius: int in FREE_RADII:
		var record: Dictionary = self.data["hex_sizes"].get(str(radius), {})
		var clears: int = int(record.get("clears", 0))
		progress[width_medal_key(radius)] = clears
		progress[streak_medal_key(radius)] = _get_hex_best_streak(record)
		progress[current_streak_key(radius)] = int(record.get("no_mistake_streak", 0))
		progress["clears"] += clears
		progress["no_mistake"] += _get_hex_no_mistake_clears(record)
		progress["all_widths"] = clears if radius == FREE_RADII[0] else mini(progress["all_widths"], clears)
		progress["moles"] += clears * (2 * radius + 1)
	for stage_key in self.data["hex_stages"].keys():
		progress["moles"] += 2 * get_stage_radius(int(stage_key)) + 1
	for record in self.data["hex_daily"].values():
		if _is_daily_no_mistake(record):
			progress["no_mistake"] += 1
	return progress


static func width_medal_key(radius: int) -> String:
	return "width_%d" % [radius]


static func streak_medal_key(radius: int) -> String:
	return "streak_%d" % [radius]


static func current_streak_key(radius: int) -> String:
	return "current_streak_%d" % [radius]


static func get_medal_targets(group: String, progress: int, upcoming: int = 1) -> Array[int]:
	if group == "stars":
		return [5, 10, 20, TOTAL_STAGES]
	var targets: Array[int] = []
	if group == "clears":
		targets.append(1)
		if progress < 1:
			upcoming -= 1
			if upcoming == 0:
				return targets
	var factors: Array = [1, 5] if group == "moles" else [1, 2, 5]
	var scale: int = 100 if group == "moles" else 10
	while scale <= 1000000000000000000:
		for factor in factors:
			var target: int = scale * int(factor)
			targets.append(target)
			if target > progress:
				upcoming -= 1
				if upcoming == 0:
					return targets
		if scale == 1000000000000000000:
			break
		scale *= 10
	return targets


func get_hex_stats(radius: int) -> Dictionary:
	var key: String = str(radius)
	if not self.data["hex_sizes"].has(key):
		self.data["hex_sizes"][key] = {
			"best_time": -1.0,
			"clears": 0,
			"recent_times": [],
			"no_mistake_streak": 0,
			"best_streak": 0,
			"no_mistake_clears": 0
		}
	return self.data["hex_sizes"][key]


static func _get_hex_best_streak(record: Dictionary) -> int:
	return maxi(int(record.get("best_streak", 0)), int(record.get("no_mistake_streak", 0)))


static func _get_hex_no_mistake_clears(record: Dictionary) -> int:
	return int(record.get("no_mistake_clears", _get_hex_best_streak(record)))


func break_hex_streak(radius: int) -> void:
	var st: Dictionary = self.get_hex_stats(radius)
	if int(st.get("no_mistake_streak", 0)) > 0:
		st["no_mistake_clears"] = _get_hex_no_mistake_clears(st)
		st["best_streak"] = _get_hex_best_streak(st)
		st["no_mistake_streak"] = 0
		self.save_data()


func record_hex_clear(radius: int, elapsed: float, mistakes: int, hints_used: int = 0) -> Dictionary:
	var st: Dictionary = self.get_hex_stats(radius)
	var prev_best: float = float(st.get("best_time", -1.0))
	var is_new_best: bool = prev_best < 0.0 or elapsed < prev_best
	var diff: float = elapsed - prev_best if prev_best >= 0.0 else 0.0
	if is_new_best:
		st["best_time"] = elapsed
	st["clears"] = int(st.get("clears", 0)) + 1
	var recent: Array = st.get("recent_times", [])
	recent.append(elapsed)
	while recent.size() > 10:
		recent.pop_front()
	st["recent_times"] = recent
	st["no_mistake_clears"] = _get_hex_no_mistake_clears(st)
	st["best_streak"] = _get_hex_best_streak(st)
	var is_clean: bool = mistakes == 0 and hints_used == 0
	if is_clean:
		st["no_mistake_clears"] += 1
		st["no_mistake_streak"] = int(st.get("no_mistake_streak", 0)) + 1
		if int(st["no_mistake_streak"]) > int(st.get("best_streak", 0)):
			st["best_streak"] = st["no_mistake_streak"]
	else:
		st["no_mistake_streak"] = 0
	self.save_data()
	return {
		"is_new_best": is_new_best,
		"prev_best": prev_best,
		"diff": diff,
		"avg_recent": self.get_hex_average_recent(radius),
		"clears": int(st["clears"]),
		"streak": int(st["no_mistake_streak"])
	}


func get_hex_average_recent(radius: int) -> float:
	var st: Dictionary = self.get_hex_stats(radius)
	var recent: Array = st.get("recent_times", [])
	return (-1.0 if recent.is_empty() else float(recent.reduce(func(__acc, __x): return __acc + float(__x), 0.0)) / float(recent.size()))


static func get_stage_radius(stage_id: int) -> int:
	if stage_id <= 3:
		return 2
	elif stage_id <= 12:
		return 3
	elif stage_id <= 21:
		return 4
	else:
		return 5


static func get_stage_seed(stage_id: int) -> int:
	return 20261000 + stage_id * 104729


func get_stage_record(stage_id: int) -> Dictionary:
	return self.data["hex_stages"].get(str(stage_id), {})


func is_stage_cleared(stage_id: int) -> bool:
	return self.data["hex_stages"].has(str(stage_id))


func get_stages_cleared_count() -> int:
	return self.data["hex_stages"].size()


func get_stages_star_count() -> int:
	return self.data["hex_stages"].values().filter(func(rec: Dictionary) -> bool: return bool(rec.get("no_mistake", false))).size()


func record_stage_clear(stage_id: int, elapsed: float, mistakes: int, hints_used: int = 0) -> Dictionary:
	var key: String = str(stage_id)
	var prev_best: float = -1.0
	var prev_no_mistake: bool = false
	var clears: int = 0
	if self.data["hex_stages"].has(key):
		var old: Dictionary = self.data["hex_stages"][key]
		prev_best = float(old.get("best_time", -1.0))
		prev_no_mistake = bool(old.get("no_mistake", false))
		clears = int(old.get("clears", 0))
	var is_new_best: bool = prev_best < 0.0 or elapsed < prev_best
	var diff: float = elapsed - prev_best if prev_best >= 0.0 else 0.0
	var is_clean: bool = mistakes == 0 and hints_used == 0
	self.data["hex_stages"][key] = {
		"best_time": elapsed if is_new_best else prev_best,
		"clears": clears + 1,
		"no_mistake": prev_no_mistake or is_clean
	}
	self.save_data()
	return {
		"is_new_best": is_new_best,
		"prev_best": prev_best,
		"diff": diff,
		"cleared_count": self.get_stages_cleared_count(),
		"star_count": self.get_stages_star_count()
	}


static func make_date_key(year: int, month: int, day: int) -> String:
	return "%04d-%02d-%02d" % [year, month, day]


static func parse_date_key(date_key: String) -> Dictionary[String, int]:
	var parts: PackedStringArray = date_key.split("-")
	if parts.size() == 3:
		return {
			"year": int(parts[0]),
			"month": int(parts[1]),
			"day": int(parts[2])
		}
	var d: Dictionary = Time.get_date_dict_from_system()
	return {
		"year": int(d["year"]),
		"month": int(d["month"]),
		"day": int(d["day"])
	}


static func get_seed_for_date(year: int, month: int, day: int) -> int:
	return 30000000 + year * 10000 + month * 100 + day


static func get_days_in_month(year: int, month: int) -> int:
	match month:
		2:
			return 29 if year % 4 == 0 and year % 100 != 0 or year % 400 == 0 else 28
		4, 6, 9, 11:
			return 30
		_:
			return 31


static func get_weekday(year: int, month: int, day: int) -> int:
	var unix_t: int = Time.get_unix_time_from_datetime_dict({
		"year": year,
		"month": month,
		"day": day,
		"hour": 12,
		"minute": 0,
		"second": 0
	})
	var dt: Dictionary = Time.get_datetime_dict_from_unix_time(unix_t)
	return int(dt.get("weekday", 0))


static func get_today_key() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return make_date_key(int(d["year"]), int(d["month"]), int(d["day"]))


static func get_today_display() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%d/%d" % [int(d["month"]), int(d["day"])]


static func get_today_seed() -> int:
	var d: Dictionary = Time.get_date_dict_from_system()
	return get_seed_for_date(int(d["year"]), int(d["month"]), int(d["day"]))


func get_daily_record(date_key: String) -> Dictionary:
	return self.data["hex_daily"].get(date_key, {})


func is_today_daily_cleared() -> bool:
	return self.data["hex_daily"].has(get_today_key())


func get_daily_total_clears() -> int:
	return self.data["hex_daily"].size()


func get_month_clear_count(year: int, month: int) -> int:
	var prefix: String = "%04d-%02d-" % [year, month]
	return self.data["hex_daily"].keys().filter(func(k) -> bool: return str(k).begins_with(prefix)).size()


func get_daily_streak() -> int:
	var today_dict: Dictionary = Time.get_date_dict_from_system()
	var base_unix: int = Time.get_unix_time_from_datetime_dict({
		"year": int(today_dict["year"]),
		"month": int(today_dict["month"]),
		"day": int(today_dict["day"]),
		"hour": 12,
		"minute": 0,
		"second": 0
	})
	var start_offset: int = 0 if self.is_today_daily_cleared() else 1
	var streak: int = 0
	for day_back in range(start_offset, 3650):
		var dt: Dictionary = Time.get_datetime_dict_from_unix_time(base_unix - day_back * 86400)
		var k: String = make_date_key(int(dt["year"]), int(dt["month"]), int(dt["day"]))
		if self.data["hex_daily"].has(k):
			streak += 1
		else:
			break
	return streak


static func _is_daily_no_mistake(record: Dictionary) -> bool:
	return bool(record.get("no_mistake", int(record.get("mistakes", 1)) == 0))


func record_daily_clear(date_key: String, elapsed: float, mistakes: int, hints_used: int = 0) -> Dictionary:
	var prev_best: float = -1.0
	var prev_no_mistake: bool = false
	var was_first_clear: bool = not self.data["hex_daily"].has(date_key)
	if not was_first_clear:
		var old: Dictionary = self.data["hex_daily"][date_key]
		prev_best = float(old.get("time", -1.0))
		prev_no_mistake = _is_daily_no_mistake(old)
	var is_new_best: bool = prev_best < 0.0 or elapsed < prev_best
	var diff: float = elapsed - prev_best if prev_best >= 0.0 else 0.0
	var is_clean: bool = mistakes == 0 and hints_used == 0
	var best_no_mistake: bool = prev_no_mistake or is_clean
	if is_new_best or best_no_mistake and not prev_no_mistake:
		self.data["hex_daily"][date_key] = {
			"time": elapsed if is_new_best else prev_best,
			"mistakes": 0 if best_no_mistake else mistakes,
			"hints": 0 if best_no_mistake else hints_used,
			"no_mistake": best_no_mistake
		}
		self.save_data()
	return {
		"was_first_clear": was_first_clear,
		"is_new_best": is_new_best,
		"prev_best": prev_best,
		"diff": diff,
		"elapsed": elapsed,
		"mistakes": mistakes,
		"hints": hints_used,
		"date_key": date_key,
		"total_daily": self.get_daily_total_clears(),
		"daily_streak": self.get_daily_streak()
	}


static func format_time(sec: float) -> String:
	if sec < 0.0:
		return "--:--.-"
	var mins: int = int(sec) / 60
	var rem: float = sec - float(mins * 60)
	return "%02d:%04.1f" % [mins, rem]


static func format_time_short(sec: float) -> String:
	if sec < 0.0:
		return "--:--"
	var total: int = maxi(0, int(floorf(sec)))
	var mins: int = int(total) / 60
	var secs: int = total % 60
	return "%02d:%02d" % [mins, secs]


func load_session() -> Dictionary:
	if self._session_loaded:
		return self._cached_session
	self._session_loaded = true
	self._cached_session = {}
	if not FileAccess.file_exists(SESSION_PATH):
		return self._cached_session
	var file: FileAccess = FileAccess.open(SESSION_PATH, FileAccess.READ)
	if file == null:
		return self._cached_session
	var text: String = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return self._cached_session
	var d: Dictionary = parsed
	if not bool(d.get("active", false)) or int(d.get("version", 0)) != SESSION_SCHEMA_VERSION:
		return self._cached_session
	if not d.has("board") or typeof(d["board"]) != TYPE_DICTIONARY:
		return self._cached_session
	self._cached_session = d
	return self._cached_session


func has_saved_session() -> bool:
	return not self.load_session().is_empty()


func save_session(session: Dictionary) -> void:
	session["version"] = SESSION_SCHEMA_VERSION
	session["active"] = true
	self._cached_session = session
	self._session_loaded = true
	var file: FileAccess = FileAccess.open(SESSION_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(session))
	file.close()


func clear_session() -> void:
	var had: bool = self.has_saved_session()
	self._cached_session = {}
	self._session_loaded = true
	if not had and not FileAccess.file_exists(SESSION_PATH):
		return
	var file: FileAccess = FileAccess.open(SESSION_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"version": SESSION_SCHEMA_VERSION, "active": false}))
	file.close()


func reset_play_data() -> void:
	self.data["hex_sizes"] = {}
	self.data["hex_stages"] = {}
	self.data["hex_daily"] = {}
	self.data["sizes"] = {}
	self.data["stages"] = {}
	self.data["daily"] = {}
	self.data["settings"]["last_hex_radius"] = 3
	self.data["settings"]["seen_howto"] = false
	self.save_data()
	self.clear_session()
