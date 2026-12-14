class_name HexBoardView
extends Control

signal state_changed(region_status: Array)
signal mistake_occurred
signal correct_mole_placed(region_id: int)
signal puzzle_solved
signal board_rotation_changed(rotation_step: int)
signal memo_mode_changed(enabled: bool)
signal progress_changed
signal hint_state_changed(stage: int, message: String)
signal tutorial_step_progressed
signal sfx_requested(sfx_name: String, pitch_jitter: float)
signal sfx_pitched_requested(sfx_name: String, pitch: float)

const PALETTE: Array[Color] = [Color("#F5A3B7"), Color("#7DC4E8"), Color("#8FD18E"), Color("#F7D46B"), Color("#C3A6E8"), Color("#F5A875"), Color("#6EC9BD"), Color("#8E9FE8"), Color("#E67E7E"), Color("#C9D977"), Color("#D6B494")]
const GRASS_STYLE_BY_COLOR: Array[int] = [1, 1, 0, 0, 3, 4, 4, 2, 2, 3, 5]
const COMBO_PITCHES: Array[float] = [0.96, 1.02, 1.08, 1.15, 1.22, 1.30, 1.38, 1.47, 1.56, 1.65]
const ERROR_COLOR: Color = Color("#E55353")
const GUIDE_ICON_DARK: Color = Color("#4A352B")
const LONG_PRESS_DURATION: float = 0.26
const LONG_PRESS_VISUAL_START: float = 0.06
const DRAG_THRESHOLD: float = 12.0
const MEMO_AFTERIMAGE_DURATION: float = 0.42
const ROTATE_DURATION_60: float = 0.26
const ROTATE_DURATION_120: float = 0.36
const ROTATE_DURATION_180: float = 0.44
const SQRT3: float = 1.7320508075688772
const UNIT_HEX: Array[Vector2] = [Vector2(0.8660254038, -0.5), Vector2(0.8660254038, 0.5), Vector2(0.0, 1.0), Vector2(-0.8660254038, 0.5), Vector2(-0.8660254038, -0.5), Vector2(0.0, -1.0)]
const EDGE_NORMALS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.5, 0.8660254038), Vector2(-0.5, 0.8660254038), Vector2(-1.0, 0.0), Vector2(-0.5, -0.8660254038), Vector2(0.5, -0.8660254038)]
const HEX_DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]

var tex_mole_happy: Texture2D = null
var tex_mole_panic: Texture2D = null
var tex_dirt_mound: Texture2D = null
var _terrain_canvas: Control = null
var _dynamic_canvas: Control = null
var hex_radius: int = 3
var num_moles: int = 7
var coords: Array[Vector2i] = []
var coord_to_id: Dictionary = {}
var regions: Array[int] = []
var solution_set: Dictionary = {}
var states: Array[CellState.Type] = []
var conflicts: Array[bool] = []
var cell_scales: Array[float] = []
var cell_bounce_v: Array[float] = []
var cell_reveal_delay: Array[float] = []
var undo_stack: Array = []
var cached_hex_size: float = 24.0
var cached_origin: Vector2 = Vector2.ZERO
var cached_local_centers: PackedVector2Array = PackedVector2Array()
var cached_centers: PackedVector2Array = PackedVector2Array()
var cached_fill_polys: Array[PackedVector2Array] = []
var cached_bevel_verts: Array[PackedVector2Array] = []
var cached_lip_polys: Array[PackedVector2Array] = []
var cached_memo_ring_polys: Array[PackedVector2Array] = []
var cached_lip_rids: PackedInt32Array = PackedInt32Array()
var cached_inner_edges: PackedVector2Array = PackedVector2Array()
var cached_region_edges: PackedVector2Array = PackedVector2Array()
var cached_outer_edges: PackedVector2Array = PackedVector2Array()
var cached_top_hi_cols: Array[Color] = []
var cached_bot_sh_cols: Array[Color] = []
var cached_pit_cols: Array[Color] = []
var cached_rock_pit_cols: Array[Color] = []
var cached_grass_dark_cols: Array[Color] = []
var cached_grass_hi_cols: Array[Color] = []
var cached_trampled_cols: Array[Color] = []
var cached_lip_cols: Array[Color] = []
var cached_dim_fill_cols: Array[Color] = []
var cached_dim_top_hi_cols: Array[Color] = []
var cached_dim_bot_sh_cols: Array[Color] = []
var cached_dim_pit_cols: Array[Color] = []
var cached_dim_rock_pit_cols: Array[Color] = []
var cached_dim_grass_dark_cols: Array[Color] = []
var cached_dim_grass_hi_cols: Array[Color] = []
var cached_dim_trampled_cols: Array[Color] = []
var cached_dim_lip_cols: Array[Color] = []
var auto_x_enabled: bool = false
var haptics_enabled: bool = true
var is_solved: bool = false
var is_input_locked: bool = false
var rotation_step: int = 0
var board_angle: float = 0.0
var board_anim_from: float = 0.0
var board_target_angle: float = 0.0
var board_anim_t: float = 1.0
var board_anim_duration: float = 0.26
var _is_rotating: bool = false
var memo_mode: bool = false
var memo_cells: Array[bool] = []
var memo_afterimage_cells: Array[int] = []
var memo_afterimage_timer: float = 0.0
var hint_stage: int = 0
var active_hint: Dictionary = {}
var hint_focus_set: Dictionary = {}
var hint_target_set: Dictionary = {}
var hint_outline_cells: Array[int] = []
var hint_target_cells: Array[int] = []
var hint_target_action: String = "cross"
var tutorial_guard_active: bool = false
var tutorial_allowed_cells: Dictionary = {}
var tutorial_allowed_action: String = ""
var pointer_down: bool = false
var pointer_start_pos: Vector2 = Vector2.ZERO
var last_drag_pos: Vector2 = Vector2.ZERO
var active_cell: int = -1
var press_elapsed: float = 0.0
var is_dragging: bool = false
var drag_target_state: CellState.Type = CellState.CROSS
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
	if self._terrain_canvas != null:
		return
	self.tex_mole_happy = load("res://assets/mole_happy.png")
	self.tex_mole_panic = load("res://assets/mole_panic.png")
	self.tex_dirt_mound = load("res://assets/dirt_mound.png")
	self.mouse_filter = Control.MOUSE_FILTER_STOP
	self._precompute_color_tables()
	self._terrain_canvas = Control.new()
	self._terrain_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	self._terrain_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self._terrain_canvas.draw.connect(func(): self._draw_terrain(self._terrain_canvas))
	self.add_child(self._terrain_canvas)
	self._dynamic_canvas = Control.new()
	self._dynamic_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	self._dynamic_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self._dynamic_canvas.draw.connect(func(): self._draw_dynamic(self._dynamic_canvas))
	self.add_child(self._dynamic_canvas)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not self.coords.is_empty():
		self._rebuild_geometry_cache()
		self._mark_all_dirty()


static func _desaturate_memo_color(col: Color, desat: float = 0.62, darken: float = 0.06) -> Color:
	var luma: float = col.r * 0.299 + col.g * 0.587 + col.b * 0.114
	var warm_gray: Color = Color(luma * 0.97, luma * 0.95, luma * 0.92, col.a)
	var muted: Color = col.lerp(warm_gray, desat)
	if darken > 0.0:
		muted = muted.darkened(darken)
	muted.a = col.a
	return muted


func _precompute_color_tables() -> void:
	self.cached_top_hi_cols.clear()
	self.cached_bot_sh_cols.clear()
	self.cached_pit_cols.clear()
	self.cached_rock_pit_cols.clear()
	self.cached_grass_dark_cols.clear()
	self.cached_grass_hi_cols.clear()
	self.cached_trampled_cols.clear()
	self.cached_lip_cols.clear()
	self.cached_dim_fill_cols.clear()
	self.cached_dim_top_hi_cols.clear()
	self.cached_dim_bot_sh_cols.clear()
	self.cached_dim_pit_cols.clear()
	self.cached_dim_rock_pit_cols.clear()
	self.cached_dim_grass_dark_cols.clear()
	self.cached_dim_grass_hi_cols.clear()
	self.cached_dim_trampled_cols.clear()
	self.cached_dim_lip_cols.clear()
	for base_col_var: Color in PALETTE:
		var base_col: Color = base_col_var
		var hi: Color = base_col.lightened(0.34)
		hi.a = 0.78
		self.cached_top_hi_cols.append(hi)
		var sh: Color = base_col.darkened(0.24)
		sh.a = 0.65
		self.cached_bot_sh_cols.append(sh)
		var pit: Color = base_col.lerp(Color("#C9BEB2"), 0.44).darkened(0.14)
		self.cached_pit_cols.append(pit)
		var rock_pit: Color = base_col.lerp(Color("#BFB3A6"), 0.52).darkened(0.18)
		self.cached_rock_pit_cols.append(rock_pit)
		var g_dark: Color = base_col.darkened(0.23)
		self.cached_grass_dark_cols.append(g_dark)
		var g_hi: Color = base_col.lightened(0.42)
		self.cached_grass_hi_cols.append(g_hi)
		var trampled: Color = base_col.lerp(Color("#7A685A"), 0.38)
		self.cached_trampled_cols.append(trampled)
		var lip: Color = base_col.darkened(0.22)
		self.cached_lip_cols.append(lip)
		self.cached_dim_fill_cols.append(_desaturate_memo_color(base_col, 0.62, 0.06))
		self.cached_dim_top_hi_cols.append(_desaturate_memo_color(hi, 0.65, 0.05))
		self.cached_dim_bot_sh_cols.append(_desaturate_memo_color(sh, 0.65, 0.04))
		self.cached_dim_pit_cols.append(_desaturate_memo_color(pit, 0.65, 0.06))
		self.cached_dim_rock_pit_cols.append(_desaturate_memo_color(rock_pit, 0.65, 0.06))
		self.cached_dim_grass_dark_cols.append(_desaturate_memo_color(g_dark, 0.62, 0.05))
		self.cached_dim_grass_hi_cols.append(_desaturate_memo_color(g_hi, 0.65, 0.08))
		self.cached_dim_trampled_cols.append(_desaturate_memo_color(trampled, 0.65, 0.05))
		self.cached_dim_lip_cols.append(_desaturate_memo_color(lip, 0.65, 0.05))


func toggle_memo_mode() -> bool:
	if self.is_solved or self.is_input_locked or self.coords.is_empty():
		return self.memo_mode
	self.set_memo_mode(not self.memo_mode)
	return self.memo_mode


func set_memo_mode(enabled: bool) -> void:
	if enabled and self.tutorial_guard_active:
		return
	if self.memo_mode == enabled:
		return
	self.pointer_down = false
	self.is_dragging = false
	self.active_cell = -1
	self.press_elapsed = 0.0
	self.long_press_triggered = false
	if not enabled:
		self.memo_afterimage_cells.clear()
		for i in range(0, self.memo_cells.size()):
			if bool(self.memo_cells[i]) and i < self.states.size() and self.states[i] == CellState.EMPTY:
				self.memo_afterimage_cells.append(i)
		if not self.memo_afterimage_cells.is_empty():
			self.memo_afterimage_timer = MEMO_AFTERIMAGE_DURATION
		self.memo_cells.fill(false)
	else:
		self.memo_afterimage_cells.clear()
		self.memo_afterimage_timer = 0.0
		self.clear_hint(false)
	self.memo_mode = enabled
	self.sfx_requested.emit("ui_click", 0.04)
	self.memo_mode_changed.emit(self.memo_mode)
	self._mark_all_dirty()


