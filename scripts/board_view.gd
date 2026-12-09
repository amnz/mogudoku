class_name BoardView
extends Control

signal state_changed(region_status: Array)
signal mistake_occurred
signal correct_mole_placed(region_id: int)
signal puzzle_solved
signal sfx_requested(sfx_name: String, pitch_jitter: float)

const PALETTE: Array[Color] = [Color("#F6B6C0"), Color("#8ECAE6"), Color("#A7D7A2"), Color("#F6D67E"), Color("#C6B4E5"), Color("#F8BA8B"), Color("#88D4C5"), Color("#9EB4EA"), Color("#EE9E9E"), Color("#CBD88C")]
const ERROR_COLOR: Color = Color("#E55353")
const WRONG_CROSS_COLOR: Color = Color("#E03E3E")
const LONG_PRESS_DURATION: float = 0.26
const LONG_PRESS_VISUAL_START: float = 0.06
const DRAG_THRESHOLD: float = 12.0

var tex_mole_happy: Texture2D = null
var tex_mole_panic: Texture2D = null
var tex_dirt_mound: Texture2D = null
var board_size: int = 8
var regions: Array = []
var solution_set: Dictionary = {}
var states: Array = []
var conflicts: Array = []
var cell_scales: Array = []
var cell_bounce_v: Array = []
var undo_stack: Array = []
var auto_x_enabled: bool = false
var haptics_enabled: bool = true
var is_solved: bool = false
var is_input_locked: bool = false
var pointer_down: bool = false
var pointer_start_pos: Vector2 = Vector2.ZERO
var active_cell: Vector2i = Vector2i(-1, -1)
var press_elapsed: float = 0.0
var is_dragging: bool = false
var drag_target_state: CellState.Type = CellState.CROSS
var long_press_triggered: bool = false
var current_stroke_undo: Array = []
var stroke_visited: Dictionary = {}
var wrong_flash_cell: Vector2i = Vector2i(-1, -1)
var wrong_flash_timer: float = 0.0
var particles: Array = []
var ripples: Array = []
var board_flash_alpha: float = 0.0
var pulse_time: float = 0.0
var win_wave_time: float = -1.0


func _ready() -> void:
	self.tex_mole_happy = load("res://assets/mole_happy.png")
	self.tex_mole_panic = load("res://assets/mole_panic.png")
	self.tex_dirt_mound = load("res://assets/dirt_mound.png")
	self.mouse_filter = Control.MOUSE_FILTER_STOP


func setup_board(puzzle: Dictionary) -> void:
	self.board_size = int(puzzle["size"])
	self.regions = puzzle["regions"]
	self.solution_set.clear()
	var sol_list: Array = puzzle.get("solution", [])
	for pos_var in sol_list:
		var pos: Vector2i = pos_var
		self.solution_set[pos] = true
	self.states = []
	self.conflicts = []
	self.cell_scales = []
	self.cell_bounce_v = []
	for r in range(0, self.board_size):
		var s_row: Array[int] = []
		var c_row: Array[bool] = []
		var sc_row: Array[float] = []
		var bv_row: Array[float] = []
		s_row.resize(self.board_size)
		c_row.resize(self.board_size)
		sc_row.resize(self.board_size)
		bv_row.resize(self.board_size)
		s_row.fill(CellState.EMPTY)
		c_row.fill(false)
		sc_row.fill(1.0)
		bv_row.fill(0.0)
		self.states.append(s_row)
		self.conflicts.append(c_row)
		self.cell_scales.append(sc_row)
		self.cell_bounce_v.append(bv_row)
	self.undo_stack.clear()
	self.particles.clear()
	self.ripples.clear()
	self.board_flash_alpha = 0.0
	self.wrong_flash_cell = Vector2i(-1, -1)
	self.wrong_flash_timer = 0.0
	self.is_solved = false
	self.is_input_locked = false
	self.pointer_down = false
	self.win_wave_time = -1.0
	self._emit_region_status()
	self.queue_redraw()


