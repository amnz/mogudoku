class_name HexBoardView
extends Control

signal state_changed(region_status: Array)
signal mistake_occurred()
signal correct_mole_placed(region_id: int)
signal puzzle_solved()
signal guide_axis_changed(axis_idx: int)
signal sfx_requested(sfx_name: String, pitch_jitter: float)
signal sfx_pitched_requested(sfx_name: String, pitch: float)

enum CellState { EMPTY = 0, CROSS = 1, MOLE = 2, WRONG_CROSS = 3 }

# High-separation cozy meadow palette (keep in sync with HexBoardGenerator.PALETTE_REF)
const PALETTE: Array[Color] = [
	Color("#F5A3B7"), # 0: Sakura Pink
	Color("#7DC4E8"), # 1: Sky Blue
	Color("#8FD18E"), # 2: Fresh Meadow Green
	Color("#F7D46B"), # 3: Sunny Honey Yellow
	Color("#C3A6E8"), # 4: Soft Lavender
	Color("#F5A875"), # 5: Warm Apricot Orange
	Color("#6EC9BD"), # 6: Mint Turquoise
	Color("#8E9FE8"), # 7: Periwinkle Indigo
	Color("#E67E7E"), # 8: Terracotta Coral Red
	Color("#C9D977"), # 9: Lime Moss
	Color("#D6B494"), # 10: Warm Biscuit Sand
]

# Grass growth direction / silhouette per palette index so close hues remain doubly distinct:
# 0 = upright tuft (\|/), 1 = lean right (///), 2 = lean left (\\\),
# 3 = round clover leaves, 4 = wide V sprig, 5 = twin outward arch
const GRASS_STYLE_BY_COLOR: Array[int] = [
	1, # 0: Sakura Pink      -> lean right (opposite of Coral Red)
	1, # 1: Sky Blue         -> lean right (opposite of Periwinkle)
	0, # 2: Fresh Green      -> upright tuft (distinct from Lime clover & Mint wide-V)
	0, # 3: Honey Yellow     -> upright tuft
	3, # 4: Soft Lavender    -> round clover
	4, # 5: Warm Apricot     -> wide V sprig
	4, # 6: Mint Turquoise   -> wide V sprig
	2, # 7: Periwinkle       -> lean left (opposite of Sky Blue)
	2, # 8: Coral Red        -> lean left (opposite of Sakura Pink)
	3, # 9: Lime Moss        -> round clover (distinct from Fresh Green)
	5, # 10: Biscuit Sand    -> twin outward arch
]

# Pentatonic-ish upward pitch steps for swipe combos & domino waves
const COMBO_PITCHES: Array[float] = [
	0.96, 1.02, 1.08, 1.15, 1.22, 1.30, 1.38, 1.47, 1.56, 1.65
]

const ERROR_COLOR := Color("#E55353")
const GUIDE_BTN_BG := Color("#FFFFFF")
const GUIDE_BTN_ACTIVE := Color("#5A9E8F")
const GUIDE_ICON_DARK := Color("#4A352B")
const LONG_PRESS_DURATION := 0.26
const LONG_PRESS_VISUAL_START := 0.06
const DRAG_THRESHOLD := 12.0
const SQRT3 := 1.7320508075688772

# Precomputed unit pointy-top hex vertices (angles -30, 30, 90, 150, 210, 270 deg)
const UNIT_HEX: Array[Vector2] = [
	Vector2(0.8660254038, -0.5),
	Vector2(0.8660254038, 0.5),
	Vector2(0.0, 1.0),
	Vector2(-0.8660254038, 0.5),
	Vector2(-0.8660254038, -0.5),
	Vector2(0.0, -1.0),
]

const HEX_DIRS: Array[Vector2i] = [
	Vector2i(1, 0),   # edge 0 (east)         -> vertices 0..1
	Vector2i(0, 1),   # edge 1 (bottom-right) -> vertices 1..2
	Vector2i(-1, 1),  # edge 2 (bottom-left)  -> vertices 2..3
	Vector2i(-1, 0),  # edge 3 (west)         -> vertices 3..4
	Vector2i(0, -1),  # edge 4 (top-left)     -> vertices 4..5
	Vector2i(1, -1),  # edge 5 (top-right)    -> vertices 5..0
]

var tex_mole_happy: Texture2D
var tex_mole_panic: Texture2D
var tex_dirt_mound: Texture2D

# Separate static terrain layer & 60fps dynamic layer (moles/particles/ripples)
var _terrain_canvas: Control
var _dynamic_canvas: Control

var hex_radius: int = 3
var num_moles: int = 7
var coords: Array[Vector2i] = []
var coord_to_id: Dictionary = {}
var regions: Array[int] = []
var solution_set: Dictionary = {}
var states: Array[int] = []
var conflicts: Array[bool] = []
var cell_scales: Array[float] = []
var cell_bounce_v: Array[float] = []
var cell_reveal_delay: Array[float] = []
var undo_stack: Array = []

# Geometry cache (rebuilt only on setup_board / resize -> zero trig/dict work per frame!)
var cached_hex_size: float = 24.0
var cached_origin: Vector2 = Vector2.ZERO
var cached_centers: PackedVector2Array = PackedVector2Array()
var cached_fill_polys: Array[PackedVector2Array] = []
var cached_bevel_top: Array[PackedVector2Array] = []
var cached_bevel_bot: Array[PackedVector2Array] = []
var cached_lip_polys: Array[PackedVector2Array] = []
var cached_lip_rids: PackedInt32Array = PackedInt32Array()
var cached_inner_edges: PackedVector2Array = PackedVector2Array()
var cached_region_edges: PackedVector2Array = PackedVector2Array()
var cached_outer_edges: PackedVector2Array = PackedVector2Array()
var cached_axis_rails: Array = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
var cached_top_hi_cols: Array[Color] = []
var cached_bot_sh_cols: Array[Color] = []
var cached_pit_cols: Array[Color] = []
var cached_rock_pit_cols: Array[Color] = []
var cached_grass_dark_cols: Array[Color] = []
var cached_grass_hi_cols: Array[Color] = []
var cached_trampled_cols: Array[Color] = []
var cached_lip_cols: Array[Color] = []

var auto_x_enabled: bool = false
var haptics_enabled: bool = true
var is_solved: bool = false
var is_input_locked: bool = false

# Toggled direction guide (-1 = OFF, 0 = q ↘, 1 = s ↙, 2 = r ↔)
var active_guide_axis: int = -1

var pointer_down: bool = false
var pointer_start_pos: Vector2 = Vector2.ZERO
var last_drag_pos: Vector2 = Vector2.ZERO
var active_cell: int = -1
var press_elapsed: float = 0.0
var is_dragging: bool = false
var drag_target_state: int = CellState.CROSS
var long_press_triggered: bool = false
var current_stroke_undo: Array = []
var stroke_visited: Dictionary = {}
var stroke_combo_idx: int = 0

var domino_sfx_queue: Array = []
var wrong_flash_cell: int = -1
var wrong_flash_timer: float = 0.0
var particles: Array = []
var ripples: Array = []
var board_flash_alpha: float = 0.0
var pulse_time: float = 0.0
var win_wave_time: float = -1.0

var terrain_dirty: bool = true
var dynamic_dirty: bool = true


