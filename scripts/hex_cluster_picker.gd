class_name HexClusterPicker
extends Control

signal daily_selected
signal stage_selected
signal size_selected(radius: int)

const DESIGN_W: float = 330.0
const DESIGN_H: float = 496.0

var font_bold: Font = null
var font_extrabold: Font = null
var tex_daily: Texture2D = null
var tex_stage: Texture2D = null
var tex_free_hub: Texture2D = null
var tex_free_r2: Texture2D = null
var tex_free_r3: Texture2D = null
var tex_free_r4: Texture2D = null
var tex_free_r5: Texture2D = null
var last_radius: int = 3
var daily_ribbon_text: String = "★ 12/8"
var daily_is_cleared: bool = false
var daily_cta_text: String = "プレイ"
var stage_ribbon_text: String = "0 / 30"
var pressed_idx: int = -1


func _ready() -> void:
	self.mouse_filter = Control.MOUSE_FILTER_PASS
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-Bold.ttf"):
		self.font_bold = load("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf"):
		self.font_extrabold = load("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf")
	if ResourceLoader.exists("res://assets/card_daily_art.jpg"):
		self.tex_daily = load("res://assets/card_daily_art.jpg")
	if ResourceLoader.exists("res://assets/card_stage_art.jpg"):
		self.tex_stage = load("res://assets/card_stage_art.jpg")
	if ResourceLoader.exists("res://assets/card_free_hub_art.jpg"):
		self.tex_free_hub = load("res://assets/card_free_hub_art.jpg")
	if ResourceLoader.exists("res://assets/card_free_r2_art.jpg"):
		self.tex_free_r2 = load("res://assets/card_free_r2_art.jpg")
	if ResourceLoader.exists("res://assets/card_free_r3_art.jpg"):
		self.tex_free_r3 = load("res://assets/card_free_r3_art.jpg")
	if ResourceLoader.exists("res://assets/card_free_r4_art.jpg"):
		self.tex_free_r4 = load("res://assets/card_free_r4_art.jpg")
	if ResourceLoader.exists("res://assets/card_free_r5_art.jpg"):
		self.tex_free_r5 = load("res://assets/card_free_r5_art.jpg")


func set_home_state(daily_ribbon: String, daily_cleared: bool, daily_cta: String, stage_ribbon: String, last_rad: int) -> void:
	self.daily_ribbon_text = daily_ribbon
	self.daily_is_cleared = daily_cleared
	self.daily_cta_text = daily_cta
	self.stage_ribbon_text = stage_ribbon
	self.last_radius = last_rad
	self.queue_redraw()


func get_layout_metrics() -> Dictionary:
	var s: float = minf(self.size.x / DESIGN_W, self.size.y / DESIGN_H)
	if s <= 0.01:
		s = 1.0
	var ox: float = (self.size.x - DESIGN_W * s) * 0.5
	var oy: float = (self.size.y - DESIGN_H * s) * 0.5
	var big_r: float = 76.0 * s
	var daily_c: Vector2 = Vector2(ox + 80.0 * s, oy + 100.0 * s)
	var big_step: float = (76.0 + 5.5) * s
	var stage_c: Vector2 = Vector2(daily_c.x + big_step * 0.8660254, daily_c.y + big_step * 1.5)
	var small_r: float = 47.0 * s
	var dx: float = 1.7320508 * (47.0 + 3.0) * s
	var dy: float = 1.5 * (47.0 + 3.0) * s
	var fp_y: float = stage_c.y + big_r + small_r * 0.56 + 6.0 * s
	var fp_cx: float = stage_c.x + dx * 0.5
	var centers: Array[Vector2] = [daily_c, stage_c, Vector2(fp_cx - dx, fp_y), Vector2(fp_cx, fp_y), Vector2(fp_cx + dx, fp_y), Vector2(fp_cx - dx * 0.5, fp_y + dy), Vector2(fp_cx + dx * 0.5, fp_y + dy)]
	var radii: Array[float] = [big_r, big_r, small_r, small_r + 1.5 * s, small_r, small_r, small_r]
	var mole_center: Vector2 = Vector2(ox + 276.0 * s, oy + 247.0 * s)
	var house_horizon_y: float = oy + 168.0 * s
	return {
		"s": s,
		"ox": ox,
		"oy": oy,
		"centers": centers,
		"radii": radii,
		"mole_center": mole_center,
		"house_horizon_y": house_horizon_y
	}