func _process(delta: float) -> void:
	if self.regions.is_empty():
		return
	var needs_redraw: bool = false
	self.pulse_time += delta
	if self.wrong_flash_timer > 0.0:
		self.wrong_flash_timer -= delta
		if self.wrong_flash_timer <= 0.0:
			self.wrong_flash_cell = Vector2i(-1, -1)
		needs_redraw = true
	if self.pointer_down and not self.is_dragging and not self.long_press_triggered and not self.is_solved and not self.is_input_locked:
		if self.active_cell.x >= 0 and self.states[self.active_cell.x][self.active_cell.y] != CellState.WRONG_CROSS:
			self.press_elapsed += delta
			if self.press_elapsed >= LONG_PRESS_VISUAL_START:
				needs_redraw = true
			if self.press_elapsed >= LONG_PRESS_DURATION:
				self.long_press_triggered = true
				self._trigger_long_press(self.active_cell)
				needs_redraw = true
	for r in range(0, self.board_size):
		for c in range(0, self.board_size):
			var sc: float = float(self.cell_scales[r][c])
			var vel: float = float(self.cell_bounce_v[r][c])
			if absf(sc - 1.0) > 0.002 or absf(vel) > 0.002:
				var force: float = (1.0 - sc) * 260.0
				vel = (vel + force * delta) * exp(-14.0 * delta)
				sc += vel * delta
				self.cell_scales[r][c] = sc
				self.cell_bounce_v[r][c] = vel
				needs_redraw = true
			else:
				self.cell_scales[r][c] = 1.0
				self.cell_bounce_v[r][c] = 0.0
	if not self.particles.is_empty():
		needs_redraw = true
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
		needs_redraw = true
		var i: int = self.ripples.size() - 1
		while i >= 0:
			var rp: Dictionary = self.ripples[i]
			rp["t"] = float(rp["t"]) + delta
			if float(rp["t"]) >= float(rp["dur"]):
				self.ripples.remove_at(i)
			i -= 1
	if self.board_flash_alpha > 0.0:
		self.board_flash_alpha = maxf(0.0, self.board_flash_alpha - delta * 2.2)
		needs_redraw = true
	if self.win_wave_time >= 0.0:
		self.win_wave_time += delta
		needs_redraw = true
	if self._has_any_conflict():
		needs_redraw = true
	if needs_redraw:
		self.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if self.is_solved or self.is_input_locked or self.regions.is_empty():
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var cell: Vector2i = self._pos_to_cell(mb.position)
				if cell.x < 0:
					return
				self.pointer_down = true
				self.pointer_start_pos = mb.position
				self.active_cell = cell
				self.press_elapsed = 0.0
				self.is_dragging = false
				self.long_press_triggered = false
				self.current_stroke_undo = []
				self.stroke_visited = {}
				self.accept_event()
			else:
				if self.pointer_down:
					if not self.is_dragging and not self.long_press_triggered:
						self._trigger_tap(self.active_cell)
					elif self.is_dragging and not self.current_stroke_undo.is_empty():
						self.undo_stack.append(self.current_stroke_undo)
					self.pointer_down = false
					self.is_dragging = false
					self.active_cell = Vector2i(-1, -1)
					self.queue_redraw()
					self.accept_event()
	elif event is InputEventMouseMotion and self.pointer_down and not self.long_press_triggered:
		var mm: InputEventMouseMotion = event
		var dist: float = mm.position.distance_to(self.pointer_start_pos)
		if not self.is_dragging and dist >= DRAG_THRESHOLD:
			self.is_dragging = true
			var start_state: CellState.Type = self.states[self.active_cell.x][self.active_cell.y]
			if start_state == CellState.CROSS:
				self.drag_target_state = CellState.EMPTY
			else:
				self.drag_target_state = CellState.CROSS
			self._apply_drag_to_cell(self.active_cell)
		if self.is_dragging:
			var cell: Vector2i = self._pos_to_cell(mm.position)
			if cell.x >= 0:
				self._apply_drag_to_cell(cell)
		self.accept_event()