func _ready() -> void:
	if _terrain_canvas != null:
		return
	tex_mole_happy = load("res://assets/mole_happy.png")
	tex_mole_panic = load("res://assets/mole_panic.png")
	tex_dirt_mound = load("res://assets/dirt_mound.png")
	mouse_filter = Control.MOUSE_FILTER_STOP

	_precompute_color_tables()

	_terrain_canvas = Control.new()
	_terrain_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_terrain_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_terrain_canvas.draw.connect(_draw_terrain.bind(_terrain_canvas))
	add_child(_terrain_canvas)

	_dynamic_canvas = Control.new()
	_dynamic_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dynamic_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dynamic_canvas.draw.connect(_draw_dynamic.bind(_dynamic_canvas))
	add_child(_dynamic_canvas)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not coords.is_empty():
		_rebuild_geometry_cache()
		_mark_all_dirty()


func _precompute_color_tables() -> void:
	cached_top_hi_cols.clear()
	cached_bot_sh_cols.clear()
	cached_pit_cols.clear()
	cached_rock_pit_cols.clear()
	cached_grass_dark_cols.clear()
	cached_grass_hi_cols.clear()
	cached_trampled_cols.clear()
	cached_lip_cols.clear()
	for base_col: Color in PALETTE:
		var hi: Color = base_col.lightened(0.34)
		hi.a = 0.78
		cached_top_hi_cols.append(hi)

		var sh: Color = base_col.darkened(0.24)
		sh.a = 0.65
		cached_bot_sh_cols.append(sh)

		cached_pit_cols.append(base_col.lerp(Color("#C9BEB2"), 0.44).darkened(0.14))
		cached_rock_pit_cols.append(base_col.lerp(Color("#BFB3A6"), 0.52).darkened(0.18))
		cached_grass_dark_cols.append(base_col.darkened(0.23))
		cached_grass_hi_cols.append(base_col.lightened(0.42))
		cached_trampled_cols.append(base_col.lerp(Color("#7A685A"), 0.38))
		cached_lip_cols.append(base_col.darkened(0.22))


func toggle_guide_axis(axis_idx: int) -> int:
	if active_guide_axis == axis_idx:
		active_guide_axis = -1
	else:
		active_guide_axis = axis_idx
	sfx_requested.emit("ui_click", 0.04)
	guide_axis_changed.emit(active_guide_axis)
	_mark_terrain_dirty()
	return active_guide_axis


static func draw_guide_arrow_icon(ctrl: Control, axis_idx: int, is_active: bool) -> void:
	var c: Vector2 = ctrl.size * 0.5
	var col: Color = Color.WHITE if is_active else GUIDE_ICON_DARK
	var dir: Vector2
	if axis_idx == 0:
		# q-axis: top-left to bottom-right (60 deg down-right)
		dir = Vector2(0.5, 0.8660254).normalized()
	elif axis_idx == 1:
		# s-axis: top-right to bottom-left (60 deg down-left)
		dir = Vector2(-0.5, 0.8660254).normalized()
	else:
		# r-axis: horizontal left-right
		dir = Vector2(1.0, 0.0)

	var perp := Vector2(-dir.y, dir.x)
	var half_len: float = 9.5
	var p_start: Vector2 = c - dir * half_len
	var p_end: Vector2 = c + dir * half_len
	ctrl.draw_line(p_start, p_end, col, 2.6, true)

	var head_len: float = 5.4
	var wing: float = 4.4
	ctrl.draw_line(p_end, p_end - dir * head_len + perp * wing, col, 2.4, true)
	ctrl.draw_line(p_end, p_end - dir * head_len - perp * wing, col, 2.4, true)
	if axis_idx == 2:
		ctrl.draw_line(p_start, p_start + dir * head_len + perp * wing, col, 2.4, true)
		ctrl.draw_line(p_start, p_start + dir * head_len - perp * wing, col, 2.4, true)

	var rail_col := Color(col.r, col.g, col.b, 0.45)
	var rail_off: float = 7.2
	var rail_half: float = 6.2
	ctrl.draw_line(c + perp * rail_off - dir * rail_half, c + perp * rail_off + dir * rail_half, rail_col, 1.6, true)
	ctrl.draw_line(c - perp * rail_off - dir * rail_half, c - perp * rail_off + dir * rail_half, rail_col, 1.6, true)


func setup_board(puzzle: Dictionary) -> void:
	if cached_grass_dark_cols.is_empty():
		_precompute_color_tables()
	hex_radius = int(puzzle.get("radius", 3))
	num_moles = int(puzzle.get("size", 2 * hex_radius + 1))

	coords = []
	coord_to_id.clear()
	for v_var in puzzle.get("coords", []):
		var v: Vector2i = v_var
		coord_to_id[v] = coords.size()
		coords.append(v)

	regions = []
	for r_var in puzzle.get("regions", []):
		regions.append(int(r_var))

	solution_set.clear()
	for cid_var in puzzle.get("solution", []):
		solution_set[int(cid_var)] = true

	var m: int = coords.size()
	states = []
	conflicts = []
	cell_scales = []
	cell_bounce_v = []
	cell_reveal_delay = []
	states.resize(m)
	conflicts.resize(m)
	cell_scales.resize(m)
	cell_bounce_v.resize(m)
	cell_reveal_delay.resize(m)
	states.fill(CellState.EMPTY)
	conflicts.fill(false)
	cell_scales.fill(1.0)
	cell_bounce_v.fill(0.0)
	cell_reveal_delay.fill(0.0)

	undo_stack.clear()
	domino_sfx_queue.clear()
	particles.clear()
	ripples.clear()
	board_flash_alpha = 0.0
	wrong_flash_cell = -1
	wrong_flash_timer = 0.0
	active_guide_axis = -1
	is_solved = false
	is_input_locked = false
	pointer_down = false
	active_cell = -1
	stroke_combo_idx = 0
	win_wave_time = -1.0

	_rebuild_geometry_cache()
	guide_axis_changed.emit(active_guide_axis)
	_emit_region_status()
	_mark_all_dirty()


func _mark_terrain_dirty() -> void:
	terrain_dirty = true
	if _terrain_canvas != null:
		_terrain_canvas.queue_redraw()


func _mark_dynamic_dirty() -> void:
	dynamic_dirty = true
	if _dynamic_canvas != null:
		_dynamic_canvas.queue_redraw()


func _mark_all_dirty() -> void:
	_mark_terrain_dirty()
	_mark_dynamic_dirty()


