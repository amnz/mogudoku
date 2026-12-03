class_name HexClusterPicker
extends Control

signal size_selected(radius: int)

const ITEMS: Array = [
	{"radius": 2, "dx": -1.58, "dy": -0.96, "fill": Color("#8FD18E"), "lip": Color("#64A863"), "text": Color("#245024"), "title": "幅5", "sub": "入門"},
	{"radius": 3, "dx": 1.58, "dy": -0.96, "fill": Color("#7DC4E8"), "lip": Color("#519BC2"), "text": Color("#1B4762"), "title": "幅7", "sub": "初級"},
	{"radius": 4, "dx": -1.58, "dy": 0.96, "fill": Color("#F7D46B"), "lip": Color("#CFA83F"), "text": Color("#5B4110"), "title": "幅9", "sub": "中級"},
	{"radius": 5, "dx": 1.58, "dy": 0.96, "fill": Color("#F5A3B7"), "lip": Color("#CC768B"), "text": Color("#632437"), "title": "幅11", "sub": "達人"},
	{"radius": 0, "dx": 0.0, "dy": 0.0, "fill": Color("#5A9E8F"), "lip": Color("#3C776A"), "text": Color("#FFFFFF"), "title": "フリー", "sub": "プレイ", "is_center": true},
]

var font_bold: Font
var font_extrabold: Font
var last_radius: int = 3
var pressed_idx: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-Bold.ttf"):
		font_bold = load("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf"):
		font_extrabold = load("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf")


func _get_radii() -> Vector2:
	# Total span horizontally is ~5.2*rx, vertically ~3.95*ry
	var rx: float = minf(size.x / 5.35, (size.y / 4.05) * 1.24)
	var ry: float = rx * 0.80
	return Vector2(rx, ry)


func _hex_poly(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(6)
	for i in range(6):
		var a: float = deg_to_rad(60.0 * float(i))
		pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
	return pts


func _item_center(idx: int, radii: Vector2) -> Vector2:
	var it: Dictionary = ITEMS[idx]
	return size * 0.5 + Vector2(float(it["dx"]) * radii.x, float(it["dy"]) * radii.y)


func _hit_test(pos: Vector2) -> int:
	var radii: Vector2 = _get_radii()
	# Check center first (drawn on top)
	for idx in [4, 0, 1, 2, 3]:
		var it: Dictionary = ITEMS[idx]
		var is_c: bool = bool(it.get("is_center", false))
		var scale_m: float = 1.02 if is_c else 0.96
		var c: Vector2 = _item_center(idx, radii)
		var poly := _hex_poly(c, radii.x * scale_m, radii.y * scale_m)
		if Geometry2D.is_point_in_polygon(pos, poly):
			return idx
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit: int = _hit_test(mb.position)
				if hit >= 0:
					pressed_idx = hit
					queue_redraw()
					accept_event()
			else:
				if pressed_idx >= 0:
					var hit: int = _hit_test(mb.position)
					var chosen: int = pressed_idx
					pressed_idx = -1
					queue_redraw()
					if hit == chosen:
						var rad: int = int(ITEMS[chosen]["radius"])
						if rad == 0:
							rad = last_radius
						size_selected.emit(rad)
					accept_event()
	elif event is InputEventMouseMotion and pressed_idx >= 0:
		var mm := event as InputEventMouseMotion
		if _hit_test(mm.position) != pressed_idx:
			pressed_idx = -1
			queue_redraw()


func _draw() -> void:
	var radii: Vector2 = _get_radii()
	if radii.x < 8.0:
		return

	var f_title: Font = font_extrabold if font_extrabold != null else get_theme_default_font()
	var f_sub: Font = font_bold if font_bold != null else get_theme_default_font()

	for i in range(ITEMS.size()):
		var it: Dictionary = ITEMS[i]
		var is_c: bool = bool(it.get("is_center", false))
		var is_pressed: bool = (pressed_idx == i)
		var scale_x: float = 1.03 if is_c else 0.96
		var scale_y: float = 1.05 if is_c else 0.96
		var rx: float = radii.x * scale_x
		var ry: float = radii.y * scale_y
		var base_c: Vector2 = _item_center(i, radii)
		var press_off: Vector2 = Vector2(0.0, 4.0) if is_pressed else Vector2.ZERO
		var c: Vector2 = base_c + press_off

		# Soft drop shadow
		if not is_pressed:
			var sh_pts := _hex_poly(base_c + Vector2(0.0, 9.5), rx * 1.02, ry * 1.02)
			draw_colored_polygon(sh_pts, Color(0.24, 0.16, 0.10, 0.16))

		# 3D bottom lip
		var lip_col: Color = it["lip"]
		var lip_pts := _hex_poly(base_c + Vector2(0.0, 6.0), rx, ry)
		draw_colored_polygon(lip_pts, lip_col)

		# Main hex face
		var fill_col: Color = it["fill"]
		if is_pressed:
			fill_col = fill_col.darkened(0.05)
		var pts := _hex_poly(c, rx, ry)
		draw_colored_polygon(pts, fill_col)

		# Soft upper sheen
		var hi_pts := _hex_poly(c + Vector2(0.0, -ry * 0.06), rx * 0.84, ry * 0.70)
		draw_colored_polygon(hi_pts, Color(1.0, 1.0, 1.0, 0.22))

		# Crisp white rounded border
		var border := pts.duplicate()
		border.append(pts[0])
		draw_polyline(border, Color.WHITE, 4.0, true)
		for pt: Vector2 in pts:
			draw_circle(pt, 2.0, Color.WHITE)

		# Labels (centered crisp ExtraBold + Bold)
		var t_col: Color = it["text"]
		var title_str: String = str(it["title"])
		var sub_str: String = str(it["sub"])
		var t_sz: int = int(roundf(rx * (0.31 if is_c else 0.36)))
		var s_sz: int = int(roundf(rx * (0.28 if is_c else 0.24)))

		var t_w: float = f_title.get_string_size(title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, t_sz).x
		var s_w: float = f_sub.get_string_size(sub_str, HORIZONTAL_ALIGNMENT_LEFT, -1, s_sz).x

		var y_title: float = c.y - ry * 0.04
		var y_sub: float = c.y + ry * 0.39
		draw_string(f_title, Vector2(c.x - t_w * 0.5, y_title), title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, t_sz, t_col)
		var sub_col := Color(t_col.r, t_col.g, t_col.b, 0.96 if is_c else 0.86)
		draw_string(f_sub, Vector2(c.x - s_w * 0.5, y_sub), sub_str, HORIZONTAL_ALIGNMENT_LEFT, -1, s_sz, sub_col)