func _trigger_tap(cell: Vector2i) -> void:
	var cur: CellState.Type = self.states[cell.x][cell.y]
	if cur == CellState.MOLE or cur == CellState.WRONG_CROSS:
		self.cell_bounce_v[cell.x][cell.y] = 5.0
		self.sfx_requested.emit("ui_click", 0.05)
		self.queue_redraw()
		return
	var next_state: CellState.Type = CellState.CROSS if cur == CellState.EMPTY else CellState.EMPTY
	self.undo_stack.append([{"pos": cell, "prev": cur}])
	self.states[cell.x][cell.y] = next_state
	self.cell_scales[cell.x][cell.y] = 0.45 if next_state == CellState.CROSS else 1.0
	self.cell_bounce_v[cell.x][cell.y] = 8.0 if next_state == CellState.CROSS else 0.0
	self.sfx_requested.emit("tap_cross" if next_state == CellState.CROSS else "erase_cross", 0.06)
	self.queue_redraw()


func _apply_drag_to_cell(cell: Vector2i) -> void:
	if self.stroke_visited.has(cell):
		return
	self.stroke_visited[cell] = true
	var cur: CellState.Type = self.states[cell.x][cell.y]
	if cur == CellState.MOLE or cur == CellState.WRONG_CROSS:
		return
	if cur != self.drag_target_state:
		self.current_stroke_undo.append({"pos": cell, "prev": cur})
		self.states[cell.x][cell.y] = self.drag_target_state
		if self.drag_target_state == CellState.CROSS:
			self.cell_scales[cell.x][cell.y] = 0.45
			self.cell_bounce_v[cell.x][cell.y] = 7.5
			self.sfx_requested.emit("tap_cross", 0.08)
		else:
			self.sfx_requested.emit("erase_cross", 0.08)
		self.queue_redraw()


func _trigger_long_press(cell: Vector2i) -> void:
	var cur: CellState.Type = self.states[cell.x][cell.y]
	if cur == CellState.WRONG_CROSS:
		return
	var changes: Array = []
	if cur == CellState.MOLE:
		changes.append({"pos": cell, "prev": cur})
		self.states[cell.x][cell.y] = CellState.EMPTY
		self._spawn_dirt_burst(cell, 7)
		self._vibrate(14)
		self.sfx_requested.emit("mole_hide", 0.05)
	else:
		if not self.solution_set.is_empty() and not self.solution_set.has(cell):
			self.wrong_flash_cell = cell
			self.wrong_flash_timer = 0.42
			self.states[cell.x][cell.y] = CellState.WRONG_CROSS
			self.cell_scales[cell.x][cell.y] = 0.45
			self.cell_bounce_v[cell.x][cell.y] = 9.0
			self.mistake_occurred.emit()
			self._vibrate(50)
			self.sfx_requested.emit("error", 0.0)
			self._emit_region_status()
			self.queue_redraw()
			return
		changes.append({"pos": cell, "prev": cur})
		self.states[cell.x][cell.y] = CellState.MOLE
		self.cell_scales[cell.x][cell.y] = 0.22
		self.cell_bounce_v[cell.x][cell.y] = 16.5
		self._spawn_dirt_burst(cell, 12)
		self._vibrate(28)
		if self.auto_x_enabled:
			var r: int = int(cell.x)
			var c: int = int(cell.y)
			var rid: int = int(self.regions[r][c])
			for rr in range(0, self.board_size):
				for cc in range(0, self.board_size):
					if rr == r and cc == c:
						continue
					if self.states[rr][cc] != CellState.EMPTY:
						continue
					var same_line: bool = rr == r or cc == c
					var same_reg: bool = int(self.regions[rr][cc]) == rid
					var is_adj: bool = absi(rr - r) <= 1 and absi(cc - c) <= 1
					if same_line or same_reg or is_adj:
						changes.append({"pos": Vector2i(rr, cc), "prev": CellState.EMPTY})
						self.states[rr][cc] = CellState.CROSS
						self.cell_scales[rr][cc] = 0.5
						self.cell_bounce_v[rr][cc] = 6.0
	self.undo_stack.append(changes)
	var had_new_conflict: bool = self._update_conflicts()
	if self.states[cell.x][cell.y] == CellState.MOLE:
		if had_new_conflict:
			self.mistake_occurred.emit()
			self._vibrate(45)
			self.sfx_requested.emit("error", 0.0)
		else:
			self.sfx_requested.emit("mole_pop", 0.05)
			self._spawn_correct_ripple(cell, int(self.regions[cell.x][cell.y]))
			self.board_flash_alpha = 0.22
			self.correct_mole_placed.emit(int(self.regions[cell.x][cell.y]))
	self._emit_region_status()
	self._check_win()
	self.queue_redraw()