func _process(delta: float) -> void:
	if coords.is_empty():
		return

	var need_terrain: bool = false
	var need_dynamic: bool = false
	pulse_time += delta

	# Only redraw the lightweight dynamic layer (~11 moles) for living idle breathing
	if _has_any_mole() or _has_any_conflict():
		need_dynamic = true

	if wrong_flash_timer > 0.0:
		wrong_flash_timer -= delta
		if wrong_flash_timer <= 0.0:
			wrong_flash_cell = -1
			need_terrain = true
		need_dynamic = true

	# Domino auto-trample wave timers
	for i in range(coords.size()):
		if cell_reveal_delay[i] > 0.0:
			cell_reveal_delay[i] -= delta
			if cell_reveal_delay[i] <= 0.0:
				cell_reveal_delay[i] = 0.0
				if states[i] == CellState.CROSS:
					cell_scales[i] = 0.35
					cell_bounce_v[i] = 11.5
					_spawn_grass_puff(i, 3)
					need_terrain = true
					need_dynamic = true

	if not domino_sfx_queue.is_empty():
		for i in range(domino_sfx_queue.size() - 1, -1, -1):
			var item: Dictionary = domino_sfx_queue[i]
			item["delay"] = float(item["delay"]) - delta
			if float(item["delay"]) <= 0.0:
				sfx_pitched_requested.emit("tap_cross", float(item["pitch"]))
				domino_sfx_queue.remove_at(i)

	if pointer_down and not is_dragging and not long_press_triggered and not is_solved and not is_input_locked:
		if active_cell >= 0 and states[active_cell] != CellState.WRONG_CROSS:
			press_elapsed += delta
			if press_elapsed >= LONG_PRESS_VISUAL_START:
				need_dynamic = true
			if press_elapsed >= LONG_PRESS_DURATION:
				long_press_triggered = true
				_trigger_long_press(active_cell)
				need_terrain = true
				need_dynamic = true

	for i in range(coords.size()):
		var sc: float = cell_scales[i]
		var vel: float = cell_bounce_v[i]
		if absf(sc - 1.0) > 0.002 or absf(vel) > 0.002:
			var force: float = (1.0 - sc) * 260.0
			vel = (vel + force * delta) * exp(-14.0 * delta)
			sc += vel * delta
			cell_scales[i] = sc
			cell_bounce_v[i] = vel
			if states[i] == CellState.MOLE:
				need_dynamic = true
			else:
				need_terrain = true
		else:
			cell_scales[i] = 1.0
			cell_bounce_v[i] = 0.0

	if not particles.is_empty():
		need_dynamic = true
		for i in range(particles.size() - 1, -1, -1):
			var p: Dictionary = particles[i]
			p["life"] = float(p["life"]) - delta
			if float(p["life"]) <= 0.0:
				particles.remove_at(i)
				continue
			var vel_v: Vector2 = p["vel"]
			vel_v.y += float(p["gravity"]) * delta
			p["vel"] = vel_v
			p["pos"] = (p["pos"] as Vector2) + vel_v * delta
			p["rot"] = float(p["rot"]) + float(p["rot_speed"]) * delta

	if not ripples.is_empty():
		need_dynamic = true
		for i in range(ripples.size() - 1, -1, -1):
			var rp: Dictionary = ripples[i]
			rp["t"] = float(rp["t"]) + delta
			if float(rp["t"]) >= float(rp["dur"]):
				ripples.remove_at(i)

	if board_flash_alpha > 0.0:
		board_flash_alpha = maxf(0.0, board_flash_alpha - delta * 2.2)
		need_dynamic = true

	if win_wave_time >= 0.0:
		win_wave_time += delta
		need_dynamic = true

	if need_terrain:
		_mark_terrain_dirty()
	if need_dynamic:
		_mark_dynamic_dirty()


func _gui_input(event: InputEvent) -> void:
	if is_solved or is_input_locked or coords.is_empty():
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var rcid: int = _pos_to_cell(mb.position, false)
			if rcid >= 0:
				_trigger_long_press(rcid)
				accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var cid: int = _pos_to_cell(mb.position, false)
				if cid < 0:
					return
				pointer_down = true
				pointer_start_pos = mb.position
				last_drag_pos = mb.position
				active_cell = cid
				press_elapsed = 0.0
				is_dragging = false
				long_press_triggered = false
				current_stroke_undo = []
				stroke_visited = {}
				stroke_combo_idx = 0
				accept_event()
			else:
				if pointer_down:
					if not is_dragging and not long_press_triggered:
						_trigger_tap(active_cell)
					elif is_dragging and not current_stroke_undo.is_empty():
						undo_stack.append(current_stroke_undo)
						_emit_region_status()
					pointer_down = false
					is_dragging = false
					active_cell = -1
					stroke_combo_idx = 0
					_mark_dynamic_dirty()
					accept_event()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if pointer_down and not long_press_triggered:
			var dist: float = mm.position.distance_to(pointer_start_pos)
			if not is_dragging and dist >= DRAG_THRESHOLD:
				is_dragging = true
				var start_state: int = states[active_cell]
				if start_state == CellState.CROSS:
					drag_target_state = CellState.EMPTY
				else:
					drag_target_state = CellState.CROSS
				_apply_drag_to_cell(active_cell)
				last_drag_pos = pointer_start_pos

			if is_dragging:
				_apply_drag_segment(last_drag_pos, mm.position)
				last_drag_pos = mm.position
			accept_event()


func _trigger_tap(cid: int) -> void:
	var cur: int = states[cid]
	if cur == CellState.MOLE or cur == CellState.WRONG_CROSS:
		cell_bounce_v[cid] = 6.5
		sfx_requested.emit("ui_click", 0.05)
		_mark_all_dirty()
		return
	var next_state: int = CellState.CROSS if cur == CellState.EMPTY else CellState.EMPTY
	undo_stack.append([{"cid": cid, "prev": cur}])
	states[cid] = next_state
	cell_reveal_delay[cid] = 0.0
	if next_state == CellState.CROSS:
		cell_scales[cid] = 0.42
		cell_bounce_v[cid] = 9.0
		_spawn_grass_puff(cid, 4)
		sfx_requested.emit("tap_cross", 0.05)
	else:
		cell_scales[cid] = 0.85
		cell_bounce_v[cid] = 5.5
		sfx_requested.emit("erase_cross", 0.05)
	_emit_region_status()
	_mark_all_dirty()


func _apply_drag_segment(from_pos: Vector2, to_pos: Vector2) -> void:
	var seg_len: float = from_pos.distance_to(to_pos)
	var step_px: float = 6.0
	var steps: int = maxi(1, int(ceilf(seg_len / step_px)))
	for s in range(1, steps + 1):
		var t: float = float(s) / float(steps)
		var pt: Vector2 = from_pos.lerp(to_pos, t)
		var cid: int = _pos_to_cell(pt, true)
		if cid >= 0:
			active_cell = cid
			_apply_drag_to_cell(cid)


func _apply_drag_to_cell(cid: int) -> void:
	if stroke_visited.has(cid):
		return
	stroke_visited[cid] = true
	var cur: int = states[cid]
	if cur == CellState.MOLE or cur == CellState.WRONG_CROSS:
		return
	if cur != drag_target_state:
		current_stroke_undo.append({"cid": cid, "prev": cur})
		states[cid] = drag_target_state
		cell_reveal_delay[cid] = 0.0
		var pitch: float = COMBO_PITCHES[mini(stroke_combo_idx, COMBO_PITCHES.size() - 1)]
		stroke_combo_idx += 1
		if drag_target_state == CellState.CROSS:
			cell_scales[cid] = 0.42
			cell_bounce_v[cid] = 8.5
			_spawn_grass_puff(cid, 3)
			sfx_pitched_requested.emit("tap_cross", pitch)
		else:
			cell_scales[cid] = 0.88
			cell_bounce_v[cid] = 4.5
			sfx_pitched_requested.emit("erase_cross", pitch)
		_mark_all_dirty()