static func _pointy_hex(center: Vector2, rad: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(6)
	for i in range(0, 6):
		var a: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts[i] = center + Vector2(cos(a) * rad, sin(a) * rad)
	return pts


func _hit_test(pos: Vector2) -> int:
	var m: Dictionary = self.get_layout_metrics()
	var centers: Array = m["centers"]
	var radii: Array = m["radii"]
	var order: Array[int] = [3, 5, 6, 2, 4, 1, 0]
	for idx_var: int in order:
		var idx: int = int(idx_var)
		var c: Vector2 = centers[idx]
		var r: float = float(radii[idx])
		if pos.distance_squared_to(c) > r * r * 1.08:
			continue
		var poly: PackedVector2Array = _pointy_hex(c, r)
		if Geometry2D.is_point_in_polygon(pos, poly):
			return idx
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit: int = self._hit_test(mb.position)
				if hit >= 0:
					self.pressed_idx = hit
					self.queue_redraw()
					self.accept_event()
			else:
				if self.pressed_idx >= 0:
					var hit: int = self._hit_test(mb.position)
					var chosen: int = self.pressed_idx
					self.pressed_idx = -1
					self.queue_redraw()
					if hit == chosen:
						self._emit_action(chosen)
					self.accept_event()
	elif event is InputEventMouseMotion and self.pressed_idx >= 0:
		var mm: InputEventMouseMotion = event
		if self._hit_test(mm.position) != self.pressed_idx:
			self.pressed_idx = -1
			self.queue_redraw()


func _emit_action(idx: int) -> void:
	if idx == 0:
		self.daily_selected.emit()
	elif idx == 1:
		self.stage_selected.emit()
	elif idx == 2:
		self.size_selected.emit(2)
	elif idx == 3:
		self.size_selected.emit(self.last_radius)
	elif idx == 4:
		self.size_selected.emit(3)
	elif idx == 5:
		self.size_selected.emit(4)
	elif idx == 6:
		self.size_selected.emit(5)


func _draw() -> void:
	if self.size.x < 40.0 or self.size.y < 40.0:
		return
	var m: Dictionary = self.get_layout_metrics()
	var s: float = float(m["s"])
	var centers: Array = m["centers"]
	var radii: Array = m["radii"]
	var f_extra: Font = self.font_extrabold if self.font_extrabold != null else self.get_theme_default_font()
	var f_bold: Font = self.font_bold if self.font_bold != null else f_extra
	var daily_rb_bg: Color = Color("#4CB572") if self.daily_is_cleared else Color("#FFD84D")
	var daily_rb_fg: Color = Color.WHITE if self.daily_is_cleared else Color("#5C3A28")
	self._draw_big_hex(centers[0], float(radii[0]), s, self.pressed_idx == 0, self.tex_daily, Color("#3D8F78"), self.daily_ribbon_text, daily_rb_bg, daily_rb_fg, false, "デイリー", self.daily_cta_text, Color("#2B8A72"), f_extra)
	self._draw_big_hex(centers[1], float(radii[1]), s, self.pressed_idx == 1, self.tex_stage, Color("#C47A36"), self.stage_ribbon_text, Color("#FFD84D"), Color("#5C3A28"), true, "ステージ", "ぼうけん", Color("#C96A22"), f_extra)
	var last_short: String = "幅%d" % [2 * self.last_radius + 1]
	self._draw_small_hex(centers[2], float(radii[2]), s, self.pressed_idx == 2, self.tex_free_r2, Color("#5DA35C"), "幅5", "入門", Color("#286428"), false, f_extra, f_bold)
	self._draw_small_hex(centers[3], float(radii[3]), s, self.pressed_idx == 3, self.tex_free_hub, Color("#3B7568"), "フリープレイ", last_short, Color("#256E5E"), true, f_extra, f_bold)
	self._draw_small_hex(centers[4], float(radii[4]), s, self.pressed_idx == 4, self.tex_free_r3, Color("#4E97BD"), "幅7", "初級", Color("#1E5B7D"), false, f_extra, f_bold)
	self._draw_small_hex(centers[5], float(radii[5]), s, self.pressed_idx == 5, self.tex_free_r4, Color("#CCA33B"), "幅9", "中級", Color("#7A540E"), false, f_extra, f_bold)
	self._draw_small_hex(centers[6], float(radii[6]), s, self.pressed_idx == 6, self.tex_free_r5, Color("#C97388"), "幅11", "達人", Color("#8C304A"), false, f_extra, f_bold)


func _draw_textured_hex(c: Vector2, r: float, tex: Texture2D, fallback_col: Color, is_portrait_art: bool, is_pressed: bool) -> void:
	var pts: PackedVector2Array = _pointy_hex(c, r)
	if tex == null:
		self.draw_colored_polygon(pts, fallback_col.darkened(0.06) if is_pressed else fallback_col)
		return
	var ts: Vector2 = tex.get_size()
	var aspect: float = ts.x / ts.y if ts.y > 0.0 else 1.0
	var uvs: PackedVector2Array = PackedVector2Array()
	uvs.resize(6)
	var cols: PackedColorArray = PackedColorArray()
	cols.resize(6)
	var tint: Color = Color(0.93, 0.93, 0.93, 1.0) if is_pressed else Color.WHITE
	for i in range(0, 6):
		var off: Vector2 = pts[i] - c
		var u: float = 0.0
		var v: float = 0.0
		if is_portrait_art:
			u = 0.5 + off.x / (r * 1.88)
			v = 0.42 + off.y / (r * 1.88) * aspect
		else:
			u = 0.5 + off.x / (r * 1.92)
			v = 0.49 + off.y / (r * 1.92)
		uvs[i] = Vector2(clampf(u, 0.005, 0.995), clampf(v, 0.005, 0.995))
		cols[i] = tint
	self.draw_polygon(pts, cols, uvs, tex)


func _draw_lower_scrim(c: Vector2, r: float, max_alpha: float) -> void:
	var pts: PackedVector2Array = _pointy_hex(c, r)
	var left_mid: Vector2 = pts[4].lerp(pts[3], 0.52)
	var right_mid: Vector2 = pts[0].lerp(pts[1], 0.52)
	var sp: PackedVector2Array = PackedVector2Array([left_mid, right_mid, pts[1], pts[2], pts[3]])
	var sc: PackedColorArray = PackedColorArray([Color(0.15, 0.09, 0.05, 0.0), Color(0.15, 0.09, 0.05, 0.0), Color(0.15, 0.09, 0.05, max_alpha * 0.72), Color(0.15, 0.09, 0.05, max_alpha), Color(0.15, 0.09, 0.05, max_alpha * 0.72)])
	self.draw_polygon(sp, sc)


func _draw_big_hex(base_c: Vector2, r: float, s: float, is_pressed: bool, tex: Texture2D, lip_col: Color, ribbon_txt: String, rb_bg: Color, rb_fg: Color, ribbon_left: bool, title_txt: String, cta_txt: String, cta_col: Color, f_extra: Font) -> void:
	var press_y: float = 5.0 * s if is_pressed else 0.0
	var c: Vector2 = base_c + Vector2(0.0, press_y)
	if not is_pressed:
		var sh: PackedVector2Array = _pointy_hex(base_c + Vector2(0.0, 9.5 * s), r + 1.0 * s)
		self.draw_colored_polygon(sh, Color(0.24, 0.16, 0.10, 0.22))
	var lip: PackedVector2Array = _pointy_hex(base_c + Vector2(0.0, 5.8 * s), r)
	self.draw_colored_polygon(lip, lip_col)
	self._draw_textured_hex(c, r - 1.5 * s, tex, lip_col, true, is_pressed)
	self._draw_lower_scrim(c, r - 1.5 * s, 0.50)
	var pts: PackedVector2Array = _pointy_hex(c, r - 1.5 * s)
	var border: PackedVector2Array = pts.duplicate()
	border.append(pts[0])
	var bw_line: float = 4.2 * s
	self.draw_polyline(border, Color.WHITE, bw_line, true)
	for pt: Vector2 in pts:
		self.draw_circle(pt, bw_line * 0.48, Color.WHITE)
	var t_sz: int = int(roundf(15.0 * s))
	var t_w: float = f_extra.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_sz).x
	var t_pos: Vector2 = Vector2(c.x - t_w * 0.5, c.y + 25.0 * s)
	self.draw_string_outline(f_extra, t_pos, title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_sz, int(roundf(5.0 * s)), Color("#4A352B"))
	self.draw_string(f_extra, t_pos, title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_sz, Color.WHITE)
	var pw: float = 78.0 * s
	var ph: float = 22.0 * s
	var px: float = c.x - pw * 0.5
	var py: float = c.y + 32.0 * s
	self._draw_pill(Rect2(px, py + 2.2 * s, pw, ph), Color(0.28, 0.18, 0.12, 0.20))
	self._draw_pill(Rect2(px, py, pw, ph), Color.WHITE)
	var c_sz: int = int(roundf(11.5 * s))
	var c_w: float = f_extra.get_string_size(cta_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, c_sz).x
	self.draw_string(f_extra, Vector2(c.x - c_w * 0.5, py + 15.2 * s), cta_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, c_sz, cta_col)
	var r_sz: int = int(roundf(9.5 * s))
	var rt_w: float = f_extra.get_string_size(ribbon_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, r_sz).x
	var rw: float = maxf(52.0 * s, rt_w + 18.0 * s)
	var rh: float = 20.0 * s
	var rx: float = c.x - rw - 12.0 * s if ribbon_left else c.x + 12.0 * s
	var ry: float = c.y - r + 14.0 * s
	self._draw_pill(Rect2(rx, ry + 2.0 * s, rw, rh), Color(0.28, 0.18, 0.12, 0.22))
	self._draw_pill(Rect2(rx - 2.0 * s, ry - 2.0 * s, rw + 4.0 * s, rh + 4.0 * s), Color.WHITE)
	self._draw_pill(Rect2(rx, ry, rw, rh), rb_bg)
	self.draw_string(f_extra, Vector2(rx + (rw - rt_w) * 0.5, ry + 13.6 * s), ribbon_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, r_sz, rb_fg)