func undo() -> bool:
	if self.undo_stack.is_empty() or self.is_solved:
		return false
	var changes: Array = self.undo_stack.pop_back()
	var i: int = changes.size() - 1
	while i >= 0:
		var item: Dictionary = changes[i]
		var pos: Vector2i = item["pos"]
		if self.states[pos.x][pos.y] == CellState.WRONG_CROSS:
			continue
		var prev: CellState.Type = item["prev"]
		self.states[pos.x][pos.y] = prev
		self.cell_scales[pos.x][pos.y] = 0.8
		self.cell_bounce_v[pos.x][pos.y] = 5.0
		i -= 1
	self.sfx_requested.emit("undo", 0.04)
	self._update_conflicts()
	self._emit_region_status()
	self.queue_redraw()
	return true


func clear_normal_crosses() -> bool:
	if self.is_solved or self.regions.is_empty():
		return false
	var changes: Array = []
	for r in range(0, self.board_size):
		for c in range(0, self.board_size):
			if self.states[r][c] == CellState.CROSS:
				changes.append({"pos": Vector2i(r, c), "prev": CellState.CROSS})
				self.states[r][c] = CellState.EMPTY
	if changes.is_empty():
		return false
	self.undo_stack.append(changes)
	self.sfx_requested.emit("erase_cross", 0.04)
	self._emit_region_status()
	self.queue_redraw()
	return true


func can_undo() -> bool:
	return not self.undo_stack.is_empty() and not self.is_solved


func _spawn_correct_ripple(cell: Vector2i, rid: int) -> void:
	var rect: Rect2 = self._get_cell_rect(int(cell.x), int(cell.y))
	self.ripples.append({
		"center": rect.get_center(),
		"color": PALETTE[rid % PALETTE.size()],
		"t": 0.0,
		"dur": 0.55
	})


func _update_conflicts() -> bool:
	var moles: Array[Vector2i] = []
	for r in range(0, self.board_size):
		for c in range(0, self.board_size):
			self.conflicts[r][c] = false
			if self.states[r][c] == CellState.MOLE:
				moles.append(Vector2i(r, c))
	var any_conflict: bool = false
	for i in range(0, moles.size()):
		for j in range(i + 1, moles.size()):
			var a: Vector2i = moles[i]
			var b: Vector2i = moles[j]
			var same_row: bool = a.x == b.x
			var same_col: bool = a.y == b.y
			var same_reg: bool = int(self.regions[a.x][a.y]) == int(self.regions[b.x][b.y])
			var adj: bool = absi(int(a.x) - int(b.x)) <= 1 and absi(int(a.y) - int(b.y)) <= 1
			if same_row or same_col or same_reg or adj:
				self.conflicts[a.x][a.y] = true
				self.conflicts[b.x][b.y] = true
				any_conflict = true
	return any_conflict


func _has_any_conflict() -> bool:
	for r in range(0, self.board_size):
		for c in range(0, self.board_size):
			if bool(self.conflicts[r][c]):
				return true
	return false