func _trigger_long_press(cid: int) -> void:
	var cur: int = states[cid]
	if cur == CellState.WRONG_CROSS:
		return

	var changes: Array = []

	if cur == CellState.MOLE:
		changes.append({"cid": cid, "prev": cur})
		states[cid] = CellState.EMPTY
		_spawn_dirt_burst(cid, 7)
		_vibrate(16, 110)
		sfx_requested.emit("mole_hide", 0.05)
	else:
		if not solution_set.is_empty() and not solution_set.has(cid):
			wrong_flash_cell = cid
			wrong_flash_timer = 0.40
			states[cid] = CellState.WRONG_CROSS
			cell_reveal_delay[cid] = 0.0
			cell_scales[cid] = 0.28
			cell_bounce_v[cid] = 14.0
			_spawn_rock_chips(cid, 10)
			mistake_occurred.emit()
			_vibrate(55, 255)
			sfx_requested.emit("error", 0.0)
			_emit_region_status()
			_mark_all_dirty()
			return

		changes.append({"cid": cid, "prev": cur})
		states[cid] = CellState.MOLE
		cell_reveal_delay[cid] = 0.0
		cell_scales[cid] = 0.22
		cell_bounce_v[cid] = 16.5
		_spawn_dirt_burst(cid, 12)
		_vibrate(30, 200)

		if auto_x_enabled:
			var v: Vector2i = coords[cid]
			var q: int = v.x
			var r: int = v.y
			var s: int = -q - r
			var rid: int = regions[cid]
			var scheduled_dists: Dictionary = {}
			for i in range(coords.size()):
				if i == cid or states[i] != CellState.EMPTY:
					continue
				var v2: Vector2i = coords[i]
				var s2: int = -v2.x - v2.y
				var same_axis: bool = (v2.x == q or v2.y == r or s2 == s)
				var same_reg: bool = (regions[i] == rid)
				if same_axis or same_reg:
					changes.append({"cid": i, "prev": CellState.EMPTY})
					states[i] = CellState.CROSS
					var hdist: int = maxi(absi(v2.x - q), maxi(absi(v2.y - r), absi(s2 - s)))
					var delay_sec: float = float(hdist) * 0.042
					cell_reveal_delay[i] = delay_sec
					if not scheduled_dists.has(hdist):
						scheduled_dists[hdist] = true
						var p_idx: int = clampi(hdist - 1, 0, COMBO_PITCHES.size() - 1)
						domino_sfx_queue.append({
							"delay": delay_sec,
							"pitch": COMBO_PITCHES[p_idx]
						})

	undo_stack.append(changes)
	var had_new_conflict: bool = _update_conflicts()
	if states[cid] == CellState.MOLE:
		if had_new_conflict:
			mistake_occurred.emit()
			_vibrate(48, 240)
			sfx_requested.emit("error", 0.0)
		else:
			sfx_requested.emit("mole_pop", 0.05)
			_spawn_correct_ripple(cid, regions[cid])
			board_flash_alpha = 0.18
			correct_mole_placed.emit(regions[cid])
	_emit_region_status()
	_check_win()
	_mark_all_dirty()


func undo() -> bool:
	if undo_stack.is_empty() or is_solved:
		return false
	var changes: Array = undo_stack.pop_back()
	domino_sfx_queue.clear()
	for i in range(changes.size() - 1, -1, -1):
		var item: Dictionary = changes[i]
		var cid: int = int(item["cid"])
		if states[cid] == CellState.WRONG_CROSS:
			continue
		states[cid] = int(item["prev"])
		cell_reveal_delay[cid] = 0.0
		cell_scales[cid] = 0.8
		cell_bounce_v[cid] = 5.0
	sfx_requested.emit("undo", 0.04)
	_update_conflicts()
	_emit_region_status()
	_mark_all_dirty()
	return true


func clear_normal_crosses() -> bool:
	if is_solved or coords.is_empty():
		return false
	var changes: Array = []
	for i in range(coords.size()):
		if states[i] == CellState.CROSS:
			changes.append({"cid": i, "prev": CellState.CROSS})
			states[i] = CellState.EMPTY
			cell_reveal_delay[i] = 0.0
	if changes.is_empty():
		return false
	domino_sfx_queue.clear()
	undo_stack.append(changes)
	sfx_requested.emit("erase_cross", 0.04)
	_emit_region_status()
	_mark_all_dirty()
	return true


func can_undo() -> bool:
	return not undo_stack.is_empty() and not is_solved


func _update_conflicts() -> bool:
	var moles: Array[int] = []
	for i in range(coords.size()):
		conflicts[i] = false
		if states[i] == CellState.MOLE:
			moles.append(i)

	var any_conflict: bool = false
	for i in range(moles.size()):
		for j in range(i + 1, moles.size()):
			var a: int = moles[i]
			var b: int = moles[j]
			if _cells_share_constraint(a, b):
				conflicts[a] = true
				conflicts[b] = true
				any_conflict = true
	return any_conflict


func _cells_share_constraint(a: int, b: int) -> bool:
	if a == b:
		return false
	var va: Vector2i = coords[a]
	var vb: Vector2i = coords[b]
	var sa: int = -va.x - va.y
	var sb: int = -vb.x - vb.y
	return va.x == vb.x or va.y == vb.y or sa == sb or regions[a] == regions[b]


func _has_any_conflict() -> bool:
	for c: bool in conflicts:
		if c:
			return true
	return false


func _has_any_mole() -> bool:
	for st: int in states:
		if st == CellState.MOLE:
			return true
	return false


func _emit_region_status() -> void:
	var status: Array = []
	status.resize(num_moles)
	status.fill(0)
	for i in range(coords.size()):
		if states[i] == CellState.MOLE:
			var rid: int = regions[i]
			if conflicts[i]:
				status[rid] = 2
			elif status[rid] != 2:
				status[rid] = 1
	state_changed.emit(status)


func _check_win() -> void:
	if _has_any_conflict():
		return
	var mole_count: int = 0
	for st: int in states:
		if st == CellState.MOLE:
			mole_count += 1
	if mole_count == num_moles:
		is_solved = true
		win_wave_time = 0.0
		_spawn_confetti()
		_vibrate(75, 255)
		sfx_requested.emit("clear", 0.0)
		puzzle_solved.emit()


func _vibrate(ms: int, amplitude: int = -1) -> void:
	if haptics_enabled:
		HapticsHelper.vibrate(ms, amplitude)


