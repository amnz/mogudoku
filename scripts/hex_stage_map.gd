class_name HexStageMap
extends Control

signal stage_selected(stage_id: int)

const HEX_R := 56.0
const DX := 96.9948 # sqrt(3) * 56.0
const DY := 84.0    # 1.5 * 56.0

# Symmetric 8-stage periodic S-curve on a pointy-top honeycomb lattice.
# Every consecutive step shares a real hexagon edge and scales infinitely!
const LATTICE_PATTERN: Array = [
	[0, -1.0], [0, 0.0], [0, 1.0],
	[1, 1.5],
	[2, 1.0], [2, 0.0], [2, -1.0],
	[3, -1.5],
]

const BIOMES: Array = [
	{
		"name": "エリア1  みどりの草原", "short": "入門", "sub": "幅5・1~3", "width_lbl": "幅5",
		"start": 1, "end": 3,
		"fill": Color("#8FD18E"), "lip": Color("#5DA35C"), "soft": Color("#CBEBC9"),
		"bg_hex": Color("#C5E8BC"), "open_edge": Color("#A4D1A3"),
		"text": Color("#224E22"), "pill_bg": Color("#398856"), "bg_tint": Color("#DFF4D4"),
	},
	{
		"name": "エリア2  そらいろの丘", "short": "初級", "sub": "幅7・4~12", "width_lbl": "幅7",
		"start": 4, "end": 12,
		"fill": Color("#7DC4E8"), "lip": Color("#4E98BE"), "soft": Color("#C8E6F7"),
		"bg_hex": Color("#BEE2F4"), "open_edge": Color("#99CBE5"),
		"text": Color("#1A4661"), "pill_bg": Color("#317FA8"), "bg_tint": Color("#D9EEFA"),
	},
	{
		"name": "エリア3  ひまわり野原", "short": "中級", "sub": "幅9・13~21", "width_lbl": "幅9",
		"start": 13, "end": 21,
		"fill": Color("#F7D46B"), "lip": Color("#CCA33B"), "soft": Color("#FCEBB5"),
		"bg_hex": Color("#F8E3A8"), "open_edge": Color("#E2C672"),
		"text": Color("#5C4110"), "pill_bg": Color("#C68A1C"), "bg_tint": Color("#FBF1CF"),
	},
	{
		"name": "エリア4  さくらの森", "short": "達人", "sub": "幅11・22~30", "width_lbl": "幅11",
		"start": 22, "end": 30,
		"fill": Color("#F5A3B7"), "lip": Color("#CA7489"), "soft": Color("#FAD2DC"),
		"bg_hex": Color("#F7CCD8"), "open_edge": Color("#E2A6B5"),
		"text": Color("#632336"), "pill_bg": Color("#C45774"), "bg_tint": Color("#FCE2EA"),
	},
]

var font_bold: Font
var font_extrabold: Font
var tex_mole_happy: Texture2D

var nodes: Array = []       # [{id, row, col, biome_idx, state, time_str}]
var banners: Array = []     # [{biome_idx, row}]
var future_node: Dictionary = {}
var occupied_keys: Dictionary = {}
var total_rows: int = 20
var next_stage_id: int = 1
var top_pad: float = 96.0
var bottom_pad: float = 150.0

var pressed_stage_id: int = -1
var press_pos: Vector2 = Vector2.ZERO
var anim_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-Bold.ttf"):
		font_bold = load("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf"):
		font_extrabold = load("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf")
	if ResourceLoader.exists("res://assets/mole_happy.png"):
		tex_mole_happy = load("res://assets/mole_happy.png")
	_build_layout(null)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		anim_time += delta
		queue_redraw()


func refresh_data(stats_mgr: StatsManager) -> void:
	_build_layout(stats_mgr)
	queue_redraw()