func _emit_region_status() -> void:
	var status: Array = []
	status.resize(self.board_size)
	status.fill(0)
	for r in range(0, self.board_size):
		for c in range(0, self.board_size):
			if self.states[r][c] == CellState.MOLE:
				var rid: int = int(self.regions[r][c])
				if bool(self.conflicts[r][c]):
					status[rid] = 2
				elif int(status[rid]) != 2:
					status[rid] = 1
	self.state_changed.emit(status)


func _check_win() -> void:
	if self._has_any_conflict():
		return
	var mole_count: int = 0
	for r in range(0, self.board_size):
		for c in range(0, self.board_size):
			if self.states[r][c] == CellState.MOLE:
				mole_count += 1
	if mole_count == self.board_size:
		self.is_solved = true
		self.win_wave_time = 0.0
		self._spawn_confetti()
		self._vibrate(60)
		self.sfx_requested.emit("clear", 0.0)
		self.puzzle_solved.emit()


func _vibrate(ms: int) -> void:
	if self.haptics_enabled:
		Input.vibrate_handheld(ms)


func _get_cell_rect(r: int, c: int) -> Rect2:
	var side: float = minf(self.size.x, self.size.y)
	var cell_sz: float = side / float(self.board_size)
	var offset: Vector2 = Vector2((self.size.x - side) * 0.5, (self.size.y - side) * 0.5)
	return Rect2(offset + Vector2(float(c) * cell_sz, float(r) * cell_sz), Vector2(cell_sz, cell_sz))


func _pos_to_cell(pos: Vector2) -> Vector2i:
	var side: float = minf(self.size.x, self.size.y)
	var offset: Vector2 = Vector2((self.size.x - side) * 0.5, (self.size.y - side) * 0.5)
	var local: Vector2 = pos - offset
	if local.x < 0 or local.y < 0 or local.x >= side or local.y >= side:
		return Vector2i(-1, -1)
	var cell_sz: float = side / float(self.board_size)
	var c: int = int(local.x / cell_sz)
	var r: int = int(local.y / cell_sz)
	return Vector2i(clampi(r, 0, self.board_size - 1), clampi(c, 0, self.board_size - 1))


func _spawn_dirt_burst(cell: Vector2i, cnt: int) -> void:
	var rect: Rect2 = self._get_cell_rect(int(cell.x), int(cell.y))
	var center: Vector2 = rect.get_center() + Vector2(0, rect.size.y * 0.12)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var dirt_cols: Array[Color] = [Color("#80583C"), Color("#9E7250"), Color("#BC906C"), Color("#5A4236")]
	for _i in range(0, cnt):
		var angle: float = rng.randf_range(-PI * 0.92, -PI * 0.08)
		var spd: float = rng.randf_range(75.0, 190.0)
		self.particles.append({
			"type": "dirt",
			"pos": center + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-4.0, 6.0)),
			"vel": Vector2(cos(angle) * spd, sin(angle) * spd),
			"gravity": 520.0,
			"size": rng.randf_range(3.5, 7.0),
			"color": dirt_cols[rng.randi() % dirt_cols.size()],
			"life": rng.randf_range(0.28, 0.48),
			"max_life": 0.48,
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