# ==============================================================================
# HEX GEOMETRY & PRECOMPUTED CACHE
# ==============================================================================
func _rebuild_geometry_cache() -> void:
	if coords.is_empty():
		return

	var pad: float = 6.0
	var avail_w: float = maxf(10.0, size.x - pad * 2.0)
	var avail_h: float = maxf(10.0, size.y - pad * 2.0)
	var d: float = float(2 * hex_radius + 1)
	var by_w: float = avail_w / (SQRT3 * d)
	var by_h: float = avail_h / float(3 * hex_radius + 2)
	cached_hex_size = minf(by_w, by_h)
	cached_origin = size * 0.5

	var h: float = cached_hex_size
	var fill_rad: float = h + 0.45
	var bevel_rad: float = h * 0.88
	var m: int = coords.size()

	cached_centers.resize(m)
	cached_fill_polys.clear()
	cached_bevel_top.clear()
	cached_bevel_bot.clear()
	cached_lip_polys.clear()
	cached_lip_rids = PackedInt32Array()

	var inner_edges := PackedVector2Array()
	var region_edges := PackedVector2Array()
	var outer_edges := PackedVector2Array()
	var rail_q := PackedVector2Array()
	var rail_s := PackedVector2Array()
	var rail_r := PackedVector2Array()

	for i in range(m):
		var v: Vector2i = coords[i]
		var cx: float = cached_origin.x + h * SQRT3 * (float(v.x) + float(v.y) * 0.5)
		var cy: float = cached_origin.y + h * 1.5 * float(v.y)
		var center := Vector2(cx, cy)
		cached_centers[i] = center

		var fp := PackedVector2Array()
		fp.resize(6)
		for k in range(6):
			fp[k] = center + UNIT_HEX[k] * fill_rad
		cached_fill_polys.append(fp)

		var bt := PackedVector2Array([
			center + UNIT_HEX[3] * bevel_rad,
			center + UNIT_HEX[4] * bevel_rad,
			center + UNIT_HEX[5] * bevel_rad,
			center + UNIT_HEX[0] * bevel_rad,
		])
		cached_bevel_top.append(bt)

		var bb := PackedVector2Array([
			center + UNIT_HEX[0] * bevel_rad,
			center + UNIT_HEX[1] * bevel_rad,
			center + UNIT_HEX[2] * bevel_rad,
			center + UNIT_HEX[3] * bevel_rad,
		])
		cached_bevel_bot.append(bb)

		# Only cells missing a lower neighbor need the bottom 3D lip polygon
		var has_br: bool = coord_to_id.has(v + HEX_DIRS[1])
		var has_bl: bool = coord_to_id.has(v + HEX_DIRS[2])
		if not has_br or not has_bl:
			var lp := PackedVector2Array()
			lp.resize(6)
			var lip_c: Vector2 = center + Vector2(0.0, 4.0)
			for k in range(6):
				lp[k] = lip_c + UNIT_HEX[k] * fill_rad
			cached_lip_polys.append(lp)
			cached_lip_rids.append(regions[i])

		# Precompute all edge batches (region borders, inner grid, outer border, 3 axis rails)
		var rid: int = regions[i]
		var s: int = -v.x - v.y
		for dir_idx in range(6):
			var nv: Vector2i = v + HEX_DIRS[dir_idx]
			var p1: Vector2 = center + UNIT_HEX[dir_idx] * h
			var p2: Vector2 = center + UNIT_HEX[(dir_idx + 1) % 6] * h
			if coord_to_id.has(nv):
				var nid: int = int(coord_to_id[nv])
				if nid > i:
					if regions[nid] == rid:
						inner_edges.append(p1)
						inner_edges.append(p2)
					else:
						region_edges.append(p1)
						region_edges.append(p2)

					var ns: int = -nv.x - nv.y
					if nv.x != v.x:
						rail_q.append(p1)
						rail_q.append(p2)
					if ns != s:
						rail_s.append(p1)
						rail_s.append(p2)
					if nv.y != v.y:
						rail_r.append(p1)
						rail_r.append(p2)
			else:
				outer_edges.append(p1)
				outer_edges.append(p2)
				# Also include outer perimeter in each axis rail so lanes close cleanly at the ends
				rail_q.append(p1)
				rail_q.append(p2)
				rail_s.append(p1)
				rail_s.append(p2)
				rail_r.append(p1)
				rail_r.append(p2)

	cached_inner_edges = inner_edges
	cached_region_edges = region_edges
	cached_outer_edges = outer_edges
	cached_axis_rails = [rail_q, rail_s, rail_r]


func _cell_center(cid: int) -> Vector2:
	if cid >= 0 and cid < cached_centers.size():
		return cached_centers[cid]
	var h: float = cached_hex_size
	var v: Vector2i = coords[cid]
	return cached_origin + Vector2(h * SQRT3 * (float(v.x) + float(v.y) * 0.5), h * 1.5 * float(v.y))


func _pos_to_cell(pos: Vector2, tighten_for_drag: bool) -> int:
	if coords.is_empty():
		return -1
	var h: float = cached_hex_size
	if h <= 0.1:
		return -1
	var local: Vector2 = pos - cached_origin
	var fq: float = (SQRT3 / 3.0 * local.x - 1.0 / 3.0 * local.y) / h
	var fr: float = (2.0 / 3.0 * local.y) / h
	var fs: float = -fq - fr

	var rq: int = roundi(fq)
	var rr: int = roundi(fr)
	var rs: int = roundi(fs)

	var dq: float = absf(float(rq) - fq)
	var dr: float = absf(float(rr) - fr)
	var ds: float = absf(float(rs) - fs)

	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs

	var key := Vector2i(rq, rr)
	if not coord_to_id.has(key):
		return -1
	var cid: int = int(coord_to_id[key])

	if tighten_for_drag:
		var center: Vector2 = _cell_center(cid)
		if pos.distance_to(center) > h * 0.84:
			return -1
	return cid


# ==============================================================================
# PARTICLES & RIPPLES
# ==============================================================================
func _spawn_correct_ripple(cid: int, rid: int) -> void:
	ripples.append({
		"center": _cell_center(cid),
		"color": PALETTE[rid % PALETTE.size()],
		"t": 0.0,
		"dur": 0.55
	})


func _spawn_grass_puff(cid: int, count: int) -> void:
	var center: Vector2 = _cell_center(cid)
	var rid: int = regions[cid] % PALETTE.size()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var puff_cols: Array[Color] = [
		cached_grass_dark_cols[rid],
		PALETTE[rid].lightened(0.28),
		Color("#EFE7DD")
	]
	for _i in range(count):
		var angle: float = rng.randf_range(0.0, TAU)
		var spd: float = rng.randf_range(26.0, 66.0)
		particles.append({
			"type": "dirt",
			"pos": center + Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0)),
			"vel": Vector2(cos(angle) * spd, sin(angle) * spd - 14.0),
			"gravity": 140.0,
			"size": rng.randf_range(2.0, 3.8),
			"color": puff_cols[rng.randi() % puff_cols.size()],
			"life": rng.randf_range(0.18, 0.30),
			"max_life": 0.30,
			"rot": 0.0,
			"rot_speed": 0.0
		})


func _spawn_rock_chips(cid: int, count: int) -> void:
	var center: Vector2 = _cell_center(cid)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rock_cols: Array[Color] = [Color("#8F857E"), Color("#6E655F"), Color("#B0A69E"), Color("#E56B6B")]
	for _i in range(count):
		var angle: float = rng.randf_range(-PI * 0.95, -PI * 0.05)
		var spd: float = rng.randf_range(85.0, 195.0)
		particles.append({
			"type": "confetti",
			"pos": center + Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-4.0, 4.0)),
			"vel": Vector2(cos(angle) * spd, sin(angle) * spd),
			"gravity": 560.0,
			"size": rng.randf_range(4.2, 7.2),
			"color": rock_cols[rng.randi() % rock_cols.size()],
			"life": rng.randf_range(0.32, 0.52),
			"max_life": 0.52,
			"rot": rng.randf_range(0.0, TAU),
			"rot_speed": rng.randf_range(-10.0, 10.0)
		})


func _spawn_dirt_burst(cid: int, count: int) -> void:
	var h: float = cached_hex_size
	var center: Vector2 = _cell_center(cid) + Vector2(0, h * 0.16)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var dirt_cols: Array[Color] = [Color("#80583C"), Color("#9E7250"), Color("#BC906C"), Color("#5A4236")]
	for _i in range(count):
		var angle: float = rng.randf_range(-PI * 0.92, -PI * 0.08)
		var spd: float = rng.randf_range(70.0, 175.0)
		particles.append({
			"type": "dirt",
			"pos": center + Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-3.0, 5.0)),
			"vel": Vector2(cos(angle) * spd, sin(angle) * spd),
			"gravity": 520.0,
			"size": rng.randf_range(3.2, 6.2),
			"color": dirt_cols[rng.randi() % dirt_cols.size()],
			"life": rng.randf_range(0.28, 0.46),
			"max_life": 0.46,
			"rot": 0.0,
			"rot_speed": 0.0
		})


func _spawn_confetti() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for _i in range(42):
		particles.append({
			"type": "confetti",
			"pos": Vector2(rng.randf_range(20.0, size.x - 20.0), rng.randf_range(-30.0, size.y * 0.25)),
			"vel": Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-120.0, -30.0)),
			"gravity": 260.0,
			"size": rng.randf_range(6.0, 10.0),
			"color": PALETTE[rng.randi() % PALETTE.size()],
			"life": rng.randf_range(1.2, 2.2),
			"max_life": 2.2,
			"rot": rng.randf_range(0.0, TAU),
			"rot_speed": rng.randf_range(-8.0, 8.0)
		})


