class_name HexCalendarView
extends Control

signal day_selected(year: int, month: int, day: int)
signal stamp_landed(year: int, month: int, day: int)

const WEEKDAY_LABELS: Array[String] = ["日", "月", "火", "水", "木", "金", "土"]

var font_bold: Font = null
var font_extrabold: Font = null
var tex_mole_happy: Texture2D = null
var view_year: int = 2026
var view_month: int = 12
var today_year: int = 2026
var today_month: int = 12
var today_day: int = 1
var selected_day: int = 1
var day_records: Dictionary = {}
var pressed_day: int = -1
var stamp_target_day: int = -1
var stamp_anim_active: bool = false
var stamp_timer: float = 0.0
var stamp_impact_fired: bool = false
var stamp_show_callout: bool = false
var particles: Array = []
var idle_time: float = 0.0


func _ready() -> void:
	self.mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-Bold.ttf"):
		self.font_bold = load("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf"):
		self.font_extrabold = load("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf")
	if ResourceLoader.exists("res://assets/mole_happy.png"):
		self.tex_mole_happy = load("res://assets/mole_happy.png")


func setup_month(year: int, month: int, stats_mgr: StatsManager, sel_day: int = -1) -> void:
	var t_dict: Dictionary = Time.get_date_dict_from_system()
	self.today_year = int(t_dict["year"])
	self.today_month = int(t_dict["month"])
	self.today_day = int(t_dict["day"])
	self.view_year = year
	self.view_month = month
	self.day_records.clear()
	var days_cnt: int = StatsManager.get_days_in_month(year, month)
	if stats_mgr != null:
		for d in range(1, (days_cnt) + 1):
			var k: String = StatsManager.make_date_key(year, month, d)
			var rec: Dictionary = stats_mgr.get_daily_record(k)
			if not rec.is_empty():
				var no_mis: bool = bool(rec.get("no_mistake", int(rec.get("mistakes", 1)) == 0))
				self.day_records[d] = {
					"cleared": true,
					"no_mistake": no_mis,
					"time": float(rec.get("time", -1.0))
				}
	if sel_day >= 1 and sel_day <= days_cnt:
		self.selected_day = sel_day
	elif year == self.today_year and month == self.today_month:
		self.selected_day = self.today_day
	else:
		self.selected_day = days_cnt
	self.stamp_anim_active = false
	self.stamp_target_day = -1
	self.stamp_show_callout = false
	self.particles.clear()
	self.queue_redraw()


func play_stamp_animation(target_day: int) -> void:
	self.stamp_target_day = target_day
	self.selected_day = target_day
	self.stamp_anim_active = true
	self.stamp_timer = 0.0
	self.stamp_impact_fired = false
	self.stamp_show_callout = false
	self.particles.clear()
	self.queue_redraw()


func _is_future_day(d: int) -> bool:
	if self.view_year > self.today_year:
		return true
	if self.view_year < self.today_year:
		return false
	if self.view_month > self.today_month:
		return true
	if self.view_month < self.today_month:
		return false
	return d > self.today_day


func _is_today_day(d: int) -> bool:
	return self.view_year == self.today_year and self.view_month == self.today_month and d == self.today_day


func _process(delta: float) -> void:
	if not self.is_visible_in_tree():
		return
	var needs_redraw: bool = false
	if self.stamp_anim_active:
		self.stamp_timer += delta
		needs_redraw = true
		if not self.stamp_impact_fired and self.stamp_timer >= 0.62:
			self.stamp_impact_fired = true
			self.stamp_show_callout = true
			self._spawn_stamp_particles(self.stamp_target_day)
			self.stamp_landed.emit(self.view_year, self.view_month, self.stamp_target_day)
		if self.stamp_timer >= 2.6:
			self.stamp_anim_active = false
	if not self.particles.is_empty():
		needs_redraw = true
		var alive: Array = []
		for p_var: Dictionary in self.particles:
			var p: Dictionary = p_var
			p["life"] = float(p["life"]) + delta
			if float(p["life"]) < float(p["max_life"]):
				var vel: Vector2 = p["vel"]
				vel.y += 280.0 * delta
				p["vel"] = vel
				var p_pos: Vector2 = p["pos"]
				p["pos"] = p_pos + vel * delta
				alive.append(p)
		self.particles = alive
	if self.stamp_show_callout:
		self.idle_time += delta
		needs_redraw = true
	if needs_redraw:
		self.queue_redraw()