func rotate_board_step(delta_steps: int) -> int:
	if self.is_solved or self.is_input_locked or self.coords.is_empty() or delta_steps == 0:
		return self.rotation_step
	self._cancel_active_pointer()
	self.rotation_step = ((self.rotation_step + delta_steps) % 6 + 6) % 6
	self.board_anim_from = self.board_angle
	self.board_target_angle += float(delta_steps) * (PI / 3.0)
	self._start_rotation_anim()
	var pitch: float = 0.95 if delta_steps < 0 else 1.05
	self.sfx_pitched_requested.emit("ui_click", pitch)
	self.board_rotation_changed.emit(self.rotation_step)
	if self.has_player_progress():
		self.progress_changed.emit()
	self._mark_all_dirty()
	return self.rotation_step


func reset_board_rotation() -> int:
	if self.is_solved or self.is_input_locked or self.coords.is_empty():
		return self.rotation_step
	if self.rotation_step == 0 and not self._is_rotating and absf(self.board_angle) < 0.0005:
		return self.rotation_step
	self._cancel_active_pointer()
	self.rotation_step = 0
	self.board_anim_from = self.board_angle
	self.board_target_angle = round(self.board_angle / TAU) * TAU
	self._start_rotation_anim()
	self.sfx_pitched_requested.emit("ui_click", 1.00)
	self.board_rotation_changed.emit(self.rotation_step)
	if self.has_player_progress():
		self.progress_changed.emit()
	self._mark_all_dirty()
	return self.rotation_step


func _cancel_active_pointer() -> void:
	self.pointer_down = false
	self.is_dragging = false
	self.active_cell = -1
	self.press_elapsed = 0.0
	self.long_press_triggered = false


func _start_rotation_anim() -> void:
	var angle_diff: float = absf(self.board_target_angle - self.board_anim_from)
	if angle_diff <= 0.0005:
		self.board_angle = float(self.rotation_step) * (PI / 3.0)
		self.board_target_angle = self.board_angle
		self.board_anim_t = 1.0
		self._is_rotating = false
		self._update_rotated_centers()
		return
	if angle_diff > PI * 0.85:
		self.board_anim_duration = ROTATE_DURATION_180
	elif angle_diff > PI * 0.5:
		self.board_anim_duration = ROTATE_DURATION_120
	else:
		self.board_anim_duration = ROTATE_DURATION_60
	self.board_anim_t = 0.0
	self._is_rotating = true


static func draw_tilt_arrow_icon(ctrl: Control, axis_idx: int, is_active: bool) -> void:
	var c: Vector2 = ctrl.size * 0.5
	var col: Color = Color.WHITE if is_active else GUIDE_ICON_DARK
	var w: float = 2.6
	var cap_r: float = w * 0.48
	if axis_idx == 2:
		var hex_r: float = 9.6
		var pts: PackedVector2Array = PackedVector2Array()
		pts.resize(7)
		for k in range(0, 6):
			pts[k] = c + UNIT_HEX[k] * hex_r
		pts[6] = pts[0]
		ctrl.draw_polyline(pts, col, 2.3, true)
		var bar_col: Color = Color(col.r, col.g, col.b, 0.78)
		var bl: Vector2 = c + Vector2(-4.4, 0.0)
		var br: Vector2 = c + Vector2(4.4, 0.0)
		ctrl.draw_line(bl, br, bar_col, 2.2, true)
		ctrl.draw_circle(bl, 1.05, bar_col)
		ctrl.draw_circle(br, 1.05, bar_col)
		return
	var is_cw: bool = axis_idx == 1
	var r: float = 10.5
	var arc_c: Vector2 = c + Vector2(-2.2 if is_cw else 2.2, 4.2)
	var start_a: float = -PI * 0.72 if is_cw else -PI * 0.28
	var end_a: float = PI * 0.08 if is_cw else -PI * 1.08
	if is_cw:
		ctrl.draw_arc(arc_c, r, start_a, end_a, 22, col, w, true)
	else:
		ctrl.draw_arc(arc_c, r, end_a, start_a, 22, col, w, true)
	var p_start: Vector2 = arc_c + Vector2(cos(start_a) * r, sin(start_a) * r)
	var tip: Vector2 = arc_c + Vector2(cos(end_a) * r, sin(end_a) * r)
	ctrl.draw_circle(p_start, cap_r, col)
	ctrl.draw_circle(tip, cap_r, col)
	var tang: Vector2 = Vector2(-sin(end_a), cos(end_a)).normalized() if is_cw else Vector2(sin(end_a), -cos(end_a)).normalized()
	var perp: Vector2 = Vector2(-tang.y, tang.x)
	var head_len: float = 5.6
	var wing: float = 4.6
	var w1: Vector2 = tip - tang * head_len + perp * wing
	var w2: Vector2 = tip - tang * head_len - perp * wing
	ctrl.draw_line(tip, w1, col, w, true)
	ctrl.draw_line(tip, w2, col, w, true)
	ctrl.draw_circle(w1, cap_r, col)
	ctrl.draw_circle(w2, cap_r, col)


func setup_board(puzzle: Dictionary) -> void:
	if self.cached_grass_dark_cols.is_empty():
		self._precompute_color_tables()
	self.hex_radius = int(puzzle.get("radius", 3))
	self.num_moles = int(puzzle.get("size", 2 * self.hex_radius + 1))
	self.coords = []
	self.coord_to_id.clear()
	var raw_coords: Array = puzzle.get("coords", [])
	for v_var in raw_coords:
		var v: Vector2i = v_var
		self.coord_to_id[v] = self.coords.size()
		self.coords.append(v)
	self.regions = []
	var raw_regions: Array = puzzle.get("regions", [])
	for r_var in raw_regions:
		self.regions.append(int(r_var))
	self.solution_set.clear()
	var raw_solution: Array = puzzle.get("solution", [])
	for cid_var in raw_solution:
		self.solution_set[int(cid_var)] = true
	var m: int = self.coords.size()
	self.states = []
	self.conflicts = []
	self.cell_scales = []
	self.cell_bounce_v = []
	self.cell_reveal_delay = []
	self.states.resize(m)
	self.conflicts.resize(m)
	self.cell_scales.resize(m)
	self.cell_bounce_v.resize(m)
	self.cell_reveal_delay.resize(m)
	self.states.fill(CellState.EMPTY)
	self.conflicts.fill(false)
	self.cell_scales.fill(1.0)
	self.cell_bounce_v.fill(0.0)
	self.cell_reveal_delay.fill(0.0)
	self.memo_mode = false
	self.memo_cells = []
	self.memo_cells.resize(m)
	self.memo_cells.fill(false)
	self.memo_afterimage_cells.clear()
	self.memo_afterimage_timer = 0.0
	self.hint_stage = 0
	self.active_hint = {}
	self.hint_focus_set.clear()
	self.hint_target_set.clear()
	self.hint_outline_cells.clear()
	self.hint_target_cells.clear()
	self.hint_target_action = "cross"
	self.tutorial_guard_active = false
	self.tutorial_allowed_cells.clear()
	self.tutorial_allowed_action = ""
	self.undo_stack.clear()
	self.domino_sfx_queue.clear()
	self.particles.clear()
	self.ripples.clear()
	self.board_flash_alpha = 0.0
	self.wrong_flash_cell = -1
	self.wrong_flash_timer = 0.0
	self.rotation_step = 0
	self.board_angle = 0.0
	self.board_anim_from = 0.0
	self.board_target_angle = 0.0
	self.board_anim_t = 1.0
	self.board_anim_duration = ROTATE_DURATION_60
	self._is_rotating = false
	self.is_solved = false
	self.is_input_locked = false
	self.pointer_down = false
	self.active_cell = -1
	self.stroke_combo_idx = 0
	self.win_wave_time = -1.0
	self._rebuild_geometry_cache()
	self.board_rotation_changed.emit(self.rotation_step)
	self.memo_mode_changed.emit(false)
	self.hint_state_changed.emit(0, "")
	self._emit_region_status()
	self._mark_all_dirty()


func set_tutorial_guide(guard_active: bool, focus_cells: Array, target_cells: Array, action: String, message: String) -> void:
	self.tutorial_guard_active = guard_active
	self.tutorial_allowed_cells.clear()
	self.tutorial_allowed_action = action if guard_active else ""
	if guard_active:
		for cid_var in target_cells:
			self.tutorial_allowed_cells[int(cid_var)] = true
		self.active_hint = {
			"kind": "tutorial",
			"focus_cells": focus_cells,
			"outline_cells": focus_cells,
			"target_cells": target_cells,
			"target_action": action,
			"msg_stage1": message,
			"msg_stage2": message
		}
		self.hint_stage = 2
		self._rebuild_hint_lookup_sets()
		self.hint_state_changed.emit(2, message)
	else:
		self.clear_hint(false)
	self._mark_all_dirty()


func clear_tutorial_guide() -> void:
	self.tutorial_guard_active = false
	self.tutorial_allowed_cells.clear()
	self.tutorial_allowed_action = ""
	self.clear_hint(false)


func _is_tutorial_action_allowed(cid: int, action: String) -> bool:
	if not self.tutorial_guard_active:
		return true
	if self.tutorial_allowed_action != "" and self.tutorial_allowed_action != action:
		return false
	return self.tutorial_allowed_cells.has(cid)


func clear_hint(play_sfx: bool = false) -> void:
	if self.hint_stage == 0 and self.active_hint.is_empty():
		return
	self.hint_stage = 0
	self.active_hint = {}
	self.hint_focus_set.clear()
	self.hint_target_set.clear()
	self.hint_outline_cells.clear()
	self.hint_target_cells.clear()
	self.hint_target_action = "cross"
	self.tutorial_guard_active = false
	self.tutorial_allowed_cells.clear()
	self.tutorial_allowed_action = ""
	if play_sfx:
		self.sfx_requested.emit("ui_click", 0.04)
	self.hint_state_changed.emit(0, "")
	self._mark_all_dirty()


func show_hint_stage1(hint: Dictionary) -> void:
	if hint.is_empty() or self.is_solved or self.coords.is_empty():
		return
	if self.memo_mode:
		self.set_memo_mode(false)
	self.active_hint = hint
	self.hint_stage = 1
	self._rebuild_hint_lookup_sets()
	self.sfx_pitched_requested.emit("ui_click", 1.12)
	self.hint_state_changed.emit(1, str(hint.get("msg_stage1", "")))
	self._mark_all_dirty()


func advance_hint_to_stage2() -> void:
	if self.hint_stage != 1 or self.active_hint.is_empty():
		return
	self.hint_stage = 2
	self.sfx_pitched_requested.emit("ui_click", 1.24)
	self.hint_state_changed.emit(2, str(self.active_hint.get("msg_stage2", "")))
	self._mark_all_dirty()


func _rebuild_hint_lookup_sets() -> void:
	self.hint_focus_set.clear()
	self.hint_target_set.clear()
	self.hint_outline_cells.clear()
	self.hint_target_cells.clear()
	self.hint_target_action = str(self.active_hint.get("target_action", "cross"))
	if typeof(self.active_hint.get("focus_cells", null)) == TYPE_ARRAY:
		var fc: Array = self.active_hint["focus_cells"]
		for cid_var in fc:
			self.hint_focus_set[int(cid_var)] = true
	if typeof(self.active_hint.get("outline_cells", null)) == TYPE_ARRAY:
		var oc: Array = self.active_hint["outline_cells"]
		for cid_var in oc:
			self.hint_outline_cells.append(int(cid_var))
	if typeof(self.active_hint.get("target_cells", null)) == TYPE_ARRAY:
		var tc: Array = self.active_hint["target_cells"]
		for cid_var in tc:
			var cid: int = int(cid_var)
			self.hint_target_set[cid] = true
			self.hint_target_cells.append(cid)