# ==============================================================================
# LAYER A: STATIC TERRAIN (Cached geometry, zero draw_set_transform, dirty-only!)
# ==============================================================================
func _draw_terrain(c: Control) -> void:
	terrain_dirty = false
	if coords.is_empty():
		return

	var h: float = cached_hex_size
	var tile_diam: float = h * SQRT3
	var bevel_w: float = maxf(2.4, h * 0.13)
	var pit_top_shadow := Color(0.18, 0.12, 0.08, 0.30)
	var pit_bot_light := Color(1.0, 1.0, 1.0, 0.26)
	var lane_light_tint := Color(1.0, 1.0, 1.0, 0.30)
	var lane_dim_tint := Color(0.20, 0.14, 0.10, 0.08)

	# 0. Soft bottom 3D lip (only lower-perimeter hexes!)
	for li in range(cached_lip_polys.size()):
		var lrid: int = cached_lip_rids[li] % PALETTE.size()
		c.draw_colored_polygon(cached_lip_polys[li], cached_lip_cols[lrid])

	# 1. Seamless hex fills + 2-polyline bevels + meadow grass / trampled grass / rocks
	for i in range(coords.size()):
		var center: Vector2 = cached_centers[i]
		var rid: int = regions[i] % PALETTE.size()
		var st: int = states[i]
		var sc: float = cell_scales[i]
		var is_trampled: bool = (st == CellState.CROSS and cell_reveal_delay[i] <= 0.0)
		var is_rock: bool = (st == CellState.WRONG_CROSS)

		if is_trampled or is_rock:
			var pit_col: Color = cached_pit_cols[rid] if is_trampled else cached_rock_pit_cols[rid]
			c.draw_colored_polygon(cached_fill_polys[i], pit_col)
			# Recessed inset lighting: dark shadow on upper edges, thin catch-light on lower edges
			c.draw_polyline(cached_bevel_top[i], pit_top_shadow, bevel_w * 1.15, true)
			c.draw_polyline(cached_bevel_bot[i], pit_bot_light, 1.6, true)
		else:
			c.draw_colored_polygon(cached_fill_polys[i], PALETTE[rid])
			# Sunlit puffy raised bevel: bright top-left rim, warm shaded bottom-right rim
			c.draw_polyline(cached_bevel_top[i], cached_top_hi_cols[rid], bevel_w, true)
			c.draw_polyline(cached_bevel_bot[i], cached_bot_sh_cols[rid], bevel_w, true)

		# Clean alternating 1-lane stripe wash when a direction guide button is toggled ON (no zigzag borders)
		if active_guide_axis >= 0:
			var v: Vector2i = coords[i]
			var lane_val: int = v.x if active_guide_axis == 0 else ((-v.x - v.y) if active_guide_axis == 1 else v.y)
			if ((lane_val + 100) % 2) == 0:
				c.draw_colored_polygon(cached_fill_polys[i], lane_light_tint)
			else:
				c.draw_colored_polygon(cached_fill_polys[i], lane_dim_tint)

		# Cell surface flora / obstacle (zero draw_set_transform!)
		if is_rock:
			if wrong_flash_cell != i or wrong_flash_timer <= 0.0:
				_draw_buried_rock(c, center, tile_diam * 0.28 * sc)
		elif is_trampled:
			_draw_trampled_grass(c, center, tile_diam * 0.29 * sc, rid, i)
		elif st == CellState.EMPTY:
			_draw_meadow_grass(c, center, tile_diam * 0.28 * sc, rid, i)

	# 2. Batched grid & region borders (3 single draw_multiline calls total!)
	if not cached_inner_edges.is_empty():
		c.draw_multiline(cached_inner_edges, Color(1.0, 1.0, 1.0, 0.36), 1.2, true)
	if not cached_region_edges.is_empty():
		c.draw_multiline(cached_region_edges, Color("#7A5D4D"), 2.6, true)
	if not cached_outer_edges.is_empty():
		c.draw_multiline(cached_outer_edges, Color("#8A6D5C"), 2.8, true)


## Standing lush meadow grass (6 style/direction variants so close hues are doubly distinct)
func _draw_meadow_grass(c: Control, center: Vector2, rad: float, rid: int, seed_id: int) -> void:
	if rad <= 1.0:
		return
	var style: int = GRASS_STYLE_BY_COLOR[rid % GRASS_STYLE_BY_COLOR.size()]
	var g_dark: Color = cached_grass_dark_cols[rid]
	var g_hi: Color = cached_grass_hi_cols[rid]
	var ox: float = float((seed_id * 17) % 5 - 2) * 0.45
	var cx: float = center.x + ox
	var base_y: float = center.y + rad * 0.38
	var stroke_w: float = maxf(1.8, rad * 0.22)

	# Tiny grounded shadow line under the tuft
	var sh_col := Color(g_dark.r, g_dark.g, g_dark.b, 0.18)
	c.draw_line(Vector2(cx - rad * 0.55, base_y + 1.0), Vector2(cx + rad * 0.55, base_y + 1.0), sh_col, maxf(2.0, rad * 0.24), true)

	if style == 0:
		# Upright 3-blade tuft (\|/)
		var b_l := Vector2(cx - rad * 0.26, base_y)
		var b_m := Vector2(cx, base_y)
		var b_r := Vector2(cx + rad * 0.26, base_y)
		c.draw_line(b_l, Vector2(cx - rad * 0.56, center.y - rad * 0.42), g_dark, stroke_w, true)
		c.draw_line(b_m, Vector2(cx, center.y - rad * 0.72), g_dark, stroke_w * 1.08, true)
		c.draw_line(b_r, Vector2(cx + rad * 0.56, center.y - rad * 0.42), g_dark, stroke_w, true)
		c.draw_circle(Vector2(cx, center.y - rad * 0.68), stroke_w * 0.42, g_hi)
	elif style == 1:
		# Leaning clearly RIGHT (///)
		var x0: float = cx - rad * 0.42
		var x1: float = cx - rad * 0.08
		var x2: float = cx + rad * 0.26
		c.draw_line(Vector2(x0, base_y), Vector2(x0 + rad * 0.52, center.y - rad * 0.45), g_dark, stroke_w, true)
		c.draw_line(Vector2(x1, base_y), Vector2(x1 + rad * 0.62, center.y - rad * 0.66), g_dark, stroke_w * 1.05, true)
		c.draw_line(Vector2(x2, base_y), Vector2(x2 + rad * 0.48, center.y - rad * 0.36), g_dark, stroke_w, true)
		c.draw_circle(Vector2(x1 + rad * 0.58, center.y - rad * 0.62), stroke_w * 0.40, g_hi)
	elif style == 2:
		# Leaning clearly LEFT (\\\)
		var x0: float = cx + rad * 0.42
		var x1: float = cx + rad * 0.08
		var x2: float = cx - rad * 0.26
		c.draw_line(Vector2(x0, base_y), Vector2(x0 - rad * 0.52, center.y - rad * 0.45), g_dark, stroke_w, true)
		c.draw_line(Vector2(x1, base_y), Vector2(x1 - rad * 0.62, center.y - rad * 0.66), g_dark, stroke_w * 1.05, true)
		c.draw_line(Vector2(x2, base_y), Vector2(x2 - rad * 0.48, center.y - rad * 0.36), g_dark, stroke_w, true)
		c.draw_circle(Vector2(x1 - rad * 0.58, center.y - rad * 0.62), stroke_w * 0.40, g_hi)
	elif style == 3:
		# Cute round 3-leaf clover silhouette (distinct from blade grass!)
		var leaf_r: float = maxf(2.4, rad * 0.31)
		c.draw_line(Vector2(cx, base_y), Vector2(cx, center.y - rad * 0.18), g_dark, stroke_w, true)
		var l_top := Vector2(cx, center.y - rad * 0.42)
		var l_left := Vector2(cx - rad * 0.34, center.y - rad * 0.14)
		var l_right := Vector2(cx + rad * 0.34, center.y - rad * 0.14)
		c.draw_circle(l_top, leaf_r, g_dark)
		c.draw_circle(l_left, leaf_r, g_dark)
		c.draw_circle(l_right, leaf_r, g_dark)
		c.draw_circle(l_top + Vector2(-leaf_r * 0.2, -leaf_r * 0.2), leaf_r * 0.36, g_hi)
		c.draw_circle(l_left + Vector2(-leaf_r * 0.2, -leaf_r * 0.2), leaf_r * 0.30, g_hi)
	elif style == 4:
		# Wide V twin shoots + tiny center sprout
		var mid := Vector2(cx, base_y)
		c.draw_line(mid, Vector2(cx - rad * 0.72, center.y - rad * 0.42), g_dark, stroke_w * 1.05, true)
		c.draw_line(mid, Vector2(cx + rad * 0.72, center.y - rad * 0.42), g_dark, stroke_w * 1.05, true)
		c.draw_line(mid, Vector2(cx, center.y - rad * 0.28), g_dark, stroke_w * 0.9, true)
		c.draw_circle(Vector2(cx - rad * 0.68, center.y - rad * 0.40), stroke_w * 0.40, g_hi)
		c.draw_circle(Vector2(cx + rad * 0.68, center.y - rad * 0.40), stroke_w * 0.40, g_hi)
	else:
		# Twin outward arching blades + seed dots
		var mid := Vector2(cx, base_y)
		var lk := Vector2(cx - rad * 0.38, center.y - rad * 0.32)
		var rk := Vector2(cx + rad * 0.38, center.y - rad * 0.32)
		c.draw_line(mid, lk, g_dark, stroke_w, true)
		c.draw_line(lk, Vector2(cx - rad * 0.72, center.y - rad * 0.14), g_dark, stroke_w * 0.9, true)
		c.draw_line(mid, rk, g_dark, stroke_w, true)
		c.draw_line(rk, Vector2(cx + rad * 0.72, center.y - rad * 0.14), g_dark, stroke_w * 0.9, true)
		c.draw_circle(Vector2(cx, center.y - rad * 0.48), maxf(1.8, rad * 0.16), g_hi)