func _grid_metrics() -> Dictionary:
	var header_h: float = 30.0
	var start_dow: int = StatsManager.get_weekday(self.view_year, self.view_month, 1)
	var days_cnt: int = StatsManager.get_days_in_month(self.view_year, self.view_month)
	var total_slots: int = start_dow + days_cnt
	var num_rows: int = int(ceilf(float(total_slots) / 7.0))
	num_rows = clampi(num_rows, 5, 6)
	var pad_x: float = 8.0
	var pad_bot: float = 8.0
	var col_w: float = (self.size.x - pad_x * 2.0) / 7.0
	var avail_h: float = maxf(60.0, self.size.y - header_h - pad_bot)
	var row_h: float = avail_h / float(num_rows)
	var hex_r: float = minf(col_w * 0.49, row_h * 0.45)
	return {
		"header_h": header_h,
		"start_dow": start_dow,
		"days_cnt": days_cnt,
		"num_rows": num_rows,
		"pad_x": pad_x,
		"col_w": col_w,
		"row_h": row_h,
		"hex_r": hex_r
	}


func _day_center(d: int, m: Dictionary) -> Vector2:
	var slot: int = int(m["start_dow"]) + (d - 1)
	var col: int = slot % 7
	var row: int = int(slot) / 7
	var x: float = float(m["pad_x"]) + (float(col) + 0.5) * float(m["col_w"])
	var y: float = float(m["header_h"]) + (float(row) + 0.5) * float(m["row_h"])
	return Vector2(x, y)


static func _pointy_hex(center: Vector2, rad: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(6)
	for i in range(0, 6):
		var a: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts[i] = center + Vector2(cos(a) * rad, sin(a) * rad)
	return pts


func _spawn_stamp_particles(d: int) -> void:
	var m: Dictionary = self._grid_metrics()
	var c: Vector2 = self._day_center(d, m)
	var cols: Array[Color] = [Color("#FFD84D"), Color("#FF8A4C"), Color("#62C088"), Color("#7DC4E8"), Color("#F5A3B7"), Color("#FFFFFF")]
	for i in range(0, 24):
		var ang: float = TAU * float(i) / 24.0 + randf_range(-0.14, 0.14)
		var spd: float = randf_range(85.0, 210.0)
		self.particles.append({
			"pos": c,
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 65.0),
			"col": cols[i % cols.size()],
			"size": randf_range(3.8, 6.8),
			"life": 0.0,
			"max_life": randf_range(0.55, 0.95)
		})


func _hit_test(pos: Vector2) -> int:
	var m: Dictionary = self._grid_metrics()
	var days_cnt: int = int(m["days_cnt"])
	var r: float = float(m["hex_r"])
	for d in range(1, (days_cnt) + 1):
		if self._is_future_day(d):
			continue
		var c: Vector2 = self._day_center(d, m)
		if pos.distance_squared_to(c) > r * r * 1.15:
			continue
		var poly: PackedVector2Array = _pointy_hex(c, r)
		if Geometry2D.is_point_in_polygon(pos, poly):
			return d
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit: int = self._hit_test(mb.position)
				if hit > 0:
					self.pressed_day = hit
					self.queue_redraw()
					self.accept_event()
			else:
				if self.pressed_day > 0:
					var chosen: int = self.pressed_day
					self.pressed_day = -1
					var hit: int = self._hit_test(mb.position)
					if hit == chosen:
						self.selected_day = chosen
						if chosen != self.stamp_target_day:
							self.stamp_show_callout = false
						self.day_selected.emit(self.view_year, self.view_month, chosen)
					self.queue_redraw()
					self.accept_event()