func compute_next_hint() -> Dictionary:
	var m: int = self.coords.size()
	if self.is_solved or m == 0:
		return {}
	var d: int = self.num_moles
	var r_rad: int = self.hex_radius
	var reg_groups: Array = []
	for _i in range(0, d):
		reg_groups.append([])
	var axes: Array = []
	for _ax in range(0, 3):
		var ax_lines: Array = []
		for _li in range(0, d):
			ax_lines.append([])
		axes.append(ax_lines)
	var axis_cell_line: Array = []
	for _ax in range(0, 3):
		var lut: Array[int] = []
		lut.resize(m)
		lut.fill(0)
		axis_cell_line.append(lut)
	for cid in range(0, m):
		var rid: int = int(self.regions[cid])
		if rid >= 0 and rid < d:
			reg_groups[rid].append(cid)
		var v: Vector2i = self.coords[cid]
		var lq: int = int(v.x) + r_rad
		var lr: int = int(v.y) + r_rad
		var ls: int = -int(v.x) - int(v.y) + r_rad
		axes[0][lq].append(cid)
		axes[1][lr].append(cid)
		axes[2][ls].append(cid)
		axis_cell_line[0][cid] = lq
		axis_cell_line[1][cid] = lr
		axis_cell_line[2][cid] = ls
	var wrong_crossed: Array[int] = []
	for sol_var in self.solution_set.keys():
		var scid: int = int(sol_var)
		if scid >= 0 and scid < m and self.states[scid] == CellState.CROSS:
			wrong_crossed.append(scid)
	if not wrong_crossed.is_empty():
		var wcid: int = int(wrong_crossed[0])
		var wrid: int = int(self.regions[wcid])
		var focus: Array = reg_groups[wrid].duplicate()
		return {
			"kind": "wrong_cross",
			"focus_cells": focus,
			"outline_cells": focus,
			"target_cells": [wcid],
			"target_action": "uncross",
			"msg_stage1": "この色エリア、草をふみすぎているマスがあるかも…",
			"msg_stage2": "点滅マスにモグラがいるよ！タップで草をもどそう"
		}
	for cid in range(0, m):
		if self.states[cid] != CellState.MOLE:
			continue
		var elim: Array[int] = []
		for j in range(0, m):
			if j != cid and self.states[j] == CellState.EMPTY and self._cells_share_constraint(cid, j):
				elim.append(j)
		if not elim.is_empty():
			return {
				"kind": "trivial_cross",
				"focus_cells": [cid],
				"outline_cells": [cid],
				"target_cells": elim,
				"target_action": "cross",
				"msg_stage1": "見つけたモグラのまわりを整理できそうだよ！",
				"msg_stage2": "モグラと同じ列・色の点滅マスは草をふめるよ"
			}
	var all_groups: Array = []
	var group_is_region: Array[bool] = []
	for r in range(0, d):
		all_groups.append(reg_groups[r])
		group_is_region.append(true)
	for ax in range(0, 3):
		for li in range(0, d):
			all_groups.append(axes[ax][li])
			group_is_region.append(false)
	var group_count: int = all_groups.size()
	var group_solved: Array[bool] = []
	group_solved.resize(group_count)
	group_solved.fill(false)
	for gi in range(0, group_count):
		for c_var in all_groups[gi]:
			if self.states[int(c_var)] == CellState.MOLE:
				group_solved[gi] = true
				break
	for gi in range(0, group_count):
		if group_solved[gi]:
			continue
		var cands: Array[int] = []
		for c_var in all_groups[gi]:
			var cid: int = int(c_var)
			if self.states[cid] == CellState.EMPTY:
				cands.append(cid)
		if cands.size() == 1:
			var is_reg: bool = bool(group_is_region[gi])
			var focus: Array = all_groups[gi].duplicate()
			return {
				"kind": "single_region" if is_reg else "single_line",
				"focus_cells": focus,
				"outline_cells": focus,
				"target_cells": cands,
				"target_action": "mole",
				"msg_stage1": "この色エリアに注目してみよう！" if is_reg else "この1列に注目してみよう！",
				"msg_stage2": "この色エリアは残り1マス！長押しで引っこ抜こう" if is_reg else "この1列は残り1マス！長押しで引っこ抜こう"
			}
	var best_cc_cand_cnt: int = 9999
	var best_cc: Dictionary = {}
	for gi in range(0, group_count):
		if group_solved[gi]:
			continue
		var cands: Array[int] = []
		for c_var in all_groups[gi]:
			var cid: int = int(c_var)
			if self.states[cid] == CellState.EMPTY:
				cands.append(cid)
		if cands.size() < 2 or cands.size() >= best_cc_cand_cnt:
			continue
		var targets: Array[int] = []
		for t in range(0, m):
			if self.states[t] != CellState.EMPTY or cands.has(t):
				continue
			var all_hit: bool = true
			for c_var: int in cands:
				if not self._cells_share_constraint(int(c_var), t):
					all_hit = false
					break
			if all_hit:
				targets.append(t)
		if not targets.is_empty():
			var is_reg: bool = bool(group_is_region[gi])
			var focus: Array = all_groups[gi].duplicate()
			best_cc_cand_cnt = cands.size()
			best_cc = {
				"kind": "common_conflict",
				"focus_cells": focus,
				"outline_cells": cands,
				"target_cells": targets,
				"target_action": "cross",
				"msg_stage1": "この色エリアの残りマスに注目してみよう！" if is_reg else "この1列の残りマスに注目してみよう！",
				"msg_stage2": "白枠のどこに置いても点滅マスは草をふめるよ"
			}
			if best_cc_cand_cnt == 2 and is_reg:
				break
	if not best_cc.is_empty():
		return best_cc
	for ax_idx in range(0, 3):
		var ax_lines: Array = axes[ax_idx]
		var lut: Array = axis_cell_line[ax_idx]
		var cand_regs: Array = []
		for r in range(0, d):
			if group_solved[r]:
				continue
			var lset: Array[int] = []
			for c_var in reg_groups[r]:
				var cid: int = int(c_var)
				if self.states[cid] == CellState.EMPTY:
					var li: int = int(lut[cid])
					if not lset.has(li):
						lset.append(li)
			if not lset.is_empty() and lset.size() <= 2:
				cand_regs.append({"r": r, "lines": lset})
		for i in range(0, cand_regs.size()):
			for j in range(i + 1, cand_regs.size()):
				var r1: int = int(cand_regs[i]["r"])
				var r2: int = int(cand_regs[j]["r"])
				var union: Array = cand_regs[i]["lines"].duplicate()
				for li_var in cand_regs[j]["lines"]:
					var li: int = int(li_var)
					if not union.has(li):
						union.append(li)
				if union.size() == 2:
					var targets: Array[int] = []
					var focus: Array[int] = []
					var outlines: Array[int] = []
					for c_var in reg_groups[r1]:
						var cid: int = int(c_var)
						focus.append(cid)
						if self.states[cid] == CellState.EMPTY:
							outlines.append(cid)
					for c_var in reg_groups[r2]:
						var cid: int = int(c_var)
						focus.append(cid)
						if self.states[cid] == CellState.EMPTY:
							outlines.append(cid)
					for li_var in union:
						var li: int = int(li_var)
						for c_var in ax_lines[li]:
							var cid: int = int(c_var)
							if not focus.has(cid):
								focus.append(cid)
							if self.states[cid] == CellState.EMPTY and int(self.regions[cid]) != r1 and int(self.regions[cid]) != r2:
								targets.append(cid)
					if not targets.is_empty():
						return {
							"kind": "pair_elim",
							"focus_cells": focus,
							"outline_cells": outlines,
							"target_cells": targets,
							"target_action": "cross",
							"msg_stage1": "この2つの色エリアと2本の列に注目してみよう！",
							"msg_stage2": "この2色はこの2列でうまるから点滅マスは草をふめるよ"
						}
	for sol_var in self.solution_set.keys():
		var scid: int = int(sol_var)
		if scid >= 0 and scid < m and self.states[scid] != CellState.MOLE:
			var srid: int = int(self.regions[scid])
			var focus: Array = reg_groups[srid].duplicate()
			return {
				"kind": "fallback_mole",
				"focus_cells": focus,
				"outline_cells": focus,
				"target_cells": [scid],
				"target_action": "mole",
				"msg_stage1": "この色エリアに注目してみよう！",
				"msg_stage2": "点滅マスにモグラがかくれているよ！"
			}
	return {}


static func _cell_state_to_int(st: CellState.Type) -> int:
	match st:
		CellState.CROSS:
			return 1
		CellState.MOLE:
			return 2
		CellState.WRONG_CROSS:
			return 3
		_:
			return 0


static func _int_to_cell_state(val: int) -> CellState.Type:
	match val:
		1:
			return CellState.CROSS
		2:
			return CellState.MOLE
		3:
			return CellState.WRONG_CROSS
		_:
			return CellState.EMPTY


func has_player_progress() -> bool:
	if self.coords.is_empty():
		return false
	for i in range(0, self.states.size()):
		if self.states[i] != CellState.EMPTY:
			return true
	for i in range(0, self.memo_cells.size()):
		if bool(self.memo_cells[i]):
			return true
	return false


func get_found_mole_count() -> int:
	var cnt: int = 0
	for st: CellState.Type in self.states:
		if st == CellState.MOLE:
			cnt += 1
	return cnt


func export_session_state() -> Dictionary:
	var ser_coords: Array = []
	for v_var: Vector2i in self.coords:
		var v: Vector2i = v_var
		ser_coords.append([int(v.x), int(v.y)])
	var ser_regions: Array[int] = []
	for r_var: int in self.regions:
		ser_regions.append(int(r_var))
	var ser_solution: Array[int] = []
	for cid_var in self.solution_set.keys():
		ser_solution.append(int(cid_var))
	ser_solution.sort()
	var ser_states: Array[int] = []
	for st_var: CellState.Type in self.states:
		var st: CellState.Type = st_var
		ser_states.append(_cell_state_to_int(st))
	var ser_memo: Array[int] = []
	for mc_var: bool in self.memo_cells:
		ser_memo.append(1 if bool(mc_var) else 0)
	var ser_undo: Array = []
	for stroke_var in self.undo_stack:
		var stroke: Array = stroke_var
		var ser_stroke: Array = []
		for item_var in stroke:
			var item: Dictionary = item_var
			var prev_st: CellState.Type = item["prev"]
			ser_stroke.append({"cid": int(item["cid"]), "prev": _cell_state_to_int(prev_st)})
		if not ser_stroke.is_empty():
			ser_undo.append(ser_stroke)
	return {
		"board": {
		"radius": self.hex_radius,
		"size": self.num_moles,
		"coords": ser_coords,
		"regions": ser_regions,
		"solution": ser_solution
	},
		"states": ser_states,
		"memo_mode": self.memo_mode,
		"memo_cells": ser_memo,
		"undo_stack": ser_undo,
		"rotation_step": self.rotation_step,
		"found_moles": self.get_found_mole_count(),
		"total_moles": self.num_moles
	}