func _draw() -> void:
	if self.regions.is_empty():
		return
	var side: float = minf(self.size.x, self.size.y)
	var cell_sz: float = side / float(self.board_size)
	for r in range(0, self.board_size):
		for c in range(0, self.board_size):
			var rid: int = int(self.regions[r][c])
			var base_col: Color = PALETTE[rid % PALETTE.size()]
			var rect: Rect2 = self._get_cell_rect(r, c)
			var inner: Rect2 = rect.grow(-2.2)
			var shadow_col: Color = base_col.darkened(0.14)
			var sb: StyleBoxFlat = StyleBoxFlat.new()
			sb.bg_color = base_col
			sb.set_corner_radius_all(8)
			sb.border_width_bottom = 3
			sb.border_color = shadow_col
			self.draw_style_box(sb, inner)
			if bool(self.conflicts[r][c]):
				var alpha: float = 0.25 + 0.22 * sin(self.pulse_time * 7.0)
				var err_sb: StyleBoxFlat = StyleBoxFlat.new()
				err_sb.bg_color = Color(ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b, alpha * 0.6)
				err_sb.border_color = Color(ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b, 0.9)
				err_sb.set_border_width_all(3)
				err_sb.set_corner_radius_all(8)
				self.draw_style_box(err_sb, inner)
	for r in range(0, self.board_size):
		for c in range(0, self.board_size):
			var rect: Rect2 = self._get_cell_rect(r, c)
			var center: Vector2 = rect.get_center()
			var st: CellState.Type = self.states[r][c]
			var sc: float = float(self.cell_scales[r][c])
			var is_charging: bool = self.pointer_down and not self.is_dragging and not self.long_press_triggered and self.active_cell == Vector2i(r, c) and self.press_elapsed >= LONG_PRESS_VISUAL_START and st != CellState.WRONG_CROSS
			var shake_offset: Vector2 = Vector2.ZERO
			var progress: float = 0.0
			if is_charging:
				progress = clampf((self.press_elapsed - LONG_PRESS_VISUAL_START) / (LONG_PRESS_DURATION - LONG_PRESS_VISUAL_START), 0.0, 1.0)
				var shake_amp: float = 2.0 + progress * 3.5
				shake_offset = Vector2(sin(self.pulse_time * 55.0) * shake_amp, cos(self.pulse_time * 47.0) * shake_amp * 0.5)
			if self.wrong_flash_cell == Vector2i(r, c) and self.wrong_flash_timer > 0.0:
				var w_shake: Vector2 = Vector2(sin(self.pulse_time * 65.0) * 5.0, 0.0)
				var w_sz: float = cell_sz * 0.85
				var dst: Rect2 = Rect2(center + w_shake - Vector2(w_sz * 0.5, w_sz * 0.5), Vector2(w_sz, w_sz))
				self.draw_texture_rect(self.tex_mole_panic, dst, false)
			elif st == CellState.WRONG_CROSS:
				self._draw_cozy_cross(center, cell_sz * 0.25 * sc, true)
			elif st == CellState.CROSS and not is_charging:
				self._draw_cozy_cross(center, cell_sz * 0.25 * sc, false)
			elif st == CellState.MOLE:
				var tex: Texture2D = self.tex_mole_panic if bool(self.conflicts[r][c]) else self.tex_mole_happy
				var jump_y: float = 0.0
				if self.win_wave_time >= 0.0:
					var wave_phase: float = self.win_wave_time * 7.5 - float(c) * 0.45 - float(r) * 0.2
					if wave_phase > 0.0 and wave_phase < PI:
						jump_y = -sin(wave_phase) * cell_sz * 0.28
				var draw_sz: float = cell_sz * 0.88 * sc
				if is_charging:
					draw_sz *= 1.0 - progress * 0.18
				var dst: Rect2 = Rect2(center + shake_offset + Vector2(-draw_sz * 0.5, -draw_sz * 0.5 + jump_y), Vector2(draw_sz, draw_sz))
				self.draw_texture_rect(tex, dst, false)
			elif is_charging and self.tex_dirt_mound != null:
				var mound_sz: float = cell_sz * (0.45 + 0.42 * progress)
				var dst: Rect2 = Rect2(center + shake_offset - Vector2(mound_sz * 0.5, mound_sz * 0.45), Vector2(mound_sz, mound_sz))
				self.draw_texture_rect(self.tex_dirt_mound, dst, false)
			if is_charging:
				var ring_r: float = cell_sz * 0.40
				self.draw_arc(center, ring_r, -PI * 0.5, -PI * 0.5 + TAU * progress, 24, Color(1, 1, 1, 0.92), 4.0, true)
	for p_var in self.particles:
		var p: Dictionary = p_var
		var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var col: Color = p["color"]
		col.a = alpha
		if str(p["type"]) == "dirt":
			self.draw_circle(p["pos"], float(p["size"]), col)
		else:
			var sz: float = float(p["size"])
			var pos: Vector2 = p["pos"]
			self.draw_set_transform(pos, float(p["rot"]), Vector2.ONE)
			self.draw_rect(Rect2(-sz * 0.5, -sz * 0.3, sz, sz * 0.6), col)
			self.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if self.board_flash_alpha > 0.0:
		var off_f: Vector2 = Vector2((self.size.x - side) * 0.5, (self.size.y - side) * 0.5)
		var flash_sb: StyleBoxFlat = StyleBoxFlat.new()
		flash_sb.bg_color = Color(1.0, 1.0, 1.0, self.board_flash_alpha)
		flash_sb.set_corner_radius_all(12)
		self.draw_style_box(flash_sb, Rect2(off_f, Vector2(side, side)))
	for rp_var in self.ripples:
		var rp: Dictionary = rp_var
		var prog: float = clampf(float(rp["t"]) / float(rp["dur"]), 0.0, 1.0)
		var ease_out: float = 1.0 - pow(1.0 - prog, 3.0)
		var max_r: float = side * 0.65
		var cur_r: float = cell_sz * 0.35 + max_r * ease_out
		var alpha: float = (1.0 - prog) * 0.85
		var rp_col: Color = rp["color"]
		var col: Color = rp_col.lightened(0.25)
		col.a = alpha
		self.draw_arc(rp["center"], cur_r, 0.0, TAU, 48, col, 6.0 * (1.0 - prog * 0.5), true)
		var white_ring: Color = Color(1.0, 1.0, 1.0, alpha * 0.9)
		self.draw_arc(rp["center"], cur_r * 0.85, 0.0, TAU, 48, white_ring, 3.0, true)


