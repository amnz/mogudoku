class_name UiIcons
extends RefCounted


static func draw_icon(ctrl: Control, icon_name: String, color: Color) -> void:
	var c: Vector2 = ctrl.size * 0.5
	var s: float = minf(ctrl.size.x, ctrl.size.y) * 0.5
	if icon_name == "back":
		_draw_back(ctrl, c, s, color)
	elif icon_name == "settings":
		_draw_settings(ctrl, c, s, color)
	elif icon_name == "undo":
		_draw_undo(ctrl, c, s, color)
	elif icon_name == "grass_reset":
		_draw_grass_reset(ctrl, c, s, color)
	elif icon_name == "cross_clear":
		_draw_cross_clear(ctrl, c, s, color)
	elif icon_name == "auto_sparkle":
		_draw_auto_sparkle(ctrl, c, s, color)
	elif icon_name == "refresh":
		_draw_refresh(ctrl, c, s, color)
	elif icon_name == "clock":
		_draw_clock(ctrl, c, s, color)
	elif icon_name == "rock_mistake":
		_draw_rock_mistake(ctrl, c, s, color)
	elif icon_name == "cross_mistake":
		_draw_cross_mistake(ctrl, c, s, color)
	elif icon_name == "hex_badge":
		_draw_hex_badge(ctrl, c, s, color)
	elif icon_name == "play":
		_draw_play(ctrl, c, s, color)
	elif icon_name == "stages_hex":
		_draw_stages_hex(ctrl, c, s, color)
	elif icon_name == "calendar":
		_draw_calendar(ctrl, c, s, color)
	elif icon_name == "help":
		_draw_help(ctrl, c, s, color)
	elif icon_name == "trophy":
		_draw_trophy(ctrl, c, s, color)
	elif icon_name == "medal":
		_draw_medal(ctrl, c, s, color)
	elif icon_name == "star":
		_draw_star(ctrl, c, s, color)
	elif icon_name == "home":
		_draw_home(ctrl, c, s, color)
	elif icon_name == "flame":
		_draw_flame(ctrl, c, s, color)
	elif icon_name == "pencil":
		_draw_pencil(ctrl, c, s, color)
	elif icon_name == "bulb":
		_draw_bulb(ctrl, c, s, color)