func _build_layout(stats_mgr: StatsManager) -> void:
	nodes.clear()
	banners.clear()
	occupied_keys.clear()

	# Find next uncleared stage (frontier)
	next_stage_id = 0
	if stats_mgr != null:
		for sid in range(1, StatsManager.TOTAL_STAGES + 1):
			if not stats_mgr.is_stage_cleared(sid):
				next_stage_id = sid
				break
	else:
		next_stage_id = 1

	var cur_row: int = 1
	for b_idx in range(BIOMES.size()):
		var b: Dictionary = BIOMES[b_idx]
		if cur_row % 2 != 0:
			cur_row += 1
		banners.append({"biome_idx": b_idx, "row": float(cur_row) - 1.12})

		var start_id: int = int(b["start"])
		var end_id: int = int(b["end"])
		var count: int = end_id - start_id + 1
		var start_row: int = cur_row
		var max_r: int = cur_row

		for i in range(count):
			var cyc: int = i / 8
			var rem: int = i % 8
			var pat: Array = LATTICE_PATTERN[rem]
			var r: int = start_row + cyc * 4 + int(pat[0])
			var c: float = float(pat[1])
			var sid: int = start_id + i
			var st_kind: String = "open"
			var time_str: String = str(b["width_lbl"])

			if stats_mgr != null and stats_mgr.is_stage_cleared(sid):
				var rec: Dictionary = stats_mgr.get_stage_record(sid)
				st_kind = "star" if bool(rec.get("no_mistake", false)) else "clear"
				var bt: float = float(rec.get("best_time", -1.0))
				time_str = _short_time(bt)
			elif sid == next_stage_id:
				st_kind = "next"
				time_str = "NEXT!"

			nodes.append({
				"id": sid,
				"row": r,
				"col": c,
				"biome_idx": b_idx,
				"state": st_kind,
				"time_str": time_str,
			})
			occupied_keys[_lattice_key(r, c)] = true
			if r > max_r:
				max_r = r

		cur_row = max_r + 2
		if cur_row % 2 != 0:
			cur_row += 1

	# Future expansion preview hex right next to the final stage
	if not nodes.is_empty():
		var last_n: Dictionary = nodes[nodes.size() - 1]
		var fr: int = int(last_n["row"]) + 1
		var fc: float = float(last_n["col"]) + (0.5 if float(last_n["col"]) < 0.0 else -0.5)
		future_node = {"row": fr, "col": fc}
		occupied_keys[_lattice_key(fr, fc)] = true
		total_rows = fr + 1
	else:
		total_rows = 10

	var total_h: float = top_pad + float(total_rows) * DY + bottom_pad
	custom_minimum_size = Vector2(0.0, total_h)


static func _lattice_key(r: int, c: float) -> String:
	return "%d_%d" % [r, int(roundf(c * 2.0))]


static func _short_time(sec: float) -> String:
	if sec < 0.0:
		return "--:--"
	var total_s: int = int(floorf(sec))
	var mins: int = total_s / 60
	var rem_s: int = total_s % 60
	return "%02d:%02d" % [mins, rem_s]


func _node_pos(row: float, col: float) -> Vector2:
	var cx: float = size.x * 0.5
	return Vector2(cx + col * DX, top_pad + row * DY)


func get_biome_scroll_y(biome_idx: int) -> float:
	if biome_idx >= 0 and biome_idx < banners.size():
		var r: float = float(banners[biome_idx]["row"])
		return maxf(0.0, top_pad + r * DY - 210.0)
	return 0.0


func get_stage_scroll_y(stage_id: int) -> float:
	for n_var in nodes:
		var n: Dictionary = n_var
		if int(n["id"]) == stage_id:
			var y: float = top_pad + float(n["row"]) * DY
			return maxf(0.0, y - 280.0)
	return 0.0


func get_active_biome_for_scroll(scroll_y: float) -> int:
	var probe_y: float = scroll_y + 180.0
	var active: int = 0
	for i in range(banners.size()):
		var by: float = top_pad + float(banners[i]["row"]) * DY
		if probe_y >= by - 30.0:
			active = i
	return active