func _draw() -> void:
	if self.size.x < 40.0 or self.size.y < 40.0:
		return
	var f_bold: Font = self.font_bold if self.font_bold != null else self.get_theme_default_font()
	var f_extra: Font = self.font_extrabold if self.font_extrabold != null else f_bold
	var m: Dictionary = self._grid_metrics()
	for col in range(0, 7):
		var lbl: String = str(WEEKDAY_LABELS[col])
		var col_c: Color = Color("#9A867A")
		if col == 0:
			col_c = Color("#DE6868")
		elif col == 6:
			col_c = Color("#4C96BD")
		var x: float = float(m["pad_x"]) + (float(col) + 0.5) * float(m["col_w"])
		var sz: int = 14
		var tw: float = f_extra.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		self.draw_string(f_extra, Vector2(x - tw * 0.5, 20.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col_c)
	var days_cnt: int = int(m["days_cnt"])
	var hex_r: float = float(m["hex_r"])
	for d in range(1, (days_cnt) + 1):
		var is_anim_target: bool = self.stamp_anim_active and d == self.stamp_target_day
		var c: Vector2 = self._day_center(d, m)
		if is_anim_target and self.stamp_timer < 0.62:
			self._draw_day_hex(c, hex_r, d, false, false, false, true, f_extra, f_bold)
		elif is_anim_target:
			continue
		else:
			var rec: Dictionary = self.day_records.get(d, {})
			var is_cleared: bool = bool(rec.get("cleared", false))
			var no_mis: bool = bool(rec.get("no_mistake", false))
			var is_sel: bool = d == self.selected_day
			var is_future: bool = self._is_future_day(d)
			self._draw_day_hex(c, hex_r, d, is_cleared, no_mis, is_future, is_sel, f_extra, f_bold)
	if self.stamp_anim_active and self.stamp_target_day >= 1:
		var c: Vector2 = self._day_center(self.stamp_target_day, m)
		var rec: Dictionary = self.day_records.get(self.stamp_target_day, {})
		var no_mis: bool = bool(rec.get("no_mistake", true))
		if self.stamp_timer >= 0.36:
			var stamp_scale: float = 1.0
			var stamp_alpha: float = 1.0
			var stamp_y_off: float = 0.0
			if self.stamp_timer < 0.62:
				var u: float = (self.stamp_timer - 0.36) / 0.26
				var ease_in: float = u * u
				stamp_scale = lerpf(2.35, 0.88, ease_in)
				stamp_alpha = clampf(u * 2.4, 0.0, 1.0)
				stamp_y_off = lerpf(-26.0, 0.0, ease_in)
			elif self.stamp_timer < 0.88:
				var u: float = (self.stamp_timer - 0.62) / 0.26
				if u < 0.45:
					stamp_scale = lerpf(0.88, 1.12, u / 0.45)
				else:
					stamp_scale = lerpf(1.12, 1.0, (u - 0.45) / 0.55)
			if self.stamp_timer >= 0.62:
				var ru: float = clampf((self.stamp_timer - 0.62) / 0.55, 0.0, 1.0)
				var ring_r: float = hex_r * lerpf(1.05, 1.95, 1.0 - (1.0 - ru) * (1.0 - ru))
				var ring_pts: PackedVector2Array = _pointy_hex(c, ring_r)
				ring_pts.append(ring_pts[0])
				self.draw_polyline(ring_pts, Color("#FFD84D", (1.0 - ru) * 0.92), 4.0 * (1.0 - ru * 0.5), true)
			var sc_r: float = hex_r * stamp_scale
			self._draw_stamped_mole_hex(c + Vector2(0.0, stamp_y_off), sc_r, self.stamp_target_day, no_mis, stamp_alpha, f_extra)
	elif self.stamp_show_callout and self.stamp_target_day >= 1:
		var c: Vector2 = self._day_center(self.stamp_target_day, m)
		var rec: Dictionary = self.day_records.get(self.stamp_target_day, {})
		var no_mis: bool = bool(rec.get("no_mistake", true))
		self._draw_stamped_mole_hex(c, hex_r, self.stamp_target_day, no_mis, 1.0, f_extra)
	for p_var: Dictionary in self.particles:
		var p: Dictionary = p_var
		var a: float = 1.0 - clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var col: Color = p["col"]
		col.a = a
		self.draw_circle(p["pos"], float(p["size"]) * (0.4 + 0.6 * a), col)
	if self.stamp_show_callout and self.stamp_target_day >= 1:
		var c: Vector2 = self._day_center(self.stamp_target_day, m)
		var bob: float = sin(self.idle_time * 5.0) * 2.5
		var tag_txt: String = "ポンッ！★"
		var sz: int = 12
		var tw: float = f_extra.get_string_size(tag_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var bw: float = tw + 18.0
		var bh: float = 24.0
		var bx: float = clampf(c.x - bw * 0.5, 4.0, self.size.x - bw - 4.0)
		var by: float = c.y - hex_r - bh - 4.0 + bob
		self._draw_pill(Rect2(bx, by + 2.5, bw, bh), Color(0.28, 0.18, 0.12, 0.22))
		self._draw_pill(Rect2(bx - 2.0, by - 2.0, bw + 4.0, bh + 4.0), Color.WHITE)
		self._draw_pill(Rect2(bx, by, bw, bh), Color("#FF7B3B"))
		self.draw_string(f_extra, Vector2(bx + (bw - tw) * 0.5, by + 16.5), tag_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color.WHITE)


func _draw_day_hex(c: Vector2, r: float, d: int, is_cleared: bool, no_mis: bool, is_future: bool, is_sel: bool, f_extra: Font, f_bold: Font) -> void:
	var is_today: bool = self._is_today_day(d)
	var is_pressed: bool = self.pressed_day == d
	var p: Vector2 = c + (Vector2(0.0, 3.0) if is_pressed else Vector2.ZERO)
	if is_cleared:
		var fill_col: Color = Color("#5EB882") if no_mis else Color("#9FDAB2")
		var lip_col: Color = Color("#3D8E5E") if no_mis else Color("#6EB887")
		var stroke_col: Color = Color("#3898D8") if is_today else Color.WHITE
		var sw: float = 3.2 if is_today else 2.2
		var lip: PackedVector2Array = _pointy_hex(c + Vector2(0.0, 4.0), r - 1.8)
		self.draw_colored_polygon(lip, lip_col)
		var pts: PackedVector2Array = _pointy_hex(p, r - 1.8)
		self.draw_colored_polygon(pts, fill_col)
		var border: PackedVector2Array = pts.duplicate()
		border.append(pts[0])
		self.draw_polyline(border, stroke_col, sw, true)
		var mk: String = "★" if no_mis else "✓"
		var mk_col: Color = Color("#FFF5B8") if no_mis else Color("#22643D")
		var mk_sz: int = int(roundf(r * 0.44))
		var mk_w: float = f_extra.get_string_size(mk, HORIZONTAL_ALIGNMENT_LEFT, -1, mk_sz).x
		self.draw_string(f_extra, Vector2(p.x - mk_w * 0.5, p.y - r * 0.20), mk, HORIZONTAL_ALIGNMENT_LEFT, -1, mk_sz, mk_col)
		var num_s: String = str(d)
		var num_sz: int = int(roundf(r * 0.62))
		var num_w: float = f_extra.get_string_size(num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz).x
		var num_col: Color = Color.WHITE if no_mis else Color("#1F5434")
		self.draw_string(f_extra, Vector2(p.x - num_w * 0.5, p.y + r * 0.46), num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz, num_col)
		if is_today:
			self.draw_circle(Vector2(p.x, p.y + r * 0.72), 3.6, Color.WHITE)
			self.draw_circle(Vector2(p.x, p.y + r * 0.72), 2.4, Color("#3898D8"))
	elif not is_future:
		var fill_col: Color = Color("#EBF7FE") if is_today else Color("#FFFDF9")
		var lip_col: Color = Color("#5CAEE3") if is_today else Color("#E2D5C4")
		var stroke_col: Color = Color("#3898D8") if is_today else Color("#DDD0BF")
		var sw: float = 3.0 if is_today else 2.0
		var lip: PackedVector2Array = _pointy_hex(c + Vector2(0.0, 3.2), r - 2.0)
		self.draw_colored_polygon(lip, lip_col)
		var pts: PackedVector2Array = _pointy_hex(p, r - 2.0)
		self.draw_colored_polygon(pts, fill_col)
		var border: PackedVector2Array = pts.duplicate()
		border.append(pts[0])
		self.draw_polyline(border, stroke_col, sw, true)
		var num_s: String = str(d)
		var num_sz: int = int(roundf(r * 0.62))
		var num_w: float = f_extra.get_string_size(num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz).x
		var num_col: Color = Color("#1F6FA3") if is_today else Color("#6E584D")
		self.draw_string(f_extra, Vector2(p.x - num_w * 0.5, p.y + r * 0.24), num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz, num_col)
		if is_today:
			self.draw_circle(Vector2(p.x, p.y + r * 0.58), 3.2, Color("#3898D8"))
	else:
		var pts: PackedVector2Array = _pointy_hex(c, r - 2.5)
		self.draw_colored_polygon(pts, Color("#F5EFE6"))
		var border: PackedVector2Array = pts.duplicate()
		border.append(pts[0])
		self.draw_polyline(border, Color("#EAE1D4"), 1.6, true)
		var num_s: String = str(d)
		var num_sz: int = int(roundf(r * 0.56))
		var num_w: float = f_bold.get_string_size(num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz).x
		self.draw_string(f_bold, Vector2(c.x - num_w * 0.5, c.y + r * 0.22), num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz, Color("#C2B4A6"))
	if is_sel and not is_future:
		var sel_pts: PackedVector2Array = _pointy_hex(p, r + 2.2)
		var sel_out: PackedVector2Array = sel_pts.duplicate()
		sel_out.append(sel_pts[0])
		self.draw_polyline(sel_out, Color("#F59E0B"), 4.2, true)
		for pt: Vector2 in sel_pts:
			self.draw_circle(pt, 2.1, Color("#F59E0B"))


func _draw_stamped_mole_hex(c: Vector2, r: float, d: int, no_mis: bool, alpha: float, f_extra: Font) -> void:
	var fill_col: Color = Color("#5EB882", alpha) if no_mis else Color("#9FDAB2", alpha)
	var lip_col: Color = Color("#3D8E5E", alpha) if no_mis else Color("#6EB887", alpha)
	var ring_col: Color = Color("#FFD84D", alpha)
	var lip: PackedVector2Array = _pointy_hex(c + Vector2(0.0, 4.0), r - 1.0)
	self.draw_colored_polygon(lip, lip_col)
	var pts: PackedVector2Array = _pointy_hex(c, r - 1.0)
	self.draw_colored_polygon(pts, fill_col)
	var border: PackedVector2Array = pts.duplicate()
	border.append(pts[0])
	self.draw_polyline(border, ring_col, 4.0, true)
	if self.tex_mole_happy != null:
		var m_sz: float = r * 1.18
		self.draw_texture_rect(self.tex_mole_happy, Rect2(c.x - m_sz * 0.5, c.y - m_sz * 0.60, m_sz, m_sz), false, Color(1, 1, 1, alpha))
	var num_s: String = str(d)
	var num_sz: int = int(roundf(r * 0.48))
	var num_w: float = f_extra.get_string_size(num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz).x
	self.draw_string(f_extra, Vector2(c.x - num_w * 0.5, c.y + r * 0.72), num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz, Color(1, 1, 1, alpha))


func _draw_pill(rect: Rect2, col: Color) -> void:
	var rad: float = rect.size.y * 0.5
	self.draw_circle(Vector2(rect.position.x + rad, rect.position.y + rad), rad, col)
	self.draw_circle(Vector2(rect.position.x + rect.size.x - rad, rect.position.y + rad), rad, col)
	self.draw_rect(Rect2(rect.position.x + rad, rect.position.y, rect.size.x - rad * 2.0, rect.size.y), col)