func restore_session_state(saved: Dictionary) -> bool:
	if not saved.has("board") or typeof(saved["board"]) != TYPE_DICTIONARY:
		return false
	var board: Dictionary = saved["board"]
	var radius: int = int(board.get("radius", 0))
	var size: int = int(board.get("size", 0))
	if radius < 2 or radius > 5 or size != 2 * radius + 1:
		return false
	if typeof(board.get("coords", null)) != TYPE_ARRAY or typeof(board.get("regions", null)) != TYPE_ARRAY or typeof(board.get("solution", null)) != TYPE_ARRAY:
		return false
	var raw_coords: Array = board["coords"]
	var raw_regions: Array = board["regions"]
	var raw_solution: Array = board["solution"]
	var expected_cells: int = 3 * radius * radius + 3 * radius + 1
	if raw_coords.size() != expected_cells or raw_regions.size() != expected_cells or raw_solution.size() != size:
		return false
	var parsed_coords: Array[Vector2i] = []
	for pair_var in raw_coords:
		if typeof(pair_var) != TYPE_ARRAY:
			return false
		var pair: Array = pair_var
		if pair.size() < 2:
			return false
		parsed_coords.append(Vector2i(int(pair[0]), int(pair[1])))
	var puzzle: Dictionary = {
		"radius": radius,
		"size": size,
		"coords": parsed_coords,
		"regions": raw_regions,
		"solution": raw_solution
	}
	self.setup_board(puzzle)
	var m: int = self.coords.size()
	if typeof(saved.get("states", null)) == TYPE_ARRAY:
		var raw_states: Array = saved["states"]
		var n_st: int = mini(m, raw_states.size())
		for i in range(0, n_st):
			self.states[i] = _int_to_cell_state(int(raw_states[i]))
	var has_any_memo: bool = false
	if typeof(saved.get("memo_cells", null)) == TYPE_ARRAY:
		var raw_memo: Array = saved["memo_cells"]
		var n_mm: int = mini(m, raw_memo.size())
		for i in range(0, n_mm):
			var is_m: bool = int(raw_memo[i]) != 0 and self.states[i] == CellState.EMPTY
			self.memo_cells[i] = is_m
			if is_m:
				has_any_memo = true
	self.memo_mode = bool(saved.get("memo_mode", false)) or has_any_memo
	self.undo_stack.clear()
	if typeof(saved.get("undo_stack", null)) == TYPE_ARRAY:
		var raw_undo: Array = saved["undo_stack"]
		for stroke_var in raw_undo:
			if typeof(stroke_var) != TYPE_ARRAY:
				continue
			var raw_stroke: Array = stroke_var
			var restored_stroke: Array = []
			for item_var in raw_stroke:
				if typeof(item_var) != TYPE_DICTIONARY:
					continue
				var item: Dictionary = item_var
				var cid: int = int(item.get("cid", -1))
				if cid >= 0 and cid < m:
					restored_stroke.append({"cid": cid, "prev": _int_to_cell_state(int(item.get("prev", 0)))})
			if not restored_stroke.is_empty():
				self.undo_stack.append(restored_stroke)
	var rot_step: int = (int(saved.get("rotation_step", 0)) % 6 + 6) % 6
	self.rotation_step = rot_step
	self.board_angle = float(rot_step) * (PI / 3.0)
	self.board_anim_from = self.board_angle
	self.board_target_angle = self.board_angle
	self.board_anim_t = 1.0
	self._is_rotating = false
	self._update_rotated_centers()
	self._update_conflicts()
	self.board_rotation_changed.emit(self.rotation_step)
	self.memo_mode_changed.emit(self.memo_mode)
	self._emit_region_status()
	self._mark_all_dirty()
	return true


func _mark_terrain_dirty() -> void:
	self.terrain_dirty = true
	if self._terrain_canvas != null:
		self._terrain_canvas.queue_redraw()


func _mark_dynamic_dirty() -> void:
	self.dynamic_dirty = true
	if self._dynamic_canvas != null:
		self._dynamic_canvas.queue_redraw()


func _mark_all_dirty() -> void:
	self._mark_terrain_dirty()
	self._mark_dynamic_dirty()


func _process(delta: float) -> void:
	if self.coords.is_empty():
		return
	var need_terrain: bool = false
	var need_dynamic: bool = false
	self.pulse_time += delta
	if self._is_rotating:
		self.board_anim_t = minf(1.0, self.board_anim_t + delta / maxf(0.05, self.board_anim_duration))
		var inv: float = 1.0 - self.board_anim_t
		var ease: float = 1.0 - inv * inv * inv
		self.board_angle = lerpf(self.board_anim_from, self.board_target_angle, ease)
		if self.board_anim_t >= 1.0:
			var canonical: float = float(self.rotation_step) * (PI / 3.0)
			self.board_angle = canonical
			self.board_target_angle = canonical
			self._is_rotating = false
		self._update_rotated_centers()
		need_terrain = true
		need_dynamic = true
	if self._has_any_mole() or self._has_any_conflict() or self.hint_stage > 0:
		need_dynamic = true
	if self.wrong_flash_timer > 0.0:
		self.wrong_flash_timer -= delta
		if self.wrong_flash_timer <= 0.0:
			self.wrong_flash_cell = -1
			need_terrain = true
		need_dynamic = true
	for i in range(0, self.coords.size()):
		if float(self.cell_reveal_delay[i]) > 0.0:
			self.cell_reveal_delay[i] = float(self.cell_reveal_delay[i]) - delta
			if float(self.cell_reveal_delay[i]) <= 0.0:
				self.cell_reveal_delay[i] = 0.0
				if self.states[i] == CellState.CROSS:
					self.cell_scales[i] = 0.35
					self.cell_bounce_v[i] = 11.5
					self._spawn_grass_puff(i, 3)
					need_terrain = true
					need_dynamic = true
	if not self.domino_sfx_queue.is_empty():
		var i: int = self.domino_sfx_queue.size() - 1
		while i >= 0:
			var item: Dictionary = self.domino_sfx_queue[i]
			item["delay"] = float(item["delay"]) - delta
			if float(item["delay"]) <= 0.0:
				self.sfx_pitched_requested.emit("tap_cross", float(item["pitch"]))
				self.domino_sfx_queue.remove_at(i)
			i -= 1
	if self.memo_afterimage_timer > 0.0:
		self.memo_afterimage_timer = maxf(0.0, self.memo_afterimage_timer - delta)
		if self.memo_afterimage_timer <= 0.0:
			self.memo_afterimage_cells.clear()
		need_dynamic = true
	if self.pointer_down and not self.memo_mode and not self.is_dragging and not self.long_press_triggered and not self.is_solved and not self.is_input_locked:
		if self.active_cell >= 0 and self.states[self.active_cell] != CellState.WRONG_CROSS and self._is_tutorial_action_allowed(self.active_cell, "mole"):
			self.press_elapsed += delta
			if self.press_elapsed >= LONG_PRESS_VISUAL_START:
				need_dynamic = true
			if self.press_elapsed >= LONG_PRESS_DURATION:
				self.long_press_triggered = true
				self._trigger_long_press(self.active_cell)
				need_terrain = true
				need_dynamic = true
	for i in range(0, self.coords.size()):
		var sc: float = float(self.cell_scales[i])
		var vel: float = float(self.cell_bounce_v[i])
		if absf(sc - 1.0) > 0.002 or absf(vel) > 0.002:
			var force: float = (1.0 - sc) * 260.0
			vel = (vel + force * delta) * exp(-14.0 * delta)
			sc += vel * delta
			self.cell_scales[i] = sc
			self.cell_bounce_v[i] = vel
			if self.states[i] == CellState.MOLE:
				need_dynamic = true
			else:
				need_terrain = true
		else:
			self.cell_scales[i] = 1.0
			self.cell_bounce_v[i] = 0.0
	if not self.particles.is_empty():
		need_dynamic = true
		var i: int = self.particles.size() - 1
		while i >= 0:
			var p: Dictionary = self.particles[i]
			p["life"] = float(p["life"]) - delta
			if float(p["life"]) <= 0.0:
				self.particles.remove_at(i)
			else:
				var vel_v: Vector2 = p["vel"]
				vel_v.y += float(p["gravity"]) * delta
				p["vel"] = vel_v
				var p_pos: Vector2 = p["pos"]
				p["pos"] = p_pos + vel_v * delta
				p["rot"] = float(p["rot"]) + float(p["rot_speed"]) * delta
			i -= 1
	if not self.ripples.is_empty():
		need_dynamic = true
		var i: int = self.ripples.size() - 1
		while i >= 0:
			var rp: Dictionary = self.ripples[i]
			rp["t"] = float(rp["t"]) + delta
			if float(rp["t"]) >= float(rp["dur"]):
				self.ripples.remove_at(i)
			i -= 1
	if self.board_flash_alpha > 0.0:
		self.board_flash_alpha = maxf(0.0, self.board_flash_alpha - delta * 2.2)
		need_dynamic = true
	if self.win_wave_time >= 0.0:
		self.win_wave_time += delta
		need_dynamic = true
	if need_terrain:
		self._mark_terrain_dirty()
	if need_dynamic:
		self._mark_dynamic_dirty()


func _gui_input(event: InputEvent) -> void:
	if self.is_solved or self.is_input_locked or self.coords.is_empty():
		return
	if self._is_rotating and absf(self.board_angle - self.board_target_angle) > 0.04:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if self.memo_mode:
				self.accept_event()
				return
			var rcid: int = self._pos_to_cell(mb.position, false)
			if rcid >= 0:
				self._trigger_long_press(rcid)
				self.accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var cid: int = self._pos_to_cell(mb.position, false)
				if cid < 0:
					return
				self.pointer_down = true
				self.pointer_start_pos = mb.position
				self.last_drag_pos = mb.position
				self.active_cell = cid
				self.press_elapsed = 0.0
				self.is_dragging = false
				self.long_press_triggered = false
				self.current_stroke_undo = []
				self.stroke_visited = {}
				self.stroke_combo_idx = 0
				self.accept_event()
			else:
				if self.pointer_down:
					if self.memo_mode:
						if not self.is_dragging and self.active_cell >= 0:
							var release_cid: int = self._pos_to_cell(mb.position, false)
							if release_cid == self.active_cell:
								self._trigger_memo_tap(self.active_cell)
					elif not self.is_dragging and not self.long_press_triggered:
						self._trigger_tap(self.active_cell)
					elif self.is_dragging and not self.current_stroke_undo.is_empty():
						self.undo_stack.append(self.current_stroke_undo)
						self._emit_region_status()
						self.progress_changed.emit()
						if self.tutorial_guard_active:
							self.tutorial_step_progressed.emit()
					self.pointer_down = false
					self.is_dragging = false
					self.active_cell = -1
					self.stroke_combo_idx = 0
					self._mark_dynamic_dirty()
					self.accept_event()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if self.pointer_down and not self.long_press_triggered:
			var dist: float = mm.position.distance_to(self.pointer_start_pos)
			if self.memo_mode:
				if dist >= DRAG_THRESHOLD:
					self.is_dragging = true
				self.accept_event()
				return
			if not self.is_dragging and dist >= DRAG_THRESHOLD:
				self.is_dragging = true
				var start_state: CellState.Type = self.states[self.active_cell]
				if start_state == CellState.CROSS:
					self.drag_target_state = CellState.EMPTY
				else:
					self.drag_target_state = CellState.CROSS
				self._apply_drag_to_cell(self.active_cell)
				self.last_drag_pos = self.pointer_start_pos
			if self.is_dragging:
				self._apply_drag_segment(self.last_drag_pos, mm.position)
				self.last_drag_pos = mm.position
			self.accept_event()


func _trigger_memo_tap(cid: int) -> void:
	if cid < 0 or cid >= self.states.size():
		return
	var cur: CellState.Type = self.states[cid]
	if cur != CellState.EMPTY:
		return
	var next_memo: bool = not bool(self.memo_cells[cid])
	self.memo_cells[cid] = next_memo
	if next_memo:
		self.cell_scales[cid] = 0.84
		self.cell_bounce_v[cid] = 7.5
		self.sfx_pitched_requested.emit("ui_click", 1.12)
	else:
		self.cell_scales[cid] = 0.92
		self.cell_bounce_v[cid] = 4.5
		self.sfx_pitched_requested.emit("ui_click", 0.90)
	self.progress_changed.emit()
	self._mark_all_dirty()