static func _pointy_hex(center: Vector2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(6)
	for i in range(6):
		var a: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts[i] = center + Vector2(cos(a) * rad, sin(a) * rad)
	return pts


func _hit_test(pos: Vector2) -> int:
	for n_var in nodes:
		var n: Dictionary = n_var
		var p: Vector2 = _node_pos(float(n["row"]), float(n["col"]))
		if pos.distance_squared_to(p) > HEX_R * HEX_R * 1.15:
			continue
		var poly := _pointy_hex(p, HEX_R - 2.0)
		if Geometry2D.is_point_in_polygon(pos, poly):
			return int(n["id"])
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				press_pos = mb.position
				pressed_stage_id = _hit_test(mb.position)
				if pressed_stage_id > 0:
					queue_redraw()
			else:
				var chosen: int = pressed_stage_id
				pressed_stage_id = -1
				queue_redraw()
				if chosen > 0 and mb.position.distance_to(press_pos) <= 18.0:
					if _hit_test(mb.position) == chosen:
						stage_selected.emit(chosen)
						accept_event()
	elif event is InputEventMouseMotion and pressed_stage_id > 0:
		var mm := event as InputEventMouseMotion
		if mm.position.distance_to(press_pos) > 14.0:
			pressed_stage_id = -1
			queue_redraw()


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return

	var f_bold: Font = font_bold if font_bold != null else get_theme_default_font()
	var f_extra: Font = font_extrabold if font_extrabold != null else f_bold

	# 1. Smooth vertical multi-biome world backdrop gradient
	_draw_biome_backdrop()

	# 2. Ambient interlocking honeycomb terrain hexes around the trail
	_draw_ambient_hexes()

	# 3. Continuous connecting trails (within biomes + curved bridges across biomes)
	_draw_trails()

	# 4. Stage Hex Nodes (3D tactile hexagons)
	_draw_stage_nodes(f_extra, f_bold)

	# 5. Glowing stepping-stone connector beads on shared edges
	_draw_edge_beads()

	# 6. Bobbing Mole Pawn on the NEXT stage
	_draw_next_mole()

	# 7. Future expansion preview hex ("つづく...")
	_draw_future_node(f_extra)

	# 8. Overlap-free Area Signpost Banners
	_draw_banners(f_extra)


func _draw_biome_backdrop() -> void:
	var stops: Array = [
		{"y": 0.0, "col": Color("#C9ECFB")},
	]
	for i in range(banners.size()):
		var by: float = top_pad + float(banners[i]["row"]) * DY
		var b: Dictionary = BIOMES[int(banners[i]["biome_idx"])]
		stops.append({"y": maxf(40.0, by), "col": b["bg_tint"]})
	stops.append({"y": size.y, "col": Color("#F4E4F5")})

	for i in range(stops.size() - 1):
		var y0: float = float(stops[i]["y"])
		var y1: float = float(stops[i + 1]["y"])
		if y1 <= y0:
			continue
		var c0: Color = stops[i]["col"]
		var c1: Color = stops[i + 1]["col"]
		var pts := PackedVector2Array([
			Vector2(0.0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0.0, y1)
		])
		var cols := PackedColorArray([c0, c0, c1, c1])
		draw_polygon(pts, cols)


func _draw_ambient_hexes() -> void:
	var even_cols: Array[float] = [-2.0, -1.0, 0.0, 1.0, 2.0]
	var odd_cols: Array[float] = [-2.5, -1.5, -0.5, 0.5, 1.5, 2.5]

	for r in range(-1, total_rows + 2):
		var cols: Array[float] = even_cols if (r % 2 == 0) else odd_cols
		var b_idx: int = _nearest_biome_for_row(r)
		var b: Dictionary = BIOMES[b_idx]
		var bg_col: Color = b["bg_hex"]
		var lip_col: Color = b["lip"]

		for c: float in cols:
			if occupied_keys.has(_lattice_key(r, c)):
				continue
			var p: Vector2 = _node_pos(float(r), c)
			if p.x < -HEX_R or p.x > size.x + HEX_R:
				continue

			var h_hash: int = absi(r * 37 + int(roundf(c * 2.0)) * 19)
			var fill_a: float = 0.50 if (h_hash % 3 == 0) else 0.26
			var pts := _pointy_hex(p, HEX_R - 3.5)
			draw_colored_polygon(pts, Color(bg_col.r, bg_col.g, bg_col.b, fill_a))

			var out := pts.duplicate()
			out.append(pts[0])
			draw_polyline(out, Color(1.0, 1.0, 1.0, 0.62), 2.2, true)

			# Subtle meadow tuft or tiny daisy on select ambient hexes
			if h_hash % 4 == 0:
				var gcol := Color(lip_col.r, lip_col.g, lip_col.b, 0.42)
				draw_line(p + Vector2(-7, 6), p + Vector2(-11, -7), gcol, 2.4, true)
				draw_line(p + Vector2(0, 6), p + Vector2(0, -11), gcol, 2.4, true)
				draw_line(p + Vector2(7, 6), p + Vector2(11, -6), gcol, 2.4, true)
			elif h_hash % 5 == 1:
				draw_circle(p, 6.2, Color(1.0, 1.0, 1.0, 0.78))
				draw_circle(p, 2.8, Color("#F7C948", 0.90))


func _nearest_biome_for_row(r: int) -> int:
	var best_idx: int = 0
	var best_dist: int = 9999
	for n_var in nodes:
		var n: Dictionary = n_var
		var d: int = absi(int(n["row"]) - r)
		if d < best_dist:
			best_dist = d
			best_idx = int(n["biome_idx"])
	return best_idx


func _draw_trails() -> void:
	for i in range(nodes.size() - 1):
		var a: Dictionary = nodes[i]
		var b: Dictionary = nodes[i + 1]
		var pa: Vector2 = _node_pos(float(a["row"]), float(a["col"]))
		var pb: Vector2 = _node_pos(float(b["row"]), float(b["col"]))
		var is_done: bool = (str(a["state"]) == "star" or str(a["state"]) == "clear")
		var cross_biome: bool = (int(a["biome_idx"]) != int(b["biome_idx"]))

		if cross_biome:
			# Cozy curved stepping-stone path bridging cleanly across the biome banner
			var ctrl_x: float = (pa.x + pb.x) * 0.5 + (58.0 if pa.x > size.x * 0.5 else -58.0)
			var ctrl := Vector2(ctrl_x, (pa.y + pb.y) * 0.5)
			var curve_pts := PackedVector2Array()
			var steps: int = 18
			for s in range(steps + 1):
				var t: float = float(s) / float(steps)
				var u: float = 1.0 - t
				curve_pts.append(u * u * pa + 2.0 * u * t * ctrl + t * t * pb)
			draw_polyline(curve_pts, Color(1.0, 1.0, 1.0, 0.88), 16.0, true)
			if is_done:
				draw_polyline(curve_pts, Color("#62B886"), 8.0, true)
			else:
				for s in range(0, steps, 2):
					draw_line(curve_pts[s], curve_pts[s + 1], Color("#CDBBA4"), 7.0, true)
		else:
			var col: Color = Color("#5A9E8F", 0.45) if is_done else Color("#C9B8A3", 0.45)
			draw_line(pa + Vector2(0, 4), pb + Vector2(0, 4), col, 16.0, true)

	# Dashed connector to future expansion hex
	if not nodes.is_empty() and not future_node.is_empty():
		var last_n: Dictionary = nodes[nodes.size() - 1]
		var pa: Vector2 = _node_pos(float(last_n["row"]), float(last_n["col"]))
		var pb: Vector2 = _node_pos(float(future_node["row"]), float(future_node["col"]))
		for s in range(0, 8, 2):
			var t0: float = float(s) / 8.0
			var t1: float = float(s + 1) / 8.0
			draw_line(pa.lerp(pb, t0), pa.lerp(pb, t1), Color("#C9B8A3"), 6.0, true)


func _draw_stage_nodes(f_extra: Font, f_bold: Font) -> void:
	for n_var in nodes:
		var n: Dictionary = n_var
		var sid: int = int(n["id"])
		var b: Dictionary = BIOMES[int(n["biome_idx"])]
		var st: String = str(n["state"])
		var is_pressed: bool = (pressed_stage_id == sid)
		var base_p: Vector2 = _node_pos(float(n["row"]), float(n["col"]))
		var p: Vector2 = base_p + (Vector2(0.0, 5.0) if is_pressed else Vector2.ZERO)

		var fill_col: Color = Color("#FFFDF9")
		var lip_col: Color = b["open_edge"]
		var stroke_col: Color = b["open_edge"]
		var txt_col: Color = Color("#7B6558")
		var stroke_w: float = 3.8

		if st == "star":
			fill_col = b["fill"]
			lip_col = b["lip"]
			stroke_col = Color.WHITE
			txt_col = b["text"]
			stroke_w = 4.2
		elif st == "clear":
			fill_col = b["soft"]
			lip_col = b["fill"]
			stroke_col = Color.WHITE
			txt_col = b["text"]
			stroke_w = 4.2
		elif st == "next":
			fill_col = Color("#FFF7E6")
			lip_col = Color("#F28B3C")
			stroke_col = Color("#F28B3C")
			txt_col = Color("#5C3A28")
			stroke_w = 5.0

		if is_pressed:
			fill_col = fill_col.darkened(0.05)

		# Pulsing soft halo behind NEXT stage
		if st == "next":
			var pulse: float = 1.0 + 0.05 * sin(anim_time * 4.2)
			var halo := _pointy_hex(base_p, (HEX_R + 5.0) * pulse)
			draw_colored_polygon(halo, Color("#F28B3C", 0.24))

		# Ground shadow
		if not is_pressed:
			var sh := _pointy_hex(base_p + Vector2(0.0, 12.0), HEX_R - 3.0)
			draw_colored_polygon(sh, Color(0.28, 0.18, 0.12, 0.15))

		# 3D bottom lip
		var lip := _pointy_hex(base_p + Vector2(0.0, 7.5), HEX_R - 3.5)
		draw_colored_polygon(lip, lip_col)

		# Main hex face
		var pts := _pointy_hex(p, HEX_R - 3.5)
		draw_colored_polygon(pts, fill_col)

		# Inner top sheen for cleared hexes
		if st == "star" or st == "clear":
			var hi := _pointy_hex(p + Vector2(0.0, -3.5), HEX_R - 14.5)
			draw_colored_polygon(hi, Color(1.0, 1.0, 1.0, 0.22))

		# Crisp rounded border
		var border := pts.duplicate()
		border.append(pts[0])
		draw_polyline(border, stroke_col, stroke_w, true)
		for pt: Vector2 in pts:
			draw_circle(pt, stroke_w * 0.48, stroke_col)

		# Top badge (★ or ✓)
		if st == "star" or st == "clear":
			var mk_str: String = "★" if st == "star" else "✓"
			var mk_col: Color = Color("#FFF7CC") if st == "star" else Color("#2D7D5C")
			var mk_sz: int = 16
			var mk_w: float = f_extra.get_string_size(mk_str, HORIZONTAL_ALIGNMENT_LEFT, -1, mk_sz).x
			draw_string(f_extra, Vector2(p.x - mk_w * 0.5, p.y - 20.0), mk_str, HORIZONTAL_ALIGNMENT_LEFT, -1, mk_sz, mk_col)

		# Stage number
		var num_str: String = str(sid)
		var num_sz: int = 27
		var num_w: float = f_extra.get_string_size(num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz).x
		var num_y: float = p.y + (9.0 if (st == "star" or st == "clear") else 7.0)
		draw_string(f_extra, Vector2(p.x - num_w * 0.5, num_y), num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz, txt_col)

		# Sub-label (best time / NEXT! / width)
		var sub_str: String = str(n["time_str"])
		var sub_sz: int = 13
		var sub_w: float = f_bold.get_string_size(sub_str, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz).x
		var sub_col: Color = Color("#E57622") if st == "next" else Color(txt_col.r, txt_col.g, txt_col.b, 0.85)
		draw_string(f_bold, Vector2(p.x - sub_w * 0.5, p.y + 30.0), sub_str, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz, sub_col)


func _draw_edge_beads() -> void:
	for i in range(nodes.size() - 1):
		var a: Dictionary = nodes[i]
		var b: Dictionary = nodes[i + 1]
		if int(a["biome_idx"]) != int(b["biome_idx"]):
			continue
		var pa: Vector2 = _node_pos(float(a["row"]), float(a["col"]))
		var pb: Vector2 = _node_pos(float(b["row"]), float(b["col"]))
		var mid: Vector2 = (pa + pb) * 0.5
		var is_done: bool = (str(a["state"]) == "star" or str(a["state"]) == "clear")
		var bi: Dictionary = BIOMES[int(a["biome_idx"])]
		var outer_col: Color = Color.WHITE if is_done else bi["open_edge"]
		var inner_col: Color = Color("#FFD84D") if is_done else Color.WHITE
		draw_circle(mid, 9.2, outer_col)
		draw_circle(mid, 6.2, inner_col)


func _draw_next_mole() -> void:
	if tex_mole_happy == null or next_stage_id <= 0:
		return
	for n_var in nodes:
		var n: Dictionary = n_var
		if int(n["id"]) == next_stage_id:
			var p: Vector2 = _node_pos(float(n["row"]), float(n["col"]))
			var bob: float = sin(anim_time * 4.4) * 3.8
			var m_sz: float = 48.0
			var rect := Rect2(p.x - m_sz * 0.5, p.y - HEX_R - 16.0 + bob, m_sz, m_sz)
			draw_texture_rect(tex_mole_happy, rect, false)
			break


func _draw_future_node(f_extra: Font) -> void:
	if future_node.is_empty():
		return
	var p: Vector2 = _node_pos(float(future_node["row"]), float(future_node["col"]))
	var pts := _pointy_hex(p, HEX_R - 4.0)
	draw_colored_polygon(pts, Color(1.0, 0.992, 0.976, 0.84))
	# Dashed outline
	for i in range(6):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % 6]
		for seg in [0.0, 0.45]:
			draw_line(a.lerp(b, seg), a.lerp(b, minf(1.0, seg + 0.32)), Color("#C9B8A3"), 3.2, true)
	var lbl := "つづく..."
	var sz: int = 16
	var w: float = f_extra.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	draw_string(f_extra, Vector2(p.x - w * 0.5, p.y + 6.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("#8F786C"))


func _draw_banners(f_extra: Font) -> void:
	for bn_var in banners:
		var bn: Dictionary = bn_var
		var b: Dictionary = BIOMES[int(bn["biome_idx"])]
		var y: float = top_pad + float(bn["row"]) * DY
		var text: String = "%s（%s）" % [str(b["name"]), str(b["short"]) + "・" + str(b["width_lbl"])]
		var sz: int = 16
		var tw: float = f_extra.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var bw: float = tw + 40.0
		var bh: float = 38.0
		var bx: float = size.x * 0.5 - bw * 0.5
		var by: float = y - bh * 0.5

		# Shadow pill
		_draw_pill(Rect2(bx, by + 4.0, bw, bh), Color(0.28, 0.18, 0.12, 0.17))
		# White border pill
		_draw_pill(Rect2(bx - 3.0, by - 3.0, bw + 6.0, bh + 6.0), Color.WHITE)
		# Main biome pill
		_draw_pill(Rect2(bx, by, bw, bh), b["pill_bg"])
		draw_string(f_extra, Vector2(size.x * 0.5 - tw * 0.5, y + 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color.WHITE)


func _draw_pill(rect: Rect2, col: Color) -> void:
	var r: float = rect.size.y * 0.5
	var left_c := Vector2(rect.position.x + r, rect.position.y + r)
	var right_c := Vector2(rect.position.x + rect.size.x - r, rect.position.y + r)
	draw_circle(left_c, r, col)
	draw_circle(right_c, r, col)
	draw_rect(Rect2(rect.position.x + r, rect.position.y, rect.size.x - r * 2.0, rect.size.y), col)
