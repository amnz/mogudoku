class_name HexBoardView
extends Control

signal state_changed(region_status: Array)
signal mistake_occurred
signal correct_mole_placed(region_id: int)
signal puzzle_solved
signal guide_axis_changed(axis_idx: int)
signal memo_mode_changed(enabled: bool)
signal sfx_requested(sfx_name: String, pitch_jitter: float)
signal sfx_pitched_requested(sfx_name: String, pitch: float)

const PALETTE: Array[Color] = [Color("#F5A3B7"), Color("#7DC4E8"), Color("#8FD18E"), Color("#F7D46B"), Color("#C3A6E8"), Color("#F5A875"), Color("#6EC9BD"), Color("#8E9FE8"), Color("#E67E7E"), Color("#C9D977"), Color("#D6B494")]
const GRASS_STYLE_BY_COLOR: Array[int] = [1, 1, 0, 0, 3, 4, 4, 2, 2, 3, 5]
const COMBO_PITCHES: Array[float] = [0.96, 1.02, 1.08, 1.15, 1.22, 1.30, 1.38, 1.47, 1.56, 1.65]
const ERROR_COLOR: Color = Color("#E55353")
const GUIDE_BTN_BG: Color = Color("#FFFFFF")
const GUIDE_BTN_ACTIVE: Color = Color("#5A9E8F")
const GUIDE_ICON_DARK: Color = Color("#4A352B")
const LONG_PRESS_DURATION: float = 0.26
const LONG_PRESS_VISUAL_START: float = 0.06
const DRAG_THRESHOLD: float = 12.0
const MEMO_AFTERIMAGE_DURATION: float = 0.42
const SQRT3: float = 1.7320508075688772
const UNIT_HEX: Array[Vector2] = [Vector2(0.8660254038, -0.5), Vector2(0.8660254038, 0.5), Vector2(0.0, 1.0), Vector2(-0.8660254038, 0.5), Vector2(-0.8660254038, -0.5), Vector2(0.0, -1.0)]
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
var cached_centers: PackedVector2Array = PackedVector2Array()
var cached_fill_polys: Array[PackedVector2Array] = []
var cached_bevel_top: Array[PackedVector2Array] = []
var cached_bevel_bot: Array[PackedVector2Array] = []
var cached_lip_polys: Array[PackedVector2Array] = []
var cached_memo_ring_polys: Array[PackedVector2Array] = []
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
var active_guide_axis: int = -1
var memo_mode: bool = false
var memo_cells: Array[bool] = []
var memo_afterimage_cells: Array[int] = []
var memo_afterimage_timer: float = 0.0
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
	var terrain_cb: Callable = self._draw_terrain
	self._terrain_canvas.draw.connect(terrain_cb.bind(self._terrain_canvas))
	self.add_child(self._terrain_canvas)
	self._dynamic_canvas = Control.new()
	self._dynamic_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	self._dynamic_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dynamic_cb: Callable = self._draw_dynamic
	self._dynamic_canvas.draw.connect(dynamic_cb.bind(self._dynamic_canvas))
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
	self.memo_mode = enabled
	self.sfx_requested.emit("ui_click", 0.04)
	self.memo_mode_changed.emit(self.memo_mode)
	self._mark_all_dirty()


func toggle_guide_axis(axis_idx: int) -> int:
	if self.active_guide_axis == axis_idx:
		self.active_guide_axis = -1
	else:
		self.active_guide_axis = axis_idx
	self.sfx_requested.emit("ui_click", 0.04)
	self.guide_axis_changed.emit(self.active_guide_axis)
	self._mark_terrain_dirty()
	return self.active_guide_axis


static func draw_guide_arrow_icon(ctrl: Control, axis_idx: int, is_active: bool) -> void:
	var c: Vector2 = ctrl.size * 0.5
	var col: Color = Color.WHITE if is_active else GUIDE_ICON_DARK
	var dir: Vector2 = Vector2(1.0, 0.0)
	if axis_idx == 0:
		dir = Vector2(0.5, 0.8660254).normalized()
	elif axis_idx == 1:
		dir = Vector2(-0.5, 0.8660254).normalized()
	else:
		dir = Vector2(1.0, 0.0)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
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
	var rail_col: Color = Color(col.r, col.g, col.b, 0.45)
	var rail_off: float = 7.2
	var rail_half: float = 6.2
	ctrl.draw_line(c + perp * rail_off - dir * rail_half, c + perp * rail_off + dir * rail_half, rail_col, 1.6, true)
	ctrl.draw_line(c - perp * rail_off - dir * rail_half, c - perp * rail_off + dir * rail_half, rail_col, 1.6, true)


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
	self.undo_stack.clear()
	self.domino_sfx_queue.clear()
	self.particles.clear()
	self.ripples.clear()
	self.board_flash_alpha = 0.0
	self.wrong_flash_cell = -1
	self.wrong_flash_timer = 0.0
	self.active_guide_axis = -1
	self.is_solved = false
	self.is_input_locked = false
	self.pointer_down = false
	self.active_cell = -1
	self.stroke_combo_idx = 0
	self.win_wave_time = -1.0
	self._rebuild_geometry_cache()
	self.guide_axis_changed.emit(self.active_guide_axis)
	self.memo_mode_changed.emit(false)
	self._emit_region_status()
	self._mark_all_dirty()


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
	if self._has_any_mole() or self._has_any_conflict():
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
		if self.active_cell >= 0 and self.states[self.active_cell] != CellState.WRONG_CROSS:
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
				continue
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
	self._mark_all_dirty()