## Flattened, trampled grass inside recessed pit (clearly horizontal & squashed vs tall upright grass)
func _draw_trampled_grass(c: Control, center: Vector2, rad: float, rid: int, seed_id: int) -> void:
	if rad <= 1.0:
		return
	var tr_col: Color = cached_trampled_cols[rid]
	var crease_col := Color(0.22, 0.16, 0.12, 0.24)
	var flip: float = 1.0 if (seed_id % 2 == 0) else -1.0
	var w: float = maxf(1.8, rad * 0.20)
	var cy: float = center.y + rad * 0.12

	# Pressed flat footprint / earth crease in center
	c.draw_line(Vector2(center.x - rad * 0.65, cy + rad * 0.14), Vector2(center.x + rad * 0.65, cy + rad * 0.14), crease_col, maxf(3.2, rad * 0.34), true)

	# Squashed grass blades splayed flat horizontally to left & right (zero vertical height!)
	c.draw_line(Vector2(center.x - rad * 0.12, cy), Vector2(center.x - rad * 0.86, cy + rad * 0.10 * flip), tr_col, w, true)
	c.draw_line(Vector2(center.x - rad * 0.08, cy + rad * 0.08), Vector2(center.x - rad * 0.74, cy + rad * 0.30), tr_col, w * 0.88, true)
	c.draw_line(Vector2(center.x + rad * 0.12, cy), Vector2(center.x + rad * 0.86, cy - rad * 0.08 * flip), tr_col, w, true)
	c.draw_line(Vector2(center.x + rad * 0.08, cy + rad * 0.08), Vector2(center.x + rad * 0.72, cy + rad * 0.28), tr_col, w * 0.88, true)

	# Tiny flattened knot where the blades were stepped on
	c.draw_circle(Vector2(center.x, cy + rad * 0.06), maxf(1.6, rad * 0.14), tr_col)


## Buried boulder revealed on mistake (zero draw_set_transform)
func _draw_buried_rock(c: Control, center: Vector2, rad: float) -> void:
	if rad <= 0.5:
		return
	c.draw_arc(center + Vector2(0.0, rad * 0.12), rad * 1.12, 0.0, TAU, 20, Color(0.88, 0.28, 0.26, 0.72), 2.4, true)

	# Flat polygonal ground shadow
	var sh_pts := PackedVector2Array([
		center + Vector2(-rad * 0.95, rad * 0.42),
		center + Vector2(-rad * 0.55, rad * 0.74),
		center + Vector2(rad * 0.55, rad * 0.74),
		center + Vector2(rad * 0.95, rad * 0.42),
		center + Vector2(rad * 0.55, rad * 0.18),
		center + Vector2(-rad * 0.55, rad * 0.18),
	])
	c.draw_colored_polygon(sh_pts, Color(0.22, 0.16, 0.13, 0.30))

	var rock_pts := PackedVector2Array([
		center + Vector2(-rad * 0.85, rad * 0.28),
		center + Vector2(-rad * 0.72, -rad * 0.42),
		center + Vector2(-rad * 0.15, -rad * 0.78),
		center + Vector2(rad * 0.58, -rad * 0.54),
		center + Vector2(rad * 0.88, rad * 0.14),
		center + Vector2(rad * 0.52, rad * 0.58),
		center + Vector2(-rad * 0.48, rad * 0.58),
	])
	c.draw_colored_polygon(rock_pts, Color("#7A706A"))

	var hi_pts := PackedVector2Array([
		center + Vector2(-rad * 0.62, -rad * 0.30),
		center + Vector2(-rad * 0.14, -rad * 0.64),
		center + Vector2(rad * 0.38, -rad * 0.44),
		center + Vector2(-rad * 0.08, -rad * 0.12),
	])
	c.draw_colored_polygon(hi_pts, Color("#9D938C"))

	var outline := rock_pts.duplicate()
	outline.append(rock_pts[0])
	c.draw_polyline(outline, Color("#4D443F"), 2.0, true)
	c.draw_line(center + Vector2(rad * 0.05, -rad * 0.20), center + Vector2(rad * 0.28, rad * 0.08), Color("#4D443F"), 1.6, true)
	c.draw_line(center + Vector2(rad * 0.28, rad * 0.08), center + Vector2(rad * 0.16, rad * 0.28), Color("#4D443F"), 1.6, true)