func _trigger_tap(cid: int) -> void:
	if not self._is_tutorial_action_allowed(cid, "cross"):
		self.cell_bounce_v[cid] = 5.0
		self.sfx_requested.emit("ui_click", 0.05)
		self._mark_all_dirty()
		return
	if not self.tutorial_guard_active:
		self.clear_hint(false)
	var cur: CellState.Type = self.states[cid]
	if cur == CellState.MOLE or cur == CellState.WRONG_CROSS:
		self.cell_bounce_v[cid] = 6.5
		self.sfx_requested.emit("ui_click", 0.05)
		self._mark_all_dirty()
		return
	var next_state: CellState.Type = CellState.CROSS if cur == CellState.EMPTY else CellState.EMPTY
	self.undo_stack.append([{"cid": cid, "prev": cur}])
	self.states[cid] = next_state
	self.cell_reveal_delay[cid] = 0.0
	if next_state == CellState.CROSS:
		self.cell_scales[cid] = 0.42
		self.cell_bounce_v[cid] = 9.0
		self._spawn_grass_puff(cid, 4)
		self.sfx_requested.emit("tap_cross", 0.05)
	else:
		self.cell_scales[cid] = 0.85
		self.cell_bounce_v[cid] = 5.5
		self.sfx_requested.emit("erase_cross", 0.05)
	self._emit_region_status()
	self.progress_changed.emit()
	if self.tutorial_guard_active:
		self.tutorial_step_progressed.emit()
	self._mark_all_dirty()


func _apply_drag_segment(from_pos: Vector2, to_pos: Vector2) -> void:
	var seg_len: float = from_pos.distance_to(to_pos)
	var step_px: float = 6.0
	var steps: int = maxi(1, int(ceilf(seg_len / step_px)))
	for s in range(1, (steps) + 1):
		var t: float = float(s) / float(steps)
		var pt: Vector2 = from_pos.lerp(to_pos, t)
		var cid: int = self._pos_to_cell(pt, true)
		if cid >= 0:
			self.active_cell = cid
			self._apply_drag_to_cell(cid)


func _apply_drag_to_cell(cid: int) -> void:
	if self.stroke_visited.has(cid):
		return
	self.stroke_visited[cid] = true
	var cur: CellState.Type = self.states[cid]
	if cur == CellState.MOLE or cur == CellState.WRONG_CROSS:
		return
	if not self._is_tutorial_action_allowed(cid, "cross"):
		return
	if cur != self.drag_target_state:
		if not self.tutorial_guard_active:
			self.clear_hint(false)
		self.current_stroke_undo.append({"cid": cid, "prev": cur})
		self.states[cid] = self.drag_target_state
		self.cell_reveal_delay[cid] = 0.0
		var pitch: float = float(COMBO_PITCHES[mini(self.stroke_combo_idx, COMBO_PITCHES.size() - 1)])
		self.stroke_combo_idx += 1
		if self.drag_target_state == CellState.CROSS:
			self.cell_scales[cid] = 0.42
			self.cell_bounce_v[cid] = 8.5
			self._spawn_grass_puff(cid, 3)
			self.sfx_pitched_requested.emit("tap_cross", pitch)
		else:
			self.cell_scales[cid] = 0.88
			self.cell_bounce_v[cid] = 4.5
			self.sfx_pitched_requested.emit("erase_cross", pitch)
		self._mark_all_dirty()


func _trigger_long_press(cid: int) -> void:
	if not self._is_tutorial_action_allowed(cid, "mole"):
		self.cell_bounce_v[cid] = 5.0
		self.sfx_requested.emit("ui_click", 0.05)
		self._mark_all_dirty()
		return
	if not self.tutorial_guard_active:
		self.clear_hint(false)
	var cur: CellState.Type = self.states[cid]
	if cur == CellState.WRONG_CROSS:
		return
	var changes: Array = []
	if cur == CellState.MOLE:
		changes.append({"cid": cid, "prev": cur})
		self.states[cid] = CellState.EMPTY
		self._spawn_dirt_burst(cid, 7)
		self._vibrate(16, 110)
		self.sfx_requested.emit("mole_hide", 0.05)
	else:
		if not self.solution_set.is_empty() and not self.solution_set.has(cid):
			self.wrong_flash_cell = cid
			self.wrong_flash_timer = 0.40
			self.states[cid] = CellState.WRONG_CROSS
			self.cell_reveal_delay[cid] = 0.0
			self.cell_scales[cid] = 0.28
			self.cell_bounce_v[cid] = 14.0
			self._spawn_rock_chips(cid, 10)
			self.mistake_occurred.emit()
			self._vibrate(55, 255)
			self.sfx_requested.emit("error", 0.0)
			self._emit_region_status()
			self.progress_changed.emit()
			self._mark_all_dirty()
			return
		changes.append({"cid": cid, "prev": cur})
		self.states[cid] = CellState.MOLE
		self.cell_reveal_delay[cid] = 0.0
		self.cell_scales[cid] = 0.22
		self.cell_bounce_v[cid] = 16.5
		self._spawn_dirt_burst(cid, 12)
		self._vibrate(30, 200)
		if self.auto_x_enabled:
			var v: Vector2i = self.coords[cid]
			var q: int = int(v.x)
			var r: int = int(v.y)
			var s: int = -q - r
			var rid: int = int(self.regions[cid])
			var scheduled_dists: Dictionary = {}
			for i in range(0, self.coords.size()):
				if i == cid or self.states[i] != CellState.EMPTY:
					continue
				var v2: Vector2i = self.coords[i]
				var s2: int = -int(v2.x) - int(v2.y)
				var same_axis: bool = int(v2.x) == q or int(v2.y) == r or s2 == s
				var same_reg: bool = int(self.regions[i]) == rid
				if same_axis or same_reg:
					changes.append({"cid": i, "prev": CellState.EMPTY})
					self.states[i] = CellState.CROSS
					var hdist: int = maxi(absi(int(v2.x) - q), maxi(absi(int(v2.y) - r), absi(s2 - s)))
					var delay_sec: float = float(hdist) * 0.042
					self.cell_reveal_delay[i] = delay_sec
					if not scheduled_dists.has(hdist):
						scheduled_dists[hdist] = true
						var p_idx: int = clampi(hdist - 1, 0, COMBO_PITCHES.size() - 1)
						self.domino_sfx_queue.append({"delay": delay_sec, "pitch": COMBO_PITCHES[p_idx]})
	self.undo_stack.append(changes)
	var had_new_conflict: bool = self._update_conflicts()
	if self.states[cid] == CellState.MOLE:
		if had_new_conflict:
			self.mistake_occurred.emit()
			self._vibrate(48, 240)
			self.sfx_requested.emit("error", 0.0)
		else:
			self.sfx_requested.emit("mole_pop", 0.05)
			self._spawn_correct_ripple(cid, int(self.regions[cid]))
			self.board_flash_alpha = 0.18
			self.correct_mole_placed.emit(int(self.regions[cid]))
	self._emit_region_status()
	self._check_win()
	if not self.is_solved:
		self.progress_changed.emit()
		if self.tutorial_guard_active:
			self.tutorial_step_progressed.emit()
	self._mark_all_dirty()


func undo() -> bool:
	if self.undo_stack.is_empty() or self.is_solved or self.tutorial_guard_active:
		return false
	self.clear_hint(false)
	var changes: Array = self.undo_stack.pop_back()
	self.domino_sfx_queue.clear()
	var i: int = changes.size() - 1
	while i >= 0:
		var item: Dictionary = changes[i]
		var cid: int = int(item["cid"])
		if self.states[cid] != CellState.WRONG_CROSS:
			var prev: CellState.Type = item["prev"]
			self.states[cid] = prev
			self.cell_reveal_delay[cid] = 0.0
			self.cell_scales[cid] = 0.8
			self.cell_bounce_v[cid] = 5.0
		i -= 1
	self.sfx_requested.emit("undo", 0.04)
	self._update_conflicts()
	self._emit_region_status()
	self.progress_changed.emit()
	self._mark_all_dirty()
	return true


func clear_normal_crosses() -> bool:
	if self.is_solved or self.coords.is_empty() or self.tutorial_guard_active:
		return false
	var changes: Array = []
	for i in range(0, self.coords.size()):
		if self.states[i] == CellState.CROSS:
			changes.append({"cid": i, "prev": CellState.CROSS})
			self.states[i] = CellState.EMPTY
			self.cell_reveal_delay[i] = 0.0
	if changes.is_empty():
		return false
	self.clear_hint(false)
	self.domino_sfx_queue.clear()
	self.undo_stack.append(changes)
	self.sfx_requested.emit("erase_cross", 0.04)
	self._emit_region_status()
	self.progress_changed.emit()
	self._mark_all_dirty()
	return true


func can_undo() -> bool:
	return not self.undo_stack.is_empty() and not self.is_solved


func _update_conflicts() -> bool:
	var moles: Array[int] = []
	for i in range(0, self.coords.size()):
		self.conflicts[i] = false
		if self.states[i] == CellState.MOLE:
			moles.append(i)
	var any_conflict: bool = false
	for i in range(0, moles.size()):
		for j in range(i + 1, moles.size()):
			var a: int = int(moles[i])
			var b: int = int(moles[j])
			if self._cells_share_constraint(a, b):
				self.conflicts[a] = true
				self.conflicts[b] = true
				any_conflict = true
	return any_conflict


func _cells_share_constraint(a: int, b: int) -> bool:
	if a == b:
		return false
	var va: Vector2i = self.coords[a]
	var vb: Vector2i = self.coords[b]
	var sa: int = -int(va.x) - int(va.y)
	var sb: int = -int(vb.x) - int(vb.y)
	return va.x == vb.x or va.y == vb.y or sa == sb or int(self.regions[a]) == int(self.regions[b])


func _has_any_conflict() -> bool:
	for c: bool in self.conflicts:
		if c:
			return true
	return false


func _has_any_mole() -> bool:
	for st: CellState.Type in self.states:
		if st == CellState.MOLE:
			return true
	return false


func _emit_region_status() -> void:
	var status: Array = []
	status.resize(self.num_moles)
	status.fill(0)
	for i in range(0, self.coords.size()):
		if self.states[i] == CellState.MOLE:
			var rid: int = int(self.regions[i])
			if self.conflicts[i]:
				status[rid] = 2
			elif int(status[rid]) != 2:
				status[rid] = 1
	self.state_changed.emit(status)


func _check_win() -> void:
	if self._has_any_conflict():
		return
	var mole_count: int = 0
	for st: CellState.Type in self.states:
		if st == CellState.MOLE:
			mole_count += 1
	if mole_count == self.num_moles:
		self.is_solved = true
		self.win_wave_time = 0.0
		self._spawn_confetti()
		self._vibrate(75, 255)
		self.sfx_requested.emit("clear", 0.0)
		self.puzzle_solved.emit()


func _vibrate(ms: int, amplitude: int = -1) -> void:
	if self.haptics_enabled:
		HapticsHelper.vibrate(ms, amplitude)