func _trigger_tap(cid: int) -> void:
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
	if cur != self.drag_target_state:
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
	self._mark_all_dirty()


func undo() -> bool:
	if self.undo_stack.is_empty() or self.is_solved:
		return false
	var changes: Array = self.undo_stack.pop_back()
	self.domino_sfx_queue.clear()
	var i: int = changes.size() - 1
	while i >= 0:
		var item: Dictionary = changes[i]
		var cid: int = int(item["cid"])
		if self.states[cid] == CellState.WRONG_CROSS:
			continue
		var prev: CellState.Type = item["prev"]
		self.states[cid] = prev
		self.cell_reveal_delay[cid] = 0.0
		self.cell_scales[cid] = 0.8
		self.cell_bounce_v[cid] = 5.0
		i -= 1
	self.sfx_requested.emit("undo", 0.04)
	self._update_conflicts()
	self._emit_region_status()
	self._mark_all_dirty()
	return true


func clear_normal_crosses() -> bool:
	if self.is_solved or self.coords.is_empty():
		return false
	var changes: Array = []
	for i in range(0, self.coords.size()):
		if self.states[i] == CellState.CROSS:
			changes.append({"cid": i, "prev": CellState.CROSS})
			self.states[i] = CellState.EMPTY
			self.cell_reveal_delay[i] = 0.0
	if changes.is_empty():
		return false
	self.domino_sfx_queue.clear()
	self.undo_stack.append(changes)
	self.sfx_requested.emit("erase_cross", 0.04)
	self._emit_region_status()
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
	var pad: float = 6.0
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
	self.cached_centers.resize(m)
	self.cached_fill_polys.clear()
	self.cached_bevel_top.clear()
	self.cached_bevel_bot.clear()
	self.cached_lip_polys.clear()
	self.cached_memo_ring_polys.clear()
	self.cached_lip_rids = PackedInt32Array()
	var inner_edges: PackedVector2Array = PackedVector2Array()
	var region_edges: PackedVector2Array = PackedVector2Array()
	var outer_edges: PackedVector2Array = PackedVector2Array()
	var rail_q: PackedVector2Array = PackedVector2Array()
	var rail_s: PackedVector2Array = PackedVector2Array()
	var rail_r: PackedVector2Array = PackedVector2Array()
	for i in range(0, m):
		var v: Vector2i = self.coords[i]
		var cx: float = self.cached_origin.x + h * SQRT3 * (float(v.x) + float(v.y) * 0.5)
		var cy: float = self.cached_origin.y + h * 1.5 * float(v.y)
		var center: Vector2 = Vector2(cx, cy)
		self.cached_centers[i] = center
		var fp: PackedVector2Array = PackedVector2Array()
		fp.resize(6)
		for k in range(0, 6):
			fp[k] = center + UNIT_HEX[k] * fill_rad
		self.cached_fill_polys.append(fp)
		var mr: PackedVector2Array = PackedVector2Array()
		mr.resize(7)
		for k in range(0, 6):
			mr[k] = center + UNIT_HEX[k] * memo_ring_rad
		mr[6] = mr[0]
		self.cached_memo_ring_polys.append(mr)
		var bt: PackedVector2Array = PackedVector2Array([center + UNIT_HEX[3] * bevel_rad, center + UNIT_HEX[4] * bevel_rad, center + UNIT_HEX[5] * bevel_rad, center + UNIT_HEX[0] * bevel_rad])
		self.cached_bevel_top.append(bt)
		var bb: PackedVector2Array = PackedVector2Array([center + UNIT_HEX[0] * bevel_rad, center + UNIT_HEX[1] * bevel_rad, center + UNIT_HEX[2] * bevel_rad, center + UNIT_HEX[3] * bevel_rad])
		self.cached_bevel_bot.append(bb)
		var has_br: bool = self.coord_to_id.has(v + HEX_DIRS[1])
		var has_bl: bool = self.coord_to_id.has(v + HEX_DIRS[2])
		if not has_br or not has_bl:
			var lp: PackedVector2Array = PackedVector2Array()
			lp.resize(6)
			var lip_c: Vector2 = center + Vector2(0.0, 4.0)
			for k in range(0, 6):
				lp[k] = lip_c + UNIT_HEX[k] * fill_rad
			self.cached_lip_polys.append(lp)
			self.cached_lip_rids.append(int(self.regions[i]))
		var rid: int = int(self.regions[i])
		var s: int = -int(v.x) - int(v.y)
		for dir_idx in range(0, 6):
			var nv: Vector2i = v + HEX_DIRS[dir_idx]
			var p1: Vector2 = center + UNIT_HEX[dir_idx] * h
			var p2: Vector2 = center + UNIT_HEX[(dir_idx + 1) % 6] * h
			if self.coord_to_id.has(nv):
				var nid: int = int(self.coord_to_id[nv])
				if nid > i:
					if int(self.regions[nid]) == rid:
						inner_edges.append(p1)
						inner_edges.append(p2)
					else:
						region_edges.append(p1)
						region_edges.append(p2)
					var ns: int = -int(nv.x) - int(nv.y)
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
				rail_q.append(p1)
				rail_q.append(p2)
				rail_s.append(p1)
				rail_s.append(p2)
				rail_r.append(p1)
				rail_r.append(p2)
	self.cached_inner_edges = inner_edges
	self.cached_region_edges = region_edges
	self.cached_outer_edges = outer_edges
	self.cached_axis_rails = [rail_q, rail_s, rail_r]