func _draw_cozy_cross(center: Vector2, half_len: float, is_wrong: bool) -> void:
	var w: float = maxf(4.0, half_len * 0.42)
	var d1: Vector2 = Vector2(-half_len, -half_len)
	var d2: Vector2 = Vector2(half_len, half_len)
	var d3: Vector2 = Vector2(half_len, -half_len)
	var d4: Vector2 = Vector2(-half_len, half_len)
	if is_wrong:
		var halo_w: float = w + 4.5
		var halo_col: Color = Color(1.0, 1.0, 1.0, 0.92)
		self.draw_line(center + d1, center + d2, halo_col, halo_w, true)
		self.draw_line(center + d3, center + d4, halo_col, halo_w, true)
		for pt: Vector2 in [d1, d2, d3, d4]:
			self.draw_circle(center + pt, halo_w * 0.5, halo_col)
		self.draw_line(center + d1, center + d2, WRONG_CROSS_COLOR, w, true)
		self.draw_line(center + d3, center + d4, WRONG_CROSS_COLOR, w, true)
		for pt: Vector2 in [d1, d2, d3, d4]:
			self.draw_circle(center + pt, w * 0.5, WRONG_CROSS_COLOR)
	else:
		var shadow_col: Color = Color(0.25, 0.18, 0.14, 0.18)
		var white_col: Color = Color(1.0, 1.0, 1.0, 0.94)
		var sh: Vector2 = Vector2(0, 2.0)
		self.draw_line(center + d1 + sh, center + d2 + sh, shadow_col, w, true)
		self.draw_line(center + d3 + sh, center + d4 + sh, shadow_col, w, true)
		self.draw_line(center + d1, center + d2, white_col, w, true)
		self.draw_line(center + d3, center + d4, white_col, w, true)
		for pt: Vector2 in [d1, d2, d3, d4]:
			self.draw_circle(center + pt, w * 0.5, white_col)