# ==============================================================================
# LAYER B: DYNAMIC OVERLAY (Only living moles, active charge, particles, ripples!)
# ==============================================================================
func _draw_dynamic(c: Control) -> void:
	dynamic_dirty = false
	if coords.is_empty():
		return

	var h: float = cached_hex_size
	var tile_diam: float = h * SQRT3

	var charging_cid: int = -1
	var charge_progress: float = 0.0
	if (
		pointer_down and not is_dragging and not long_press_triggered
		and active_cell >= 0 and press_elapsed >= LONG_PRESS_VISUAL_START
		and states[active_cell] != CellState.WRONG_CROSS
	):
		charging_cid = active_cell
		charge_progress = clampf(
			(press_elapsed - LONG_PRESS_VISUAL_START) / (LONG_PRESS_DURATION - LONG_PRESS_VISUAL_START),
			0.0, 1.0
		)

	var charging_non_mole_cid: int = charging_cid if (charging_cid >= 0 and states[charging_cid] != CellState.MOLE) else -1

	# 1. Conflict pulse overlays (only on conflicting cells)
	for i in range(coords.size()):
		if conflicts[i]:
			var alpha: float = 0.25 + 0.22 * sin(pulse_time * 7.0)
			var poly: PackedVector2Array = cached_fill_polys[i]
			c.draw_colored_polygon(poly, Color(ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b, alpha * 0.52))
			var ring := poly.duplicate()
			ring.append(poly[0])
			c.draw_polyline(ring, Color(ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b, 0.92), 3.0, true)

	# 2. Living moles (at most D <= 11 cells!)
	for i in range(coords.size()):
		if states[i] != CellState.MOLE:
			continue
		var center: Vector2 = cached_centers[i]
		var sc: float = cell_scales[i]
		var is_charging_me: bool = (charging_cid == i)
		var reacts_to_charge: bool = (charging_non_mole_cid >= 0 and _cells_share_constraint(i, charging_non_mole_cid))
		var tex: Texture2D = tex_mole_panic if (conflicts[i] or reacts_to_charge) else tex_mole_happy

		var jump_y: float = 0.0
		if win_wave_time >= 0.0:
			var v: Vector2i = coords[i]
			var wave_phase: float = win_wave_time * 7.5 - float(v.x + hex_radius) * 0.42 - float(v.y + hex_radius) * 0.22
			if wave_phase > 0.0 and wave_phase < PI:
				jump_y = -sin(wave_phase) * tile_diam * 0.26

		var phase: float = pulse_time * 2.6 + float(i) * 1.37
		var breath: float = sin(phase) * 0.025
		var tilt_cycle: float = fmod(pulse_time * 0.55 + float(i) * 0.71, 4.0)
		var idle_rot: float = 0.0
		if tilt_cycle < 0.65:
			idle_rot = sin(tilt_cycle / 0.65 * PI) * 0.095 * (1.0 if (i % 2 == 0) else -1.0)

		var shake_offset := Vector2.ZERO
		if is_charging_me:
			var shake_amp: float = 1.8 + charge_progress * 3.2
			shake_offset = Vector2(sin(pulse_time * 55.0) * shake_amp, cos(pulse_time * 47.0) * shake_amp * 0.5)
		elif reacts_to_charge:
			shake_offset = Vector2(sin(pulse_time * 48.0) * 2.4, 0.0)
			idle_rot = sin(pulse_time * 36.0) * 0.08

		var draw_sz: float = tile_diam * 0.80 * sc
		if is_charging_me:
			draw_sz *= (1.0 - charge_progress * 0.18)

		# Cozy dark burrow rim under the mole
		var b_y: float = center.y + tile_diam * 0.23
		var b_rx: float = tile_diam * 0.31
		var b_ry: float = tile_diam * 0.12
		var burrow_pts := PackedVector2Array([
			Vector2(center.x - b_rx, b_y),
			Vector2(center.x - b_rx * 0.6, b_y + b_ry),
			Vector2(center.x + b_rx * 0.6, b_y + b_ry),
			Vector2(center.x + b_rx, b_y),
			Vector2(center.x + b_rx * 0.6, b_y - b_ry),
			Vector2(center.x - b_rx * 0.6, b_y - b_ry),
		])
		c.draw_colored_polygon(burrow_pts, Color(0.24, 0.16, 0.11, 0.42))

		var draw_pos: Vector2 = center + shake_offset + Vector2(0.0, jump_y)
		c.draw_set_transform(draw_pos, idle_rot, Vector2(1.0 - breath, 1.0 + breath))
		var dst := Rect2(Vector2(-draw_sz * 0.5, -draw_sz * 0.5), Vector2(draw_sz, draw_sz))
		c.draw_texture_rect(tex, dst, false)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Wrong-mole flash (at most 1 cell)
	if wrong_flash_cell >= 0 and wrong_flash_timer > 0.0:
		var wc: Vector2 = cached_centers[wrong_flash_cell]
		var w_shake := Vector2(sin(pulse_time * 65.0) * 4.5, 0.0)
		var w_sz: float = tile_diam * 0.78
		var dst := Rect2(wc + w_shake - Vector2(w_sz * 0.5, w_sz * 0.5), Vector2(w_sz, w_sz))
		c.draw_texture_rect(tex_mole_panic, dst, false)

	# 4. Charging dirt mound & ring (at most 1 cell)
	if charging_cid >= 0:
		var cc: Vector2 = cached_centers[charging_cid]
		if states[charging_cid] != CellState.MOLE and tex_dirt_mound != null:
			var shake_amp: float = 1.8 + charge_progress * 3.2
			var shake_offset := Vector2(sin(pulse_time * 55.0) * shake_amp, cos(pulse_time * 47.0) * shake_amp * 0.5)
			var mound_sz: float = tile_diam * (0.42 + 0.38 * charge_progress)
			var dst := Rect2(cc + shake_offset - Vector2(mound_sz * 0.5, mound_sz * 0.45), Vector2(mound_sz, mound_sz))
			c.draw_texture_rect(tex_dirt_mound, dst, false)
		var ring_r: float = tile_diam * 0.38
		c.draw_arc(cc, ring_r, -PI * 0.5, -PI * 0.5 + TAU * charge_progress, 24, Color(1, 1, 1, 0.94), 3.6, true)

	# 5. Particles
	for p_var in particles:
		var p: Dictionary = p_var
		var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var col: Color = p["color"]
		col.a = alpha
		if p["type"] == "dirt":
			c.draw_circle(p["pos"], float(p["size"]), col)
		else:
			var sz: float = float(p["size"])
			var pos: Vector2 = p["pos"]
			c.draw_set_transform(pos, float(p["rot"]), Vector2.ONE)
			c.draw_rect(Rect2(-sz * 0.5, -sz * 0.3, sz, sz * 0.6), col)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 6. Board flash & ripples
	if board_flash_alpha > 0.0:
		var flash_sb := StyleBoxFlat.new()
		flash_sb.bg_color = Color(1.0, 1.0, 1.0, board_flash_alpha)
		flash_sb.set_corner_radius_all(14)
		c.draw_style_box(flash_sb, Rect2(Vector2.ZERO, size))

	var side: float = minf(size.x, size.y)
	for rp_var in ripples:
		var rp: Dictionary = rp_var
		var prog: float = clampf(float(rp["t"]) / float(rp["dur"]), 0.0, 1.0)
		var ease_out: float = 1.0 - pow(1.0 - prog, 3.0)
		var max_r: float = side * 0.62
		var cur_r: float = tile_diam * 0.35 + max_r * ease_out
		var alpha: float = (1.0 - prog) * 0.85
		var col: Color = (rp["color"] as Color).lightened(0.25)
		col.a = alpha
		c.draw_arc(rp["center"], cur_r, 0.0, TAU, 40, col, 6.0 * (1.0 - prog * 0.5), true)
		var white_ring := Color(1.0, 1.0, 1.0, alpha * 0.9)
		c.draw_arc(rp["center"], cur_r * 0.85, 0.0, TAU, 40, white_ring, 3.0, true)
