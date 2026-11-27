class_name StatsManager
extends RefCounted

const SAVE_PATH := "user://mogudoku_stats.json"
const TOTAL_STAGES := 30

var data: Dictionary = {
	"settings": {
		"auto_x": false,
		"haptics": true,
		"sfx": true,
		"last_size": 8
	},
	"sizes": {},
	"stages": {},
	"daily": {}
}


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		var parsed_dict: Dictionary = parsed
		if parsed_dict.has("settings") and typeof(parsed_dict["settings"]) == TYPE_DICTIONARY:
			var s_dict: Dictionary = parsed_dict["settings"]
			for k in s_dict.keys():
				data["settings"][k] = s_dict[k]
		if parsed_dict.has("sizes") and typeof(parsed_dict["sizes"]) == TYPE_DICTIONARY:
			data["sizes"] = parsed_dict["sizes"]
		if parsed_dict.has("stages") and typeof(parsed_dict["stages"]) == TYPE_DICTIONARY:
			data["stages"] = parsed_dict["stages"]
		if parsed_dict.has("daily") and typeof(parsed_dict["daily"]) == TYPE_DICTIONARY:
			data["daily"] = parsed_dict["daily"]


func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func get_setting(key: String, default_val):
	return data["settings"].get(key, default_val)


func set_setting(key: String, val) -> void:
	data["settings"][key] = val
	save_data()


# --- FREE PLAY STATS ---
func get_size_stats(board_size: int) -> Dictionary:
	var key: String = str(board_size)
	if not data["sizes"].has(key):
		data["sizes"][key] = {
			"best_time": -1.0,
			"clears": 0,
			"recent_times": [],
			"no_mistake_streak": 0,
			"best_streak": 0
		}
	return data["sizes"][key]


func record_free_clear(board_size: int, elapsed: float, mistakes: int) -> Dictionary:
	var st: Dictionary = get_size_stats(board_size)
	var prev_best: float = float(st.get("best_time", -1.0))
	var is_new_best: bool = (prev_best < 0.0) or (elapsed < prev_best)
	var diff: float = 0.0
	if prev_best >= 0.0:
		diff = elapsed - prev_best

	if is_new_best:
		st["best_time"] = elapsed

	st["clears"] = int(st.get("clears", 0)) + 1

	var recent: Array = st.get("recent_times", [])
	recent.append(elapsed)
	while recent.size() > 10:
		recent.pop_front()
	st["recent_times"] = recent

	if mistakes == 0:
		st["no_mistake_streak"] = int(st.get("no_mistake_streak", 0)) + 1
		if int(st["no_mistake_streak"]) > int(st.get("best_streak", 0)):
			st["best_streak"] = st["no_mistake_streak"]
	else:
		st["no_mistake_streak"] = 0

	save_data()
	return {
		"is_new_best": is_new_best,
		"prev_best": prev_best,
		"diff": diff,
		"avg_recent": get_average_recent(board_size),
		"clears": int(st["clears"]),
		"streak": int(st["no_mistake_streak"])
	}


func get_average_recent(board_size: int) -> float:
	var st: Dictionary = get_size_stats(board_size)
	var recent: Array = st.get("recent_times", [])
	if recent.is_empty():
		return -1.0
	var total: float = 0.0
	for t in recent:
		total += float(t)
	return total / float(recent.size())


# --- STAGE MODE STATS ---
static func get_stage_size(stage_id: int) -> int:
	if stage_id <= 6:
		return 6
	elif stage_id <= 12:
		return 7
	elif stage_id <= 18:
		return 8
	elif stage_id <= 24:
		return 9
	return 10


static func get_stage_seed(stage_id: int) -> int:
	return 20260000 + stage_id * 104729


func get_stage_record(stage_id: int) -> Dictionary:
	var key: String = str(stage_id)
	if data["stages"].has(key):
		return data["stages"][key]
	return {}


func is_stage_cleared(stage_id: int) -> bool:
	return data["stages"].has(str(stage_id))


func get_stages_cleared_count() -> int:
	return data["stages"].size()


func record_stage_clear(stage_id: int, elapsed: float, mistakes: int) -> Dictionary:
	var key: String = str(stage_id)
	var prev_best: float = -1.0
	var prev_no_mistake: bool = false
	var clears: int = 0
	if data["stages"].has(key):
		var old: Dictionary = data["stages"][key]
		prev_best = float(old.get("best_time", -1.0))
		prev_no_mistake = bool(old.get("no_mistake", false))
		clears = int(old.get("clears", 0))

	var is_new_best: bool = (prev_best < 0.0) or (elapsed < prev_best)
	var diff: float = 0.0
	if prev_best >= 0.0:
		diff = elapsed - prev_best

	data["stages"][key] = {
		"best_time": elapsed if is_new_best else prev_best,
		"clears": clears + 1,
		"no_mistake": prev_no_mistake or (mistakes == 0)
	}
	save_data()
	return {
		"is_new_best": is_new_best,
		"prev_best": prev_best,
		"diff": diff,
		"cleared_count": get_stages_cleared_count()
	}


# --- DAILY MODE STATS ---
static func get_today_key() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


static func get_today_display() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%d/%d" % [int(d["month"]), int(d["day"])]


static func get_today_seed() -> int:
	var d: Dictionary = Time.get_date_dict_from_system()
	return int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])


func get_daily_record(date_key: String) -> Dictionary:
	if data["daily"].has(date_key):
		return data["daily"][date_key]
	return {}


func is_today_daily_cleared() -> bool:
	return data["daily"].has(get_today_key())


func get_daily_total_clears() -> int:
	return data["daily"].size()


func record_daily_clear(date_key: String, elapsed: float, mistakes: int) -> Dictionary:
	var prev_best: float = -1.0
	if data["daily"].has(date_key):
		var old: Dictionary = data["daily"][date_key]
		prev_best = float(old.get("time", -1.0))

	var is_new_best: bool = (prev_best < 0.0) or (elapsed < prev_best)
	var diff: float = 0.0
	if prev_best >= 0.0:
		diff = elapsed - prev_best

	if is_new_best:
		data["daily"][date_key] = {
			"time": elapsed,
			"mistakes": mistakes
		}
		save_data()

	return {
		"is_new_best": is_new_best,
		"prev_best": prev_best,
		"diff": diff,
		"total_daily": get_daily_total_clears()
	}


static func format_time(sec: float) -> String:
	if sec < 0.0:
		return "--:--.-"
	var mins: int = int(sec) / 60
	var rem: float = sec - float(mins * 60)
	return "%02d:%04.1f" % [mins, rem]