static func _draw_round_line(ctrl: Control, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ctrl.draw_line(a, b, col, w, true)
	ctrl.draw_circle(a, w * 0.48, col)
	ctrl.draw_circle(b, w * 0.48, col)


static func _draw_back(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.4, s * 0.24)
	var tip: Vector2 = c + Vector2(-s * 0.52, 0.0)
	var tail: Vector2 = c + Vector2(s * 0.54, 0.0)
	_draw_round_line(ctrl, tip, tail, col, w)
	_draw_round_line(ctrl, tip, tip + Vector2(s * 0.44, -s * 0.44), col, w)
	_draw_round_line(ctrl, tip, tip + Vector2(s * 0.44, s * 0.44), col, w)


static func _draw_settings(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var r_ring: float = s * 0.46
	var w: float = maxf(2.2, s * 0.22)
	ctrl.draw_arc(c, r_ring, 0.0, TAU, 24, col, w, true)
	var r_in: float = r_ring + w * 0.30
	var r_out: float = s * 0.78
	for i in range(0, 6):
		var ang: float = float(i) * TAU / 6.0
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		_draw_round_line(ctrl, c + dir * r_in, c + dir * r_out, col, w * 1.1)


static func _draw_undo(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.4, s * 0.22)
	var arc_c: Vector2 = c + Vector2(s * 0.14, s * 0.16)
	var arc_r: float = s * 0.46
	ctrl.draw_arc(arc_c, arc_r, -PI * 0.5, PI * 0.5, 18, col, w, true)
	_draw_round_line(ctrl, arc_c + Vector2(-s * 0.36, arc_r), arc_c + Vector2(0.0, arc_r), col, w)
	var tip: Vector2 = Vector2(c.x - s * 0.60, arc_c.y - arc_r)
	_draw_round_line(ctrl, tip, arc_c + Vector2(0.0, -arc_r), col, w)
	_draw_round_line(ctrl, tip, tip + Vector2(s * 0.36, -s * 0.34), col, w)
	_draw_round_line(ctrl, tip, tip + Vector2(s * 0.36, s * 0.34), col, w)


static func _draw_grass_reset(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.2, s * 0.20)
	var base: Vector2 = c + Vector2(0.0, s * 0.32)
	_draw_round_line(ctrl, base + Vector2(-s * 0.22, 0.0), c + Vector2(-s * 0.58, -s * 0.38), col, w)
	_draw_round_line(ctrl, base, c + Vector2(0.0, -s * 0.68), col, w * 1.08)
	_draw_round_line(ctrl, base + Vector2(s * 0.22, 0.0), c + Vector2(s * 0.58, -s * 0.38), col, w)
	var soil_col: Color = Color(col.r, col.g, col.b, col.a * 0.55)
	_draw_round_line(ctrl, c + Vector2(-s * 0.62, s * 0.54), c + Vector2(s * 0.62, s * 0.54), soil_col, w * 0.95)


static func _draw_cross_clear(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.2, s * 0.20)
	var d: float = s * 0.42
	_draw_round_line(ctrl, c + Vector2(-d, -d), c + Vector2(d, d), col, w)
	_draw_round_line(ctrl, c + Vector2(d, -d), c + Vector2(-d, d), col, w)
	var ring_col: Color = Color(col.r, col.g, col.b, col.a * 0.48)
	ctrl.draw_arc(c, s * 0.78, 0.35, TAU - 0.35, 24, ring_col, w * 0.85, true)


static func _draw_auto_sparkle(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	_draw_four_star(ctrl, c + Vector2(-s * 0.14, s * 0.04), s * 0.62, col)
	_draw_four_star(ctrl, c + Vector2(s * 0.50, -s * 0.44), s * 0.28, col)
	ctrl.draw_circle(c + Vector2(s * 0.52, s * 0.36), maxf(1.8, s * 0.14), col)


static func _draw_four_star(ctrl: Control, center: Vector2, r: float, col: Color) -> void:
	var inner: float = r * 0.30
	var pts: PackedVector2Array = PackedVector2Array([center + Vector2(0.0, -r), center + Vector2(inner, -inner), center + Vector2(r, 0.0), center + Vector2(inner, inner), center + Vector2(0.0, r), center + Vector2(-inner, inner), center + Vector2(-r, 0.0), center + Vector2(-inner, -inner)])
	ctrl.draw_colored_polygon(pts, col)


static func _draw_refresh(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.4, s * 0.22)
	var r: float = s * 0.58
	var start_a: float = 0.22
	var end_a: float = TAU - 0.62
	ctrl.draw_arc(c, r, start_a, end_a, 24, col, w, true)
	var tip: Vector2 = c + Vector2(cos(end_a) * r, sin(end_a) * r)
	var tang: Vector2 = Vector2(-sin(end_a), cos(end_a)).normalized()
	var perp: Vector2 = Vector2(-tang.y, tang.x)
	var head: float = s * 0.34
	var wing: float = s * 0.26
	_draw_round_line(ctrl, tip, tip - tang * head + perp * wing, col, w)
	_draw_round_line(ctrl, tip, tip - tang * head - perp * wing, col, w)


static func _draw_clock(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(1.8, s * 0.20)
	var r: float = s * 0.72
	ctrl.draw_arc(c, r, 0.0, TAU, 24, col, w, true)
	_draw_round_line(ctrl, c, c + Vector2(0.0, -r * 0.56), col, w)
	_draw_round_line(ctrl, c, c + Vector2(r * 0.44, r * 0.16), col, w)


static func _draw_rock_mistake(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var r: float = s * 0.78
	var rock_pts: PackedVector2Array = PackedVector2Array([c + Vector2(-r * 0.84, r * 0.34), c + Vector2(-r * 0.70, -r * 0.38), c + Vector2(-r * 0.14, -r * 0.76), c + Vector2(r * 0.56, -r * 0.52), c + Vector2(r * 0.86, r * 0.20), c + Vector2(r * 0.48, r * 0.64), c + Vector2(-r * 0.48, r * 0.64)])
	var fill_col: Color = Color(col.r, col.g, col.b, col.a * 0.24)
	ctrl.draw_colored_polygon(rock_pts, fill_col)
	var outline: PackedVector2Array = rock_pts.duplicate()
	outline.append(rock_pts[0])
	ctrl.draw_polyline(outline, col, maxf(1.8, s * 0.20), true)
	ctrl.draw_line(c + Vector2(r * 0.04, -r * 0.18), c + Vector2(r * 0.26, r * 0.10), col, maxf(1.4, s * 0.15), true)
	ctrl.draw_line(c + Vector2(r * 0.26, r * 0.10), c + Vector2(r * 0.14, r * 0.32), col, maxf(1.4, s * 0.15), true)


static func _draw_cross_mistake(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.2, s * 0.26)
	var d: float = s * 0.54
	_draw_round_line(ctrl, c + Vector2(-d, -d), c + Vector2(d, d), col, w)
	_draw_round_line(ctrl, c + Vector2(d, -d), c + Vector2(-d, d), col, w)


static func _draw_hex_badge(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var r: float = s * 0.76
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(7)
	for i in range(0, 6):
		var ang: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts[i] = c + Vector2(cos(ang) * r, sin(ang) * r)
	pts[6] = pts[0]
	var fill_col: Color = Color(col.r, col.g, col.b, col.a * 0.20)
	ctrl.draw_colored_polygon(pts.slice(0, 6), fill_col)
	ctrl.draw_polyline(pts, col, maxf(1.8, s * 0.22), true)


static func _draw_play(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([c + Vector2(-s * 0.42, -s * 0.62), c + Vector2(s * 0.68, 0.0), c + Vector2(-s * 0.42, s * 0.62)])
	ctrl.draw_colored_polygon(pts, col)


static func _draw_mini_hex(ctrl: Control, center: Vector2, r: float, col: Color, w: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(7)
	for i in range(0, 6):
		var ang: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts[i] = center + Vector2(cos(ang) * r, sin(ang) * r)
	pts[6] = pts[0]
	var fill: Color = Color(col.r, col.g, col.b, col.a * 0.18)
	ctrl.draw_colored_polygon(pts.slice(0, 6), fill)
	ctrl.draw_polyline(pts, col, w, true)


static func _draw_stages_hex(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var r: float = s * 0.42
	var w: float = maxf(1.7, s * 0.16)
	_draw_mini_hex(ctrl, c + Vector2(0.0, -r * 0.92), r, col, w)
	_draw_mini_hex(ctrl, c + Vector2(-r * 0.86, r * 0.56), r, col, w)
	_draw_mini_hex(ctrl, c + Vector2(r * 0.86, r * 0.56), r, col, w)


static func _draw_calendar(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(1.8, s * 0.18)
	var rect: Rect2 = Rect2(c - Vector2(s * 0.68, s * 0.56), Vector2(s * 1.36, s * 1.24))
	ctrl.draw_rect(rect, col, false, w)
	ctrl.draw_line(Vector2(rect.position.x, rect.position.y + s * 0.36), Vector2(rect.end.x, rect.position.y + s * 0.36), col, w, true)
	_draw_round_line(ctrl, Vector2(c.x - s * 0.34, rect.position.y - s * 0.18), Vector2(c.x - s * 0.34, rect.position.y + s * 0.12), col, w)
	_draw_round_line(ctrl, Vector2(c.x + s * 0.34, rect.position.y - s * 0.18), Vector2(c.x + s * 0.34, rect.position.y + s * 0.12), col, w)
	ctrl.draw_circle(c + Vector2(0.0, s * 0.24), maxf(2.2, s * 0.20), col)


static func _draw_help(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.0, s * 0.20)
	ctrl.draw_arc(c, s * 0.78, 0.0, TAU, 24, col, w, true)
	ctrl.draw_arc(c + Vector2(0.0, -s * 0.18), s * 0.24, -PI * 0.95, PI * 0.35, 14, col, w, true)
	_draw_round_line(ctrl, c + Vector2(0.0, s * 0.06), c + Vector2(0.0, s * 0.18), col, w)
	ctrl.draw_circle(c + Vector2(0.0, s * 0.42), maxf(1.6, w * 0.52), col)


static func _draw_trophy(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(1.9, s * 0.18)
	var cup: PackedVector2Array = PackedVector2Array([c + Vector2(-s * 0.48, -s * 0.62), c + Vector2(s * 0.48, -s * 0.62), c + Vector2(s * 0.34, s * 0.08), c + Vector2(0.0, s * 0.24), c + Vector2(-s * 0.34, s * 0.08)])
	var cup_fill: Color = Color(col.r, col.g, col.b, col.a * 0.20)
	ctrl.draw_colored_polygon(cup, cup_fill)
	var out: PackedVector2Array = cup.duplicate()
	out.append(cup[0])
	ctrl.draw_polyline(out, col, w, true)
	ctrl.draw_arc(c + Vector2(-s * 0.46, -s * 0.26), s * 0.22, PI * 0.5, PI * 1.5, 10, col, w * 0.9, true)
	ctrl.draw_arc(c + Vector2(s * 0.46, -s * 0.26), s * 0.22, -PI * 0.5, PI * 0.5, 10, col, w * 0.9, true)
	_draw_round_line(ctrl, c + Vector2(0.0, s * 0.24), c + Vector2(0.0, s * 0.62), col, w)
	_draw_round_line(ctrl, c + Vector2(-s * 0.36, s * 0.64), c + Vector2(s * 0.36, s * 0.64), col, w)


static func _draw_star(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(10)
	var r_out: float = s * 0.78
	var r_in: float = s * 0.36
	for i in range(0, 10):
		var ang: float = deg_to_rad(36.0 * float(i) - 90.0)
		var r: float = r_out if i % 2 == 0 else r_in
		pts[i] = c + Vector2(cos(ang) * r, sin(ang) * r)
	ctrl.draw_colored_polygon(pts, col)


static func _draw_medal(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(1.6, s * 0.13)
	var medallion: Vector2 = c + Vector2(0.0, s * 0.30)
	_draw_round_line(ctrl, c + Vector2(-s * 0.43, -s * 0.78), c + Vector2(-s * 0.14, -s * 0.24), col, w)
	_draw_round_line(ctrl, c + Vector2(s * 0.43, -s * 0.78), c + Vector2(s * 0.14, -s * 0.24), col, w)
	_draw_hex_badge(ctrl, medallion, s * 0.72, col)
	_draw_star(ctrl, medallion, s * 0.42, col)


static func _draw_home(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.0, s * 0.20)
	var house: PackedVector2Array = PackedVector2Array([c + Vector2(0.0, -s * 0.72), c + Vector2(s * 0.74, -s * 0.08), c + Vector2(s * 0.54, -s * 0.08), c + Vector2(s * 0.54, s * 0.66), c + Vector2(-s * 0.54, s * 0.66), c + Vector2(-s * 0.54, -s * 0.08), c + Vector2(-s * 0.74, -s * 0.08)])
	var fill: Color = Color(col.r, col.g, col.b, col.a * 0.22)
	ctrl.draw_colored_polygon(house, fill)
	var out: PackedVector2Array = house.duplicate()
	out.append(house[0])
	ctrl.draw_polyline(out, col, w, true)
	ctrl.draw_rect(Rect2(c + Vector2(-s * 0.16, s * 0.18), Vector2(s * 0.32, s * 0.48)), col, true)


static func _draw_flame(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var outer: PackedVector2Array = PackedVector2Array([c + Vector2(0.0, -s * 0.80), c + Vector2(s * 0.46, -s * 0.22), c + Vector2(s * 0.60, s * 0.26), c + Vector2(s * 0.36, s * 0.68), c + Vector2(0.0, s * 0.78), c + Vector2(-s * 0.36, s * 0.68), c + Vector2(-s * 0.60, s * 0.26), c + Vector2(-s * 0.44, -s * 0.18), c + Vector2(-s * 0.14, -s * 0.04)])
	ctrl.draw_colored_polygon(outer, col)
	var inner: PackedVector2Array = PackedVector2Array([c + Vector2(0.0, -s * 0.14), c + Vector2(s * 0.24, s * 0.30), c + Vector2(0.0, s * 0.58), c + Vector2(-s * 0.24, s * 0.30)])
	ctrl.draw_colored_polygon(inner, Color("#FFE28A"))


static func _draw_pencil(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.0, s * 0.20)
	var dir: Vector2 = Vector2(0.70710678, -0.70710678)
	var perp: Vector2 = Vector2(0.70710678, 0.70710678)
	var half_w: float = s * 0.26
	var tip: Vector2 = c + dir * (-s * 0.78)
	var neck: Vector2 = c + dir * (-s * 0.34)
	var cap: Vector2 = c + dir * (s * 0.42)
	var top: Vector2 = c + dir * (s * 0.74)
	var body: PackedVector2Array = PackedVector2Array([tip, neck + perp * -half_w, top + perp * -half_w, top + perp * half_w, neck + perp * half_w])
	var fill: Color = Color(col.r, col.g, col.b, col.a * 0.20)
	ctrl.draw_colored_polygon(body, fill)
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	ctrl.draw_polyline(outline, col, w, true)
	ctrl.draw_line(cap + perp * -half_w, cap + perp * half_w, col, w * 0.9, true)
	ctrl.draw_line(neck + perp * -half_w, neck + perp * half_w, col, w * 0.85, true)
	ctrl.draw_circle(tip.lerp(neck, 0.22), maxf(1.6, s * 0.11), col)


static func _draw_bulb(ctrl: Control, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.0, s * 0.20)
	var dome_c: Vector2 = c + Vector2(0.0, -s * 0.14)
	var dome_r: float = s * 0.54
	var fill: Color = Color(col.r, col.g, col.b, col.a * 0.18)
	ctrl.draw_circle(dome_c, dome_r * 0.92, fill)
	ctrl.draw_arc(dome_c, dome_r, PI * 0.24, PI * 0.76 + TAU - PI * 0.52, 22, col, w, true)
	var nl_top: Vector2 = dome_c + Vector2(-dome_r * 0.72, dome_r * 0.68)
	var nr_top: Vector2 = dome_c + Vector2(dome_r * 0.72, dome_r * 0.68)
	var nl_bot: Vector2 = c + Vector2(-s * 0.26, s * 0.52)
	var nr_bot: Vector2 = c + Vector2(s * 0.26, s * 0.52)
	_draw_round_line(ctrl, nl_top, nl_bot, col, w)
	_draw_round_line(ctrl, nr_top, nr_bot, col, w)
	_draw_round_line(ctrl, c + Vector2(-s * 0.26, s * 0.52), c + Vector2(s * 0.26, s * 0.52), col, w)
	_draw_round_line(ctrl, c + Vector2(-s * 0.20, s * 0.74), c + Vector2(s * 0.20, s * 0.74), col, w)
	ctrl.draw_circle(dome_c + Vector2(-dome_r * 0.28, -dome_r * 0.24), maxf(1.4, s * 0.10), col)