func _rebuild_geometry_cache() -> void:
	if self.coords.is_empty():
		return
	var pad: float = 8.0
	var avail_w: float = maxf(10.0, self.size.x - pad * 2.0)
	var avail_h: float = maxf(10.0, self.size.y - pad * 2.0)
	var d: float = float(2 * self.hex_radius + 1)
	var by_w: float = avail_w / (SQRT3 * d)
	var by_h: float = avail_h / float(3 * self.hex_radius + 2)
	self.cached_hex_size = minf(by_w, by_h)
	self.cached_origin = self.size * 0.5
	var h: float = self.cached_hex_size
	var fill_rad: float = h + 0.45
	var bevel_rad: float = h * 0.88
	var memo_ring_rad: float = h * 0.87
	var m: int = self.coords.size()
	self.cached_local_centers.resize(m)
	self.cached_centers.resize(m)
	self.cached_fill_polys.clear()
	self.cached_bevel_verts.clear()
	self.cached_lip_polys.clear()
	self.cached_memo_ring_polys.clear()
	self.cached_lip_rids = PackedInt32Array()
	var inner_edges: PackedVector2Array = PackedVector2Array()
	var region_edges: PackedVector2Array = PackedVector2Array()
	var outer_edges: PackedVector2Array = PackedVector2Array()
	for i in range(0, m):
		var v: Vector2i = self.coords[i]
		var lx: float = h * SQRT3 * (float(v.x) + float(v.y) * 0.5)
		var ly: float = h * 1.5 * float(v.y)
		var local_center: Vector2 = Vector2(lx, ly)
		self.cached_local_centers[i] = local_center
		var fp: PackedVector2Array = PackedVector2Array()
		fp.resize(6)
		for k in range(0, 6):
			fp[k] = local_center + UNIT_HEX[k] * fill_rad
		self.cached_fill_polys.append(fp)
		var mr: PackedVector2Array = PackedVector2Array()
		mr.resize(7)
		for k in range(0, 6):
			mr[k] = local_center + UNIT_HEX[k] * memo_ring_rad
		mr[6] = mr[0]
		self.cached_memo_ring_polys.append(mr)
		var bv: PackedVector2Array = PackedVector2Array()
		bv.resize(6)
		for k in range(0, 6):
			bv[k] = local_center + UNIT_HEX[k] * bevel_rad
		self.cached_bevel_verts.append(bv)
		var is_perimeter: bool = false
		var rid: int = int(self.regions[i])
		for dir_idx in range(0, 6):
			var nv: Vector2i = v + HEX_DIRS[dir_idx]
			var p1: Vector2 = local_center + UNIT_HEX[dir_idx] * h
			var p2: Vector2 = local_center + UNIT_HEX[(dir_idx + 1) % 6] * h
			if self.coord_to_id.has(nv):
				var nid: int = int(self.coord_to_id[nv])
				if nid > i:
					if int(self.regions[nid]) == rid:
						inner_edges.append(p1)
						inner_edges.append(p2)
					else:
						region_edges.append(p1)
						region_edges.append(p2)
			else:
				is_perimeter = true
				outer_edges.append(p1)
				outer_edges.append(p2)
		if is_perimeter:
			self.cached_lip_polys.append(fp)
			self.cached_lip_rids.append(rid)
	self.cached_inner_edges = inner_edges
	self.cached_region_edges = region_edges
	self.cached_outer_edges = outer_edges
	self._update_rotated_centers()


func _update_rotated_centers() -> void:
	var m: int = self.cached_local_centers.size()
	if self.cached_centers.size() != m:
		self.cached_centers.resize(m)
	var ca: float = cos(self.board_angle)
	var sa: float = sin(self.board_angle)
	var ox: float = self.cached_origin.x
	var oy: float = self.cached_origin.y
	for i in range(0, m):
		var lc: Vector2 = self.cached_local_centers[i]
		self.cached_centers[i] = Vector2(ox + lc.x * ca - lc.y * sa, oy + lc.x * sa + lc.y * ca)


func _cell_center(cid: int) -> Vector2:
	if cid >= 0 and cid < self.cached_centers.size():
		return self.cached_centers[cid]
	var h: float = self.cached_hex_size
	var v: Vector2i = self.coords[cid]
	var local: Vector2 = Vector2(h * SQRT3 * (float(v.x) + float(v.y) * 0.5), h * 1.5 * float(v.y))
	return self.cached_origin + local.rotated(self.board_angle)


func _pos_to_cell(pos: Vector2, tighten_for_drag: bool) -> int:
	if self.coords.is_empty():
		return -1
	var h: float = self.cached_hex_size
	if h <= 0.1:
		return -1
	var local: Vector2 = (pos - self.cached_origin).rotated(-self.board_angle)
	var fq: float = (SQRT3 / 3.0 * local.x - 1.0 / 3.0 * local.y) / h
	var fr: float = 2.0 / 3.0 * local.y / h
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
	var key: Vector2i = Vector2i(rq, rr)
	if not self.coord_to_id.has(key):
		return -1
	var cid: int = int(self.coord_to_id[key])
	if tighten_for_drag:
		var center: Vector2 = self._cell_center(cid)
		if pos.distance_to(center) > h * 0.84:
			return -1
	return cid


func _spawn_correct_ripple(cid: int, rid: int) -> void:
	self.ripples.append({
		"cid": cid,
		"center": self._cell_center(cid),
		"color": PALETTE[rid % PALETTE.size()],
		"t": 0.0,
		"dur": 0.55
	})