func _draw_small_hex(base_c: Vector2, r: float, s: float, is_pressed: bool, tex: Texture2D, lip_col: Color, title_txt: String, pill_txt: String, pill_col: Color, is_hub: bool, f_extra: Font, f_bold: Font) -> void:
	var press_y: float = 4.2 * s if is_pressed else 0.0
	var c: Vector2 = base_c + Vector2(0.0, press_y)
	if not is_pressed:
		var sh: PackedVector2Array = _pointy_hex(base_c + Vector2(0.0, 8.0 * s), r + 0.6 * s)
		self.draw_colored_polygon(sh, Color(0.24, 0.16, 0.10, 0.20))
	var lip: PackedVector2Array = _pointy_hex(base_c + Vector2(0.0, 4.8 * s), r)
	self.draw_colored_polygon(lip, lip_col)
	self._draw_textured_hex(c, r - 1.2 * s, tex, lip_col, false, is_pressed)
	self._draw_lower_scrim(c, r - 1.2 * s, 0.48)
	var pts: PackedVector2Array = _pointy_hex(c, r - 1.2 * s)
	var border: PackedVector2Array = pts.duplicate()
	border.append(pts[0])
	var bw_line: float = 3.4 * s
	self.draw_polyline(border, Color.WHITE, bw_line, true)
	for pt: Vector2 in pts:
		self.draw_circle(pt, bw_line * 0.46, Color.WHITE)
	var t_sz: int = int(roundf((9.3 if is_hub else 13.8) * s))
	var t_w: float = f_extra.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_sz).x
	var t_pos: Vector2 = Vector2(c.x - t_w * 0.5, c.y + 15.2 * s)
	self.draw_string_outline(f_extra, t_pos, title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_sz, int(roundf(4.2 * s)), Color("#4A352B"))
	self.draw_string(f_extra, t_pos, title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_sz, Color.WHITE)
	var p_sz: int = int(roundf(9.2 * s))
	var pt_w: float = f_bold.get_string_size(pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, p_sz).x
	var tri_space: float = 9.0 * s if is_hub else 0.0
	var pw: float = maxf((50.0 if is_hub else 44.0) * s, pt_w + tri_space + 14.0 * s)
	var ph: float = 15.6 * s
	var px: float = c.x - pw * 0.5
	var py: float = c.y + 19.6 * s
	self._draw_pill(Rect2(px, py + 1.6 * s, pw, ph), Color(0.28, 0.18, 0.12, 0.18))
	self._draw_pill(Rect2(px, py, pw, ph), Color.WHITE)
	var content_w: float = pt_w + tri_space
	var start_x: float = c.x - content_w * 0.5
	if is_hub:
		var ty: float = py + ph * 0.5
		var tx: float = start_x + 1.0 * s
		var tri: PackedVector2Array = PackedVector2Array([Vector2(tx, ty - 3.6 * s), Vector2(tx + 6.0 * s, ty), Vector2(tx, ty + 3.6 * s)])
		self.draw_colored_polygon(tri, pill_col)
	self.draw_string(f_bold, Vector2(start_x + tri_space, py + 11.2 * s), pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, p_sz, pill_col)


func _draw_pill(rect: Rect2, col: Color) -> void:
	var rad: float = rect.size.y * 0.5
	self.draw_circle(Vector2(rect.position.x + rad, rect.position.y + rad), rad, col)
	self.draw_circle(Vector2(rect.position.x + rect.size.x - rad, rect.position.y + rad), rad, col)
	self.draw_rect(Rect2(rect.position.x + rad, rect.position.y, maxf(0.0, rect.size.x - rad * 2.0), rect.size.y), col)