func _cell_center(cid: int) -> Vector2:
	if cid >= 0 and cid < self.cached_centers.size():
		return self.cached_centers[cid]
	var h: float = self.cached_hex_size
	var v: Vector2i = self.coords[cid]
	return self.cached_origin + Vector2(h * SQRT3 * (float(v.x) + float(v.y) * 0.5), h * 1.5 * float(v.y))


func _pos_to_cell(pos: Vector2, tighten_for_drag: bool) -> int:
	if self.coords.is_empty():
		return -1
	var h: float = self.cached_hex_size
	if h <= 0.1:
		return -1
	var local: Vector2 = pos - self.cached_origin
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
	var lane_light_tint: Color = Color(1.0, 1.0, 1.0, 0.30)
	var lane_dim_tint: Color = Color(0.20, 0.14, 0.10, 0.08)
	for li in range(0, self.cached_lip_polys.size()):
		var lrid: int = int(self.cached_lip_rids[li]) % PALETTE.size()
		var lip_col: Color = self.cached_dim_lip_cols[lrid] if self.memo_mode else self.cached_lip_cols[lrid]
		c.draw_colored_polygon(self.cached_lip_polys[li], lip_col)
	var memo_ring_w: float = maxf(2.4, h * 0.11)
	var memo_inner_glow: Color = Color(1.0, 1.0, 1.0, 0.14)
	var memo_ring_col: Color = Color(1.0, 1.0, 1.0, 0.94)
	for i in range(0, self.coords.size()):
		var center: Vector2 = self.cached_centers[i]
		var rid: int = int(self.regions[i]) % PALETTE.size()
		var st: CellState.Type = self.states[i]
		var sc: float = float(self.cell_scales[i])
		var is_trampled: bool = st == CellState.CROSS and float(self.cell_reveal_delay[i]) <= 0.0
		var is_rock: bool = st == CellState.WRONG_CROSS
		var is_memo_hi: bool = self.memo_mode and st == CellState.EMPTY and i < self.memo_cells.size() and bool(self.memo_cells[i])
		var use_dim: bool = self.memo_mode and not is_memo_hi
		if is_trampled or is_rock:
			var pit_col: Color = self.cached_dim_pit_cols[rid] if is_trampled else self.cached_dim_rock_pit_cols[rid] if use_dim else self.cached_pit_cols[rid] if is_trampled else self.cached_rock_pit_cols[rid]
			c.draw_colored_polygon(self.cached_fill_polys[i], pit_col)
			c.draw_polyline(self.cached_bevel_top[i], pit_top_shadow, bevel_w * 1.15, true)
			c.draw_polyline(self.cached_bevel_bot[i], pit_bot_light, 1.6, true)
		else:
			var fill_col: Color = self.cached_dim_fill_cols[rid] if use_dim else PALETTE[rid]
			var top_hi_col: Color = self.cached_dim_top_hi_cols[rid] if use_dim else self.cached_top_hi_cols[rid]
			var bot_sh_col: Color = self.cached_dim_bot_sh_cols[rid] if use_dim else self.cached_bot_sh_cols[rid]
			c.draw_colored_polygon(self.cached_fill_polys[i], fill_col)
			c.draw_polyline(self.cached_bevel_top[i], top_hi_col, bevel_w, true)
			c.draw_polyline(self.cached_bevel_bot[i], bot_sh_col, bevel_w, true)
		if self.active_guide_axis >= 0:
			var v: Vector2i = self.coords[i]
			var lane_val: int = int(v.x) if self.active_guide_axis == 0 else -int(v.x) - int(v.y) if self.active_guide_axis == 1 else int(v.y)
			if (lane_val + 100) % 2 == 0:
				c.draw_colored_polygon(self.cached_fill_polys[i], lane_light_tint)
			else:
				c.draw_colored_polygon(self.cached_fill_polys[i], lane_dim_tint)
		if is_rock:
			if self.wrong_flash_cell != i or self.wrong_flash_timer <= 0.0:
				self._draw_buried_rock(c, center, tile_diam * 0.28 * sc)
		elif is_trampled:
			self._draw_trampled_grass(c, center, tile_diam * 0.29 * sc, rid, i, use_dim)
		elif st == CellState.EMPTY:
			self._draw_meadow_grass(c, center, tile_diam * 0.28 * sc, rid, i, use_dim)
		if is_memo_hi and i < self.cached_memo_ring_polys.size():
			c.draw_colored_polygon(self.cached_fill_polys[i], memo_inner_glow)
			c.draw_polyline(self.cached_memo_ring_polys[i], memo_ring_col, memo_ring_w, true)
	if not self.cached_inner_edges.is_empty():
		c.draw_multiline(self.cached_inner_edges, Color(1.0, 1.0, 1.0, 0.36), 1.2, true)
	if not self.cached_region_edges.is_empty():
		c.draw_multiline(self.cached_region_edges, Color("#7A5D4D"), 2.6, true)
	if not self.cached_outer_edges.is_empty():
		c.draw_multiline(self.cached_outer_edges, Color("#8A6D5C"), 2.8, true)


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
	for i in range(0, self.coords.size()):
		if self.conflicts[i]:
			var alpha: float = 0.25 + 0.22 * sin(self.pulse_time * 7.0)
			var poly: PackedVector2Array = self.cached_fill_polys[i]
			c.draw_colored_polygon(poly, Color(ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b, alpha * 0.52))
			var ring: PackedVector2Array = poly.duplicate()
			ring.append(poly[0])
			c.draw_polyline(ring, Color(ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b, 0.92), 3.0, true)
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
			var v: Vector2i = self.coords[i]
			var wave_phase: float = self.win_wave_time * 7.5 - float(int(v.x) + self.hex_radius) * 0.42 - float(int(v.y) + self.hex_radius) * 0.22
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
		if self.memo_mode:
			c.draw_texture_rect(tex, dst, false, Color(0.84, 0.82, 0.80, 0.92))
		else:
			c.draw_texture_rect(tex, dst, false)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if self.memo_afterimage_timer > 0.0 and not self.memo_afterimage_cells.is_empty():
		var ratio: float = clampf(self.memo_afterimage_timer / MEMO_AFTERIMAGE_DURATION, 0.0, 1.0)
		var ease: float = ratio * ratio
		var ring_w: float = maxf(2.4, h * 0.11)
		var ghost_fill: Color = Color(1.0, 1.0, 1.0, 0.22 * ease)
		var ghost_ring: Color = Color(1.0, 1.0, 1.0, 0.90 * ease)
		for cid_var: int in self.memo_afterimage_cells:
			var cid: int = int(cid_var)
			if cid >= 0 and cid < self.cached_fill_polys.size() and cid < self.cached_memo_ring_polys.size():
				c.draw_colored_polygon(self.cached_fill_polys[cid], ghost_fill)
				c.draw_polyline(self.cached_memo_ring_polys[cid], ghost_ring, ring_w, true)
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
		c.draw_arc(rp["center"], cur_r, 0.0, TAU, 40, col, 6.0 * (1.0 - prog * 0.5), true)
		var white_ring: Color = Color(1.0, 1.0, 1.0, alpha * 0.9)
		c.draw_arc(rp["center"], cur_r * 0.85, 0.0, TAU, 40, white_ring, 3.0, true)