func _spawn_grass_puff(cid: int, cnt: int) -> void:
	var center: Vector2 = self._cell_center(cid)
	var rid: int = int(self.regions[cid]) % PALETTE.size()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var pal_col: Color = PALETTE[rid]
	var puff_cols: Array[Color] = [self.cached_grass_dark_cols[rid], pal_col.lightened(0.28), Color("#EFE7DD")]
	for _i in range(0, cnt):
		var angle: float = rng.randf_range(0.0, TAU)
		var spd: float = rng.randf_range(26.0, 66.0)
		self.particles.append({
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


func _spawn_rock_chips(cid: int, cnt: int) -> void:
	var center: Vector2 = self._cell_center(cid)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var rock_cols: Array[Color] = [Color("#8F857E"), Color("#6E655F"), Color("#B0A69E"), Color("#E56B6B")]
	for _i in range(0, cnt):
		var angle: float = rng.randf_range(-PI * 0.95, -PI * 0.05)
		var spd: float = rng.randf_range(85.0, 195.0)
		self.particles.append({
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


func _spawn_dirt_burst(cid: int, cnt: int) -> void:
	var h: float = self.cached_hex_size
	var center: Vector2 = self._cell_center(cid) + Vector2(0, h * 0.16)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var dirt_cols: Array[Color] = [Color("#80583C"), Color("#9E7250"), Color("#BC906C"), Color("#5A4236")]
	for _i in range(0, cnt):
		var angle: float = rng.randf_range(-PI * 0.92, -PI * 0.08)
		var spd: float = rng.randf_range(70.0, 175.0)
		self.particles.append({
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
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	for _i in range(0, 42):
		self.particles.append({
			"type": "confetti",
			"pos": Vector2(rng.randf_range(20.0, self.size.x - 20.0), rng.randf_range(-30.0, self.size.y * 0.25)),
			"vel": Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-120.0, -30.0)),
			"gravity": 260.0,
			"size": rng.randf_range(6.0, 10.0),
			"color": PALETTE[rng.randi() % PALETTE.size()],
			"life": rng.randf_range(1.2, 2.2),
			"max_life": 2.2,
			"rot": rng.randf_range(0.0, TAU),
			"rot_speed": rng.randf_range(-8.0, 8.0)
		})


func _draw_terrain(c: Control) -> void:
	self.terrain_dirty = false
	if self.coords.is_empty():
		return
	var h: float = self.cached_hex_size
	var tile_diam: float = h * SQRT3
	var bevel_w: float = maxf(2.4, h * 0.13)
	var pit_top_shadow: Color = Color(0.18, 0.12, 0.08, 0.30)
	var pit_bot_light: Color = Color(1.0, 1.0, 1.0, 0.26)
	var light_dir: Vector2 = Vector2(-0.32, -0.947)
	var edge_is_hi: Array[bool] = []
	var edge_strength: Array[float] = []
	for e in range(0, 6):
		var n_world: Vector2 = EDGE_NORMALS[e].rotated(self.board_angle)
		var dot: float = n_world.dot(light_dir)
		edge_is_hi.append(dot >= 0.0)
		edge_strength.append(clampf(absf(dot) * 3.2, 0.0, 1.0))
	c.draw_set_transform(self.cached_origin + Vector2(0.0, 4.0), self.board_angle, Vector2.ONE)
	for li in range(0, self.cached_lip_polys.size()):
		var lrid: int = int(self.cached_lip_rids[li]) % PALETTE.size()
		var lip_col: Color = self.cached_dim_lip_cols[lrid] if self.memo_mode or self.hint_stage > 0 else self.cached_lip_cols[lrid]
		c.draw_colored_polygon(self.cached_lip_polys[li], lip_col)
	c.draw_set_transform(self.cached_origin, self.board_angle, Vector2.ONE)
	var memo_hi_cells: Array[int] = []
	for i in range(0, self.coords.size()):
		var rid: int = int(self.regions[i]) % PALETTE.size()
		var st: CellState.Type = self.states[i]
		var is_trampled: bool = st == CellState.CROSS and float(self.cell_reveal_delay[i]) <= 0.0
		var is_rock: bool = st == CellState.WRONG_CROSS
		var is_memo_hi: bool = self.memo_mode and st == CellState.EMPTY and i < self.memo_cells.size() and bool(self.memo_cells[i])
		var is_hint_lit: bool = self.hint_stage > 0 and (self.hint_focus_set.has(i) or self.hint_stage >= 2 and self.hint_target_set.has(i))
		var use_dim: bool = self.memo_mode and not is_memo_hi or self.hint_stage > 0 and not is_hint_lit
		if is_memo_hi:
			memo_hi_cells.append(i)
		var bv: PackedVector2Array = self.cached_bevel_verts[i]
		if is_trampled or is_rock:
			var pit_col: Color = self.cached_dim_pit_cols[rid] if is_trampled else self.cached_dim_rock_pit_cols[rid] if use_dim else self.cached_pit_cols[rid] if is_trampled else self.cached_rock_pit_cols[rid]
			c.draw_colored_polygon(self.cached_fill_polys[i], pit_col)
			for e in range(0, 6):
				var str: float = float(edge_strength[e])
				if str <= 0.02:
					continue
				if bool(edge_is_hi[e]):
					c.draw_line(bv[e], bv[(e + 1) % 6], Color(pit_top_shadow.r, pit_top_shadow.g, pit_top_shadow.b, pit_top_shadow.a * str), bevel_w * 1.15, true)
				else:
					c.draw_line(bv[e], bv[(e + 1) % 6], Color(pit_bot_light.r, pit_bot_light.g, pit_bot_light.b, pit_bot_light.a * str), 1.6, true)
		else:
			var fill_col: Color = self.cached_dim_fill_cols[rid] if use_dim else PALETTE[rid]
			var top_hi_col: Color = self.cached_dim_top_hi_cols[rid] if use_dim else self.cached_top_hi_cols[rid]
			var bot_sh_col: Color = self.cached_dim_bot_sh_cols[rid] if use_dim else self.cached_bot_sh_cols[rid]
			c.draw_colored_polygon(self.cached_fill_polys[i], fill_col)
			for e in range(0, 6):
				var str: float = float(edge_strength[e])
				if str <= 0.02:
					continue
				if bool(edge_is_hi[e]):
					c.draw_line(bv[e], bv[(e + 1) % 6], Color(top_hi_col.r, top_hi_col.g, top_hi_col.b, top_hi_col.a * str), bevel_w, true)
				else:
					c.draw_line(bv[e], bv[(e + 1) % 6], Color(bot_sh_col.r, bot_sh_col.g, bot_sh_col.b, bot_sh_col.a * str), bevel_w, true)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in range(0, self.coords.size()):
		var center: Vector2 = self.cached_centers[i]
		var rid: int = int(self.regions[i]) % PALETTE.size()
		var st: CellState.Type = self.states[i]
		var sc: float = float(self.cell_scales[i])
		var is_trampled: bool = st == CellState.CROSS and float(self.cell_reveal_delay[i]) <= 0.0
		var is_rock: bool = st == CellState.WRONG_CROSS
		var is_memo_hi: bool = self.memo_mode and st == CellState.EMPTY and i < self.memo_cells.size() and bool(self.memo_cells[i])
		var is_hint_lit: bool = self.hint_stage > 0 and (self.hint_focus_set.has(i) or self.hint_stage >= 2 and self.hint_target_set.has(i))
		var use_dim: bool = self.memo_mode and not is_memo_hi or self.hint_stage > 0 and not is_hint_lit
		if is_rock:
			if self.wrong_flash_cell != i or self.wrong_flash_timer <= 0.0:
				self._draw_buried_rock(c, center, tile_diam * 0.28 * sc)
		elif is_trampled:
			self._draw_trampled_grass(c, center, tile_diam * 0.29 * sc, rid, i, use_dim)
		elif st == CellState.EMPTY:
			self._draw_meadow_grass(c, center, tile_diam * 0.28 * sc, rid, i, use_dim)
	c.draw_set_transform(self.cached_origin, self.board_angle, Vector2.ONE)
	if not memo_hi_cells.is_empty():
		var memo_ring_w: float = maxf(2.4, h * 0.11)
		var memo_inner_glow: Color = Color(1.0, 1.0, 1.0, 0.14)
		var memo_ring_col: Color = Color(1.0, 1.0, 1.0, 0.94)
		for mcid_var: int in memo_hi_cells:
			var mcid: int = int(mcid_var)
			if mcid < self.cached_memo_ring_polys.size():
				c.draw_colored_polygon(self.cached_fill_polys[mcid], memo_inner_glow)
				c.draw_polyline(self.cached_memo_ring_polys[mcid], memo_ring_col, memo_ring_w, true)
	if not self.cached_inner_edges.is_empty():
		c.draw_multiline(self.cached_inner_edges, Color(1.0, 1.0, 1.0, 0.36), 1.2, true)
	if not self.cached_region_edges.is_empty():
		c.draw_multiline(self.cached_region_edges, Color("#7A5D4D"), 2.6, true)
	if not self.cached_outer_edges.is_empty():
		c.draw_multiline(self.cached_outer_edges, Color("#8A6D5C"), 2.8, true)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_meadow_grass(c: Control, center: Vector2, rad: float, rid: int, seed_id: int, dimmed: bool = false) -> void:
	if rad <= 1.0:
		return
	var style: int = int(GRASS_STYLE_BY_COLOR[rid % GRASS_STYLE_BY_COLOR.size()])
	var g_dark: Color = self.cached_dim_grass_dark_cols[rid] if dimmed else self.cached_grass_dark_cols[rid]
	var g_hi: Color = self.cached_dim_grass_hi_cols[rid] if dimmed else self.cached_grass_hi_cols[rid]
	var ox: float = float(seed_id * 17 % 5 - 2) * 0.45
	var cx: float = center.x + ox
	var base_y: float = center.y + rad * 0.38
	var stroke_w: float = maxf(1.8, rad * 0.22)
	var sh_col: Color = Color(g_dark.r, g_dark.g, g_dark.b, 0.18)
	c.draw_line(Vector2(cx - rad * 0.55, base_y + 1.0), Vector2(cx + rad * 0.55, base_y + 1.0), sh_col, maxf(2.0, rad * 0.24), true)
	if style == 0:
		var b_l: Vector2 = Vector2(cx - rad * 0.26, base_y)
		var b_m: Vector2 = Vector2(cx, base_y)
		var b_r: Vector2 = Vector2(cx + rad * 0.26, base_y)
		c.draw_line(b_l, Vector2(cx - rad * 0.56, center.y - rad * 0.42), g_dark, stroke_w, true)
		c.draw_line(b_m, Vector2(cx, center.y - rad * 0.72), g_dark, stroke_w * 1.08, true)
		c.draw_line(b_r, Vector2(cx + rad * 0.56, center.y - rad * 0.42), g_dark, stroke_w, true)
		c.draw_circle(Vector2(cx, center.y - rad * 0.68), stroke_w * 0.42, g_hi)
	elif style == 1:
		var x0: float = cx - rad * 0.42
		var x1: float = cx - rad * 0.08
		var x2: float = cx + rad * 0.26
		c.draw_line(Vector2(x0, base_y), Vector2(x0 + rad * 0.52, center.y - rad * 0.45), g_dark, stroke_w, true)
		c.draw_line(Vector2(x1, base_y), Vector2(x1 + rad * 0.62, center.y - rad * 0.66), g_dark, stroke_w * 1.05, true)
		c.draw_line(Vector2(x2, base_y), Vector2(x2 + rad * 0.48, center.y - rad * 0.36), g_dark, stroke_w, true)
		c.draw_circle(Vector2(x1 + rad * 0.58, center.y - rad * 0.62), stroke_w * 0.40, g_hi)
	elif style == 2:
		var x0: float = cx + rad * 0.42
		var x1: float = cx + rad * 0.08
		var x2: float = cx - rad * 0.26
		c.draw_line(Vector2(x0, base_y), Vector2(x0 - rad * 0.52, center.y - rad * 0.45), g_dark, stroke_w, true)
		c.draw_line(Vector2(x1, base_y), Vector2(x1 - rad * 0.62, center.y - rad * 0.66), g_dark, stroke_w * 1.05, true)
		c.draw_line(Vector2(x2, base_y), Vector2(x2 - rad * 0.48, center.y - rad * 0.36), g_dark, stroke_w, true)
		c.draw_circle(Vector2(x1 - rad * 0.58, center.y - rad * 0.62), stroke_w * 0.40, g_hi)
	elif style == 3:
		var leaf_r: float = maxf(2.4, rad * 0.31)
		c.draw_line(Vector2(cx, base_y), Vector2(cx, center.y - rad * 0.18), g_dark, stroke_w, true)
		var l_top: Vector2 = Vector2(cx, center.y - rad * 0.42)
		var l_left: Vector2 = Vector2(cx - rad * 0.34, center.y - rad * 0.14)
		var l_right: Vector2 = Vector2(cx + rad * 0.34, center.y - rad * 0.14)
		c.draw_circle(l_top, leaf_r, g_dark)
		c.draw_circle(l_left, leaf_r, g_dark)
		c.draw_circle(l_right, leaf_r, g_dark)
		c.draw_circle(l_top + Vector2(-leaf_r * 0.2, -leaf_r * 0.2), leaf_r * 0.36, g_hi)
		c.draw_circle(l_left + Vector2(-leaf_r * 0.2, -leaf_r * 0.2), leaf_r * 0.30, g_hi)
	elif style == 4:
		var mid: Vector2 = Vector2(cx, base_y)
		c.draw_line(mid, Vector2(cx - rad * 0.72, center.y - rad * 0.42), g_dark, stroke_w * 1.05, true)
		c.draw_line(mid, Vector2(cx + rad * 0.72, center.y - rad * 0.42), g_dark, stroke_w * 1.05, true)
		c.draw_line(mid, Vector2(cx, center.y - rad * 0.28), g_dark, stroke_w * 0.9, true)
		c.draw_circle(Vector2(cx - rad * 0.68, center.y - rad * 0.40), stroke_w * 0.40, g_hi)
		c.draw_circle(Vector2(cx + rad * 0.68, center.y - rad * 0.40), stroke_w * 0.40, g_hi)
	else:
		var mid: Vector2 = Vector2(cx, base_y)
		var lk: Vector2 = Vector2(cx - rad * 0.38, center.y - rad * 0.32)
		var rk: Vector2 = Vector2(cx + rad * 0.38, center.y - rad * 0.32)
		c.draw_line(mid, lk, g_dark, stroke_w, true)
		c.draw_line(lk, Vector2(cx - rad * 0.72, center.y - rad * 0.14), g_dark, stroke_w * 0.9, true)
		c.draw_line(mid, rk, g_dark, stroke_w, true)
		c.draw_line(rk, Vector2(cx + rad * 0.72, center.y - rad * 0.14), g_dark, stroke_w * 0.9, true)
		c.draw_circle(Vector2(cx, center.y - rad * 0.48), maxf(1.8, rad * 0.16), g_hi)


func _draw_trampled_grass(c: Control, center: Vector2, rad: float, rid: int, seed_id: int, dimmed: bool = false) -> void:
	if rad <= 1.0:
		return
	var tr_col: Color = self.cached_dim_trampled_cols[rid] if dimmed else self.cached_trampled_cols[rid]
	var crease_col: Color = Color(0.22, 0.16, 0.12, 0.24)
	var flip: float = 1.0 if seed_id % 2 == 0 else -1.0
	var w: float = maxf(1.8, rad * 0.20)
	var cy: float = center.y + rad * 0.12
	c.draw_line(Vector2(center.x - rad * 0.65, cy + rad * 0.14), Vector2(center.x + rad * 0.65, cy + rad * 0.14), crease_col, maxf(3.2, rad * 0.34), true)
	c.draw_line(Vector2(center.x - rad * 0.12, cy), Vector2(center.x - rad * 0.86, cy + rad * 0.10 * flip), tr_col, w, true)
	c.draw_line(Vector2(center.x - rad * 0.08, cy + rad * 0.08), Vector2(center.x - rad * 0.74, cy + rad * 0.30), tr_col, w * 0.88, true)
	c.draw_line(Vector2(center.x + rad * 0.12, cy), Vector2(center.x + rad * 0.86, cy - rad * 0.08 * flip), tr_col, w, true)
	c.draw_line(Vector2(center.x + rad * 0.08, cy + rad * 0.08), Vector2(center.x + rad * 0.72, cy + rad * 0.28), tr_col, w * 0.88, true)
	c.draw_circle(Vector2(center.x, cy + rad * 0.06), maxf(1.6, rad * 0.14), tr_col)


func _draw_buried_rock(c: Control, center: Vector2, rad: float) -> void:
	if rad <= 0.5:
		return
	c.draw_arc(center + Vector2(0.0, rad * 0.12), rad * 1.12, 0.0, TAU, 20, Color(0.88, 0.28, 0.26, 0.72), 2.4, true)
	var sh_pts: PackedVector2Array = PackedVector2Array([center + Vector2(-rad * 0.95, rad * 0.42), center + Vector2(-rad * 0.55, rad * 0.74), center + Vector2(rad * 0.55, rad * 0.74), center + Vector2(rad * 0.95, rad * 0.42), center + Vector2(rad * 0.55, rad * 0.18), center + Vector2(-rad * 0.55, rad * 0.18)])
	c.draw_colored_polygon(sh_pts, Color(0.22, 0.16, 0.13, 0.30))
	var rock_pts: PackedVector2Array = PackedVector2Array([center + Vector2(-rad * 0.85, rad * 0.28), center + Vector2(-rad * 0.72, -rad * 0.42), center + Vector2(-rad * 0.15, -rad * 0.78), center + Vector2(rad * 0.58, -rad * 0.54), center + Vector2(rad * 0.88, rad * 0.14), center + Vector2(rad * 0.52, rad * 0.58), center + Vector2(-rad * 0.48, rad * 0.58)])
	c.draw_colored_polygon(rock_pts, Color("#7A706A"))
	var hi_pts: PackedVector2Array = PackedVector2Array([center + Vector2(-rad * 0.62, -rad * 0.30), center + Vector2(-rad * 0.14, -rad * 0.64), center + Vector2(rad * 0.38, -rad * 0.44), center + Vector2(-rad * 0.08, -rad * 0.12)])
	c.draw_colored_polygon(hi_pts, Color("#9D938C"))
	var outline: PackedVector2Array = rock_pts.duplicate()
	outline.append(rock_pts[0])
	c.draw_polyline(outline, Color("#4D443F"), 2.0, true)
	c.draw_line(center + Vector2(rad * 0.05, -rad * 0.20), center + Vector2(rad * 0.28, rad * 0.08), Color("#4D443F"), 1.6, true)
	c.draw_line(center + Vector2(rad * 0.28, rad * 0.08), center + Vector2(rad * 0.16, rad * 0.28), Color("#4D443F"), 1.6, true)


func _draw_dynamic(c: Control) -> void:
	self.dynamic_dirty = false
	if self.coords.is_empty():
		return
	var h: float = self.cached_hex_size
	var tile_diam: float = h * SQRT3
	var charging_cid: int = -1
	var charge_progress: float = 0.0
	if self.pointer_down and not self.is_dragging and not self.long_press_triggered and self.active_cell >= 0 and self.press_elapsed >= LONG_PRESS_VISUAL_START and self.states[self.active_cell] != CellState.WRONG_CROSS:
		charging_cid = self.active_cell
		charge_progress = clampf((self.press_elapsed - LONG_PRESS_VISUAL_START) / (LONG_PRESS_DURATION - LONG_PRESS_VISUAL_START), 0.0, 1.0)
	var charging_non_mole_cid: int = charging_cid if charging_cid >= 0 and self.states[charging_cid] != CellState.MOLE else -1
	if self._has_any_conflict():
		c.draw_set_transform(self.cached_origin, self.board_angle, Vector2.ONE)
		for i in range(0, self.coords.size()):
			if self.conflicts[i]:
				var alpha: float = 0.25 + 0.22 * sin(self.pulse_time * 7.0)
				var poly: PackedVector2Array = self.cached_fill_polys[i]
				c.draw_colored_polygon(poly, Color(ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b, alpha * 0.52))
				var ring: PackedVector2Array = poly.duplicate()
				ring.append(poly[0])
				c.draw_polyline(ring, Color(ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b, 0.92), 3.0, true)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in range(0, self.coords.size()):
		if self.states[i] != CellState.MOLE:
			continue
		var center: Vector2 = self.cached_centers[i]
		var sc: float = float(self.cell_scales[i])
		var is_charging_me: bool = charging_cid == i
		var reacts_to_charge: bool = charging_non_mole_cid >= 0 and self._cells_share_constraint(i, charging_non_mole_cid)
		var tex: Texture2D = self.tex_mole_panic if self.conflicts[i] or reacts_to_charge else self.tex_mole_happy
		var jump_y: float = 0.0
		if self.win_wave_time >= 0.0:
			var norm_x: float = (center.x - (self.cached_origin.x - tile_diam * float(self.hex_radius))) / maxf(1.0, tile_diam)
			var wave_phase: float = self.win_wave_time * 7.5 - norm_x * 0.42
			if wave_phase > 0.0 and wave_phase < PI:
				jump_y = -sin(wave_phase) * tile_diam * 0.26
		var phase: float = self.pulse_time * 2.6 + float(i) * 1.37
		var breath: float = sin(phase) * 0.025
		var tilt_cycle: float = fmod(self.pulse_time * 0.55 + float(i) * 0.71, 4.0)
		var idle_rot: float = 0.0
		if tilt_cycle < 0.65:
			idle_rot = sin(tilt_cycle / 0.65 * PI) * 0.095 * (1.0 if i % 2 == 0 else -1.0)
		var shake_offset: Vector2 = Vector2.ZERO
		if is_charging_me:
			var shake_amp: float = 1.8 + charge_progress * 3.2
			shake_offset = Vector2(sin(self.pulse_time * 55.0) * shake_amp, cos(self.pulse_time * 47.0) * shake_amp * 0.5)
		elif reacts_to_charge:
			shake_offset = Vector2(sin(self.pulse_time * 48.0) * 2.4, 0.0)
			idle_rot = sin(self.pulse_time * 36.0) * 0.08
		var draw_sz: float = tile_diam * 0.80 * sc
		if is_charging_me:
			draw_sz *= 1.0 - charge_progress * 0.18
		var b_y: float = center.y + tile_diam * 0.23
		var b_rx: float = tile_diam * 0.31
		var b_ry: float = tile_diam * 0.12
		var burrow_pts: PackedVector2Array = PackedVector2Array([Vector2(center.x - b_rx, b_y), Vector2(center.x - b_rx * 0.6, b_y + b_ry), Vector2(center.x + b_rx * 0.6, b_y + b_ry), Vector2(center.x + b_rx, b_y), Vector2(center.x + b_rx * 0.6, b_y - b_ry), Vector2(center.x - b_rx * 0.6, b_y - b_ry)])
		c.draw_colored_polygon(burrow_pts, Color(0.24, 0.16, 0.11, 0.42))
		var draw_pos: Vector2 = center + shake_offset + Vector2(0.0, jump_y)
		c.draw_set_transform(draw_pos, idle_rot, Vector2(1.0 - breath, 1.0 + breath))
		var dst: Rect2 = Rect2(Vector2(-draw_sz * 0.5, -draw_sz * 0.5), Vector2(draw_sz, draw_sz))
		var mole_dimmed: bool = self.memo_mode or self.hint_stage > 0 and not self.hint_focus_set.has(i) and not (self.hint_stage >= 2 and self.hint_target_set.has(i))
		if mole_dimmed:
			c.draw_texture_rect(tex, dst, false, Color(0.84, 0.82, 0.80, 0.92))
		else:
			c.draw_texture_rect(tex, dst, false)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if self.hint_stage > 0:
		var ring_w: float = maxf(2.6, h * 0.12)
		var focus_pulse: float = 0.72 + 0.24 * sin(self.pulse_time * 3.8)
		var target_pulse: float = 0.50 + 0.50 * sin(self.pulse_time * 6.2)
		c.draw_set_transform(self.cached_origin, self.board_angle, Vector2.ONE)
		var focus_ring_col: Color = Color(1.0, 1.0, 1.0, focus_pulse if self.hint_stage == 1 else 0.86)
		var focus_glow_col: Color = Color(1.0, 1.0, 1.0, 0.14 * focus_pulse if self.hint_stage == 1 else 0.08)
		for ocid_var: int in self.hint_outline_cells:
			var ocid: int = int(ocid_var)
			if ocid >= 0 and ocid < self.cached_memo_ring_polys.size():
				if self.hint_stage >= 2 and self.hint_target_set.has(ocid):
					continue
				c.draw_colored_polygon(self.cached_fill_polys[ocid], focus_glow_col)
				c.draw_polyline(self.cached_memo_ring_polys[ocid], focus_ring_col, ring_w, true)
		if self.hint_stage >= 2:
			var t_base: Color = Color("#F5B82E") if self.hint_target_action == "mole" else ERROR_COLOR if self.hint_target_action == "uncross" else Color("#E57E48")
			var t_fill: Color = Color(t_base.r, t_base.g, t_base.b, 0.16 + 0.22 * target_pulse)
			var t_ring: Color = Color(t_base.r, t_base.g, t_base.b, 0.78 + 0.22 * target_pulse)
			var t_inner: Color = Color(1.0, 1.0, 1.0, 0.70 + 0.28 * target_pulse)
			for tcid_var: int in self.hint_target_cells:
				var tcid: int = int(tcid_var)
				if tcid >= 0 and tcid < self.cached_memo_ring_polys.size():
					c.draw_colored_polygon(self.cached_fill_polys[tcid], t_fill)
					c.draw_polyline(self.cached_memo_ring_polys[tcid], t_ring, ring_w * 1.45, true)
					c.draw_polyline(self.cached_memo_ring_polys[tcid], t_inner, maxf(1.6, ring_w * 0.55), true)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if self.memo_afterimage_timer > 0.0 and not self.memo_afterimage_cells.is_empty():
		var ratio: float = clampf(self.memo_afterimage_timer / MEMO_AFTERIMAGE_DURATION, 0.0, 1.0)
		var ease: float = ratio * ratio
		var ring_w: float = maxf(2.4, h * 0.11)
		var ghost_fill: Color = Color(1.0, 1.0, 1.0, 0.22 * ease)
		var ghost_ring: Color = Color(1.0, 1.0, 1.0, 0.90 * ease)
		c.draw_set_transform(self.cached_origin, self.board_angle, Vector2.ONE)
		for cid_var: int in self.memo_afterimage_cells:
			var cid: int = int(cid_var)
			if cid >= 0 and cid < self.cached_fill_polys.size() and cid < self.cached_memo_ring_polys.size():
				c.draw_colored_polygon(self.cached_fill_polys[cid], ghost_fill)
				c.draw_polyline(self.cached_memo_ring_polys[cid], ghost_ring, ring_w, true)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if self.wrong_flash_cell >= 0 and self.wrong_flash_timer > 0.0:
		var wc: Vector2 = self.cached_centers[self.wrong_flash_cell]
		var w_shake: Vector2 = Vector2(sin(self.pulse_time * 65.0) * 4.5, 0.0)
		var w_sz: float = tile_diam * 0.78
		var dst: Rect2 = Rect2(wc + w_shake - Vector2(w_sz * 0.5, w_sz * 0.5), Vector2(w_sz, w_sz))
		c.draw_texture_rect(self.tex_mole_panic, dst, false)
	if charging_cid >= 0:
		var cc: Vector2 = self.cached_centers[charging_cid]
		if self.states[charging_cid] != CellState.MOLE and self.tex_dirt_mound != null:
			var shake_amp: float = 1.8 + charge_progress * 3.2
			var shake_offset: Vector2 = Vector2(sin(self.pulse_time * 55.0) * shake_amp, cos(self.pulse_time * 47.0) * shake_amp * 0.5)
			var mound_sz: float = tile_diam * (0.42 + 0.38 * charge_progress)
			var dst: Rect2 = Rect2(cc + shake_offset - Vector2(mound_sz * 0.5, mound_sz * 0.45), Vector2(mound_sz, mound_sz))
			c.draw_texture_rect(self.tex_dirt_mound, dst, false)
		var ring_r: float = tile_diam * 0.38
		c.draw_arc(cc, ring_r, -PI * 0.5, -PI * 0.5 + TAU * charge_progress, 24, Color(1, 1, 1, 0.94), 3.6, true)
	for p_var in self.particles:
		var p: Dictionary = p_var
		var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var col: Color = p["color"]
		col.a = alpha
		if str(p["type"]) == "dirt":
			c.draw_circle(p["pos"], float(p["size"]), col)
		else:
			var sz: float = float(p["size"])
			var pos: Vector2 = p["pos"]
			c.draw_set_transform(pos, float(p["rot"]), Vector2.ONE)
			c.draw_rect(Rect2(-sz * 0.5, -sz * 0.3, sz, sz * 0.6), col)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if self.board_flash_alpha > 0.0:
		var flash_sb: StyleBoxFlat = StyleBoxFlat.new()
		flash_sb.bg_color = Color(1.0, 1.0, 1.0, self.board_flash_alpha)
		flash_sb.set_corner_radius_all(14)
		c.draw_style_box(flash_sb, Rect2(Vector2.ZERO, self.size))
	var side: float = minf(self.size.x, self.size.y)
	for rp_var in self.ripples:
		var rp: Dictionary = rp_var
		var prog: float = clampf(float(rp["t"]) / float(rp["dur"]), 0.0, 1.0)
		var ease_out: float = 1.0 - pow(1.0 - prog, 3.0)
		var max_r: float = side * 0.62
		var cur_r: float = tile_diam * 0.35 + max_r * ease_out
		var alpha: float = (1.0 - prog) * 0.85
		var rp_col: Color = rp["color"]
		var col: Color = rp_col.lightened(0.25)
		col.a = alpha
		var rp_cid: int = int(rp.get("cid", -1))
		var rp_center: Vector2 = self.cached_centers[rp_cid] if rp_cid >= 0 and rp_cid < self.cached_centers.size() else rp["center"]
		c.draw_arc(rp_center, cur_r, 0.0, TAU, 40, col, 6.0 * (1.0 - prog * 0.5), true)
		var white_ring: Color = Color(1.0, 1.0, 1.0, alpha * 0.9)
		c.draw_arc(rp_center, cur_r * 0.85, 0.0, TAU, 40, white_ring, 3.0, true)
