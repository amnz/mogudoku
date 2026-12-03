extends Control

enum Screen { SPLASH, TITLE, STAGES, DAILY_CALENDAR, GAME }
enum GameMode { FREE, STAGE, DAILY }

const BG_COLOR := Color("#FAF5EE")
const CARD_COLOR := Color("#FFFFFF")
const TEXT_DARK := Color("#4A352B")
const TEXT_MUTED := Color("#8F786C")
const ACCENT_BROWN := Color("#8C5E46")
const ACCENT_TEAL := Color("#5A9E8F")
const ACCENT_GREEN := Color("#62B078")
const ACCENT_ORANGE := Color("#E5935A")
const ACCENT_RED := Color("#E55353")
const ACCENT_SOFT := Color("#F0E6DA")
const AVAILABLE_HEX_RADII: Array[int] = [2, 3, 4, 5]
const MOLE_QUOTES: Array[String] = [
	"3方向の直線に1匹ずつ\nモグラがかくれているよ！",
	"盤面の上のガイドボタンを\n押すと列が見やすいよ！",
	"草をなぞると一気に\nふみつぶせて気持ちいいよ！",
	"ここだ！ってマスを長押しで\nぼくを引っこ抜いてね！",
	"ハニカム草原はぽかぽかで\nおひるね日和だなぁ〜"
]

var stats := StatsManager.new()
var sfx: SoundManager

var current_screen: int = Screen.SPLASH
var current_mode: int = GameMode.FREE
var current_hex_radius: int = 3
var current_stage_id: int = 1
var current_daily_key: String = ""
var current_daily_year: int = 2026
var current_daily_month: int = 12
var current_daily_day: int = 1
var daily_launched_from_calendar: bool = false

var elapsed_time: float = 0.0
var timer_running: bool = false
var mistakes_this_game: int = 0
var is_generating: bool = false
var gen_task_id: int = -1
var gen_result: Dictionary = {}
var title_anim_time: float = 0.0
var title_mole_jump_y: float = 0.0
var title_mole_quote_idx: int = -1
var splash_elapsed: float = 0.0
var splash_done: bool = false
var checked_first_howto: bool = false

var font_bold: Font
var font_extrabold: Font

var tex_mole_happy: Texture2D
var tex_mole_panic: Texture2D
var tex_mole_sil: Texture2D
var tex_home_bg: Texture2D
var tex_card_daily: Texture2D
var tex_card_stage: Texture2D
var tex_title_logo: Texture2D

var splash_view: Control
var splash_content: VBoxContainer
var splash_mole_rect: TextureRect
var splash_hint_lbl: Label
var title_view: Control
var stages_view: Control
var daily_calendar_view: Control
var game_view: Control
var loading_overlay: ColorRect
var modal_layer: Control

var title_home_bg: Control
var title_cards_row: HBoxContainer
var title_mole_rect: TextureRect
var title_mole_base_y: float = 0.0
var title_speech_lbl: Label
var title_stage_pill_lbl: Label
var title_streak_pill_lbl: Label
var daily_ribbon_panel: PanelContainer
var daily_ribbon_lbl: Label
var daily_meta_lbl: Label
var daily_cta_lbl: Label
var stage_ribbon_lbl: Label
var stage_meta_lbl: Label
var hex_cluster_picker: HexClusterPicker

var stages_progress_lbl: Label
var stages_scroll: ScrollContainer
var hex_stage_map: HexStageMap
var stage_tier_btns: Array[Button] = []
var stage_active_biome: int = -1
var stages_scroll_tween: Tween

var cal_view_year: int = 2026
var cal_view_month: int = 12
var cal_selected_day: int = 1
var cal_celebrate_mode: bool = false
var cal_celebrate_summary: Dictionary = {}
var cal_streak_panel: PanelContainer
var cal_streak_lbl: Label
var cal_month_title_lbl: Label
var cal_month_count_lbl: Label
var cal_prog_fill_ctrl: Control
var cal_prog_ratio: float = 0.0
var cal_milestone_lbls: Array[Label] = []
var cal_nav_month_lbl: Label
var cal_next_month_btn: Button
var hex_calendar_view: HexCalendarView
var cal_detail_card: PanelContainer
var cal_detail_date_lbl: Label
var cal_detail_tag_panel: PanelContainer
var cal_detail_tag_lbl: Label
var cal_detail_left_lbl: Label
var cal_detail_right_lbl: Label
var cal_detail_home_btn: Button
var cal_detail_play_btn: Button

var hex_board_view: HexBoardView
var hex_guide_btns: Array[Button] = []
var hex_guide_icons: Array[Control] = []
var mode_btn: Button
var mode_btn_lbl: Label
var timer_label: Label
var mistake_badge: PanelContainer
var mistake_icon: Control
var mistake_label: Label
var undo_btn: Button
var undo_icon: Control
var undo_lbl: Label
var clear_x_btn: Button
var clear_x_icon: Control
var clear_x_lbl: Label
var auto_x_btn: Button
var auto_x_icon: Control
var auto_x_lbl: Label
var new_board_btn: Button
var new_board_icon: Control
var new_board_lbl: Label
var indicator_hbox: HBoxContainer


func _ready() -> void:
	stats.load_data()
	current_hex_radius = int(stats.get_setting("last_hex_radius", 3))
	if not AVAILABLE_HEX_RADII.has(current_hex_radius):
		current_hex_radius = 3

	sfx = SoundManager.new()
	sfx.enabled = bool(stats.get_setting("sfx", true))
	add_child(sfx)

	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-Bold.ttf"):
		font_bold = load("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf"):
		font_extrabold = load("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf")

	tex_mole_happy = load("res://assets/mole_happy.png")
	tex_mole_panic = load("res://assets/mole_panic.png")
	tex_mole_sil = load("res://assets/mole_silhouette.png")
	if ResourceLoader.exists("res://assets/home_bg_meadow.jpg"):
		tex_home_bg = load("res://assets/home_bg_meadow.jpg")
	if ResourceLoader.exists("res://assets/card_daily_art.jpg"):
		tex_card_daily = load("res://assets/card_daily_art.jpg")
	if ResourceLoader.exists("res://assets/card_stage_art.jpg"):
		tex_card_stage = load("res://assets/card_stage_art.jpg")
	if ResourceLoader.exists("res://assets/title_logo.png"):
		tex_title_logo = load("res://assets/title_logo.png")

	_apply_cozy_theme()
	_build_root_ui()
	_refresh_title_ui()
	_switch_screen(Screen.SPLASH, false)
	_play_splash_intro()


func _process(delta: float) -> void:
	if current_screen == Screen.SPLASH and not splash_done:
		splash_elapsed += delta
		if splash_mole_rect != null:
			splash_mole_rect.position.y = 26.0 + sin(splash_elapsed * 4.2) * 5.0
		if splash_hint_lbl != null:
			splash_hint_lbl.modulate.a = 0.55 + 0.30 * (0.5 + 0.5 * sin(splash_elapsed * 4.0))
		if splash_elapsed >= 1.45:
			_finish_splash()

	if current_screen == Screen.TITLE and title_mole_rect != null:
		title_anim_time += delta
		var bob: float = sin(title_anim_time * 3.1) * 4.5
		title_mole_rect.position.y = title_mole_base_y + bob + title_mole_jump_y

	if current_screen == Screen.STAGES and stages_scroll != null and hex_stage_map != null:
		var active_b: int = hex_stage_map.get_active_biome_for_scroll(float(stages_scroll.scroll_vertical))
		if active_b != stage_active_biome:
			_refresh_stage_tier_tabs(active_b)

	if current_screen == Screen.GAME and timer_running and not is_generating:
		elapsed_time += delta
		timer_label.text = StatsManager.format_time(elapsed_time)

	if is_generating and gen_task_id != -1:
		if WorkerThreadPool.is_task_completed(gen_task_id):
			WorkerThreadPool.wait_for_task_completion(gen_task_id)
			gen_task_id = -1
			is_generating = false
			loading_overlay.visible = false
			_on_board_generated(gen_result)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		timer_running = false
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if current_screen == Screen.GAME and hex_board_view != null and not hex_board_view.is_solved and not is_generating and modal_layer.get_child_count() == 0:
			timer_running = true
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if modal_layer.get_child_count() > 0:
			_close_modals()
		elif current_screen == Screen.SPLASH:
			_finish_splash()
		elif current_screen == Screen.GAME:
			if current_mode == GameMode.STAGE:
				_open_stages_screen()
			elif current_mode == GameMode.DAILY and daily_launched_from_calendar:
				_open_daily_calendar(false)
			else:
				_go_to_title()
		elif current_screen == Screen.STAGES or current_screen == Screen.DAILY_CALENDAR:
			_go_to_title()


func _apply_cozy_theme() -> void:
	var t := Theme.new()
	if font_bold != null:
		t.default_font = font_bold
	else:
		var sys_font := SystemFont.new()
		sys_font.font_names = PackedStringArray([
			"Hiragino Maru Gothic ProN",
			"Hiragino Sans",
			"Noto Sans CJK JP",
			"Noto Sans JP",
			"Yu Gothic UI",
			"Meiryo",
			"Roboto",
			"sans-serif"
		])
		t.default_font = sys_font
	t.default_font_size = 18
	theme = t


func _apply_extrabold(ctrl: Control) -> void:
	if font_extrabold != null:
		ctrl.add_theme_font_override("font", font_extrabold)


func _make_pill_style(bg: Color, radius: int = 18, shadow: bool = true, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if shadow:
		sb.shadow_color = Color(0.28, 0.18, 0.12, 0.13)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 3)
	if border_w > 0:
		sb.border_color = border_col
		sb.set_border_width_all(border_w)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	return sb


func _style_button(btn: Button, bg: Color, text_col: Color = TEXT_DARK, radius: int = 18, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0) -> void:
	btn.add_theme_stylebox_override("normal", _make_pill_style(bg, radius, true, border_col, border_w))
	btn.add_theme_stylebox_override("hover", _make_pill_style(bg.lightened(0.04), radius, true, border_col, border_w))
	btn.add_theme_stylebox_override("pressed", _make_pill_style(bg.darkened(0.06), radius, false, border_col, border_w))
	btn.add_theme_stylebox_override("disabled", _make_pill_style(bg.lerp(BG_COLOR, 0.5), radius, false))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED.lerp(BG_COLOR, 0.4))


func _build_root_ui() -> void:
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(_draw_bg_honeycomb.bind(bg))
	add_child(bg)

	_build_splash_view()
	_build_title_view()
	_build_stages_view()
	_build_daily_calendar_view()
	_build_game_view()

	loading_overlay = ColorRect.new()
	loading_overlay.color = Color(0.98, 0.96, 0.93, 0.86)
	loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_overlay.visible = false
	add_child(loading_overlay)

	var load_lbl := Label.new()
	load_lbl.text = "ハニカム草原をほっています..."
	load_lbl.set_anchors_preset(Control.PRESET_CENTER)
	load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	load_lbl.add_theme_font_size_override("font_size", 19)
	load_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(load_lbl)
	loading_overlay.add_child(load_lbl)

	modal_layer = Control.new()
	modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(modal_layer)


func _draw_cover_texture(c: Control, tex: Texture2D, top_crop_ratio: float = 0.0, v_align: float = 0.5) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0 or c.size.x <= 0.0 or c.size.y <= 0.0:
		return
	var shift_y: float = c.size.y * top_crop_ratio
	var avail_w: float = c.size.x
	var avail_h: float = c.size.y + shift_y
	var scale_f: float = maxf(avail_w / ts.x, avail_h / ts.y)
	var draw_w: float = ts.x * scale_f
	var draw_h: float = ts.y * scale_f
	var dx: float = (avail_w - draw_w) * 0.5
	var dy: float = -shift_y + (avail_h - draw_h) * v_align
	c.draw_texture_rect(tex, Rect2(dx, dy, draw_w, draw_h), false)


func _draw_bg_honeycomb(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), BG_COLOR)
	# Subtle decorative honeycomb watermark pattern
	var r: float = 34.0
	var dx: float = r * 1.7320508
	var dy: float = r * 1.5
	var line_col := Color(0.76, 0.68, 0.59, 0.16)
	var accent_cols: Array[Color] = [
		Color("#8FD18E", 0.12),
		Color("#F7D46B", 0.12),
		Color("#7DC4E8", 0.11),
		Color("#F5A3B7", 0.11),
	]
	var rows: int = int(ceilf(c.size.y / dy)) + 2
	var cols: int = int(ceilf(c.size.x / dx)) + 2
	for row in range(-1, rows):
		for col in range(-1, cols):
			var cx: float = float(col) * dx + (dx * 0.5 if (row % 2 != 0) else 0.0)
			var cy: float = float(row) * dy
			var center := Vector2(cx, cy)
			var pts := PackedVector2Array()
			pts.resize(7)
			for k in range(6):
				var ang: float = deg_to_rad(60.0 * float(k) - 30.0)
				pts[k] = center + Vector2(cos(ang) * r, sin(ang) * r)
			pts[6] = pts[0]

			# Soft pastel corner hexes for cozy meadow framing
			var h_hash: int = absi(row * 31 + col * 17)
			var near_edge: bool = (row <= 1 or row >= rows - 3 or col <= 0 or col >= cols - 2)
			if near_edge and (h_hash % 5 == 0):
				c.draw_colored_polygon(pts.slice(0, 6), accent_cols[h_hash % accent_cols.size()])
			c.draw_polyline(pts, line_col, 1.2, true)


# ==============================================================================
# SCREEN 0: SPLASH (Launch Brand Screen)
# ==============================================================================
func _build_splash_view() -> void:
	splash_view = Control.new()
	splash_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	splash_view.mouse_filter = Control.MOUSE_FILTER_STOP
	splash_view.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_finish_splash()
	)
	add_child(splash_view)

	var bg_ctrl := Control.new()
	bg_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_ctrl.draw.connect(func():
		_draw_cover_texture(bg_ctrl, tex_home_bg, 0.0, 0.5)
		# Soft warm sunlit veil so emblem and logo stand out cleanly
		bg_ctrl.draw_rect(Rect2(Vector2.ZERO, bg_ctrl.size), Color(1.0, 0.99, 0.96, 0.24))
		var glow_c := Vector2(bg_ctrl.size.x * 0.5, bg_ctrl.size.y * 0.44)
		for k in range(5):
			var gr: float = bg_ctrl.size.x * (0.28 + float(k) * 0.12)
			bg_ctrl.draw_circle(glow_c, gr, Color(1.0, 0.99, 0.95, 0.045))
	)
	splash_view.add_child(bg_ctrl)

	var center_margin := MarginContainer.new()
	center_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_margin.add_theme_constant_override("margin_bottom", 76)
	center_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_view.add_child(center_margin)

	var center_wrap := CenterContainer.new()
	center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_margin.add_child(center_wrap)

	splash_content = VBoxContainer.new()
	splash_content.alignment = BoxContainer.ALIGNMENT_CENTER
	splash_content.add_theme_constant_override("separation", 12)
	splash_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_wrap.add_child(splash_content)

	# Honeycomb Emblem + Mole
	var emb_center := CenterContainer.new()
	emb_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_content.add_child(emb_center)

	var emb_box := Control.new()
	emb_box.custom_minimum_size = Vector2(212, 212)
	emb_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emb_box.draw.connect(_draw_splash_emblem.bind(emb_box))
	emb_center.add_child(emb_box)

	splash_mole_rect = TextureRect.new()
	splash_mole_rect.texture = tex_mole_happy
	splash_mole_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	splash_mole_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	splash_mole_rect.size = Vector2(154, 154)
	splash_mole_rect.position = Vector2(29.0, 26.0)
	splash_mole_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emb_box.add_child(splash_mole_rect)

	# Custom "モグドク" Title Logo
	var logo_center := CenterContainer.new()
	logo_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_content.add_child(logo_center)

	if tex_title_logo != null:
		var logo_rect := TextureRect.new()
		logo_rect.texture = tex_title_logo
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_rect.custom_minimum_size = Vector2(404, 162)
		logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_center.add_child(logo_rect)
	else:
		var fallback_lbl := Label.new()
		fallback_lbl.text = "モグドク"
		fallback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback_lbl.add_theme_font_size_override("font_size", 52)
		fallback_lbl.add_theme_color_override("font_color", TEXT_DARK)
		_apply_extrabold(fallback_lbl)
		logo_center.add_child(fallback_lbl)

	# Subtitle Pill
	var sub_center := CenterContainer.new()
	sub_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_content.add_child(sub_center)

	var sub_pill := PanelContainer.new()
	var sub_sb := _make_pill_style(Color(1.0, 0.99, 0.96, 0.94), 999, true, Color("#E8DAC5"), 2)
	sub_sb.content_margin_left = 20
	sub_sb.content_margin_right = 20
	sub_sb.content_margin_top = 7
	sub_sb.content_margin_bottom = 7
	sub_pill.add_theme_stylebox_override("panel", sub_sb)
	sub_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_center.add_child(sub_pill)

	var sub_lbl := Label.new()
	sub_lbl.text = "ハニカム草原のもぐらパズル"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 16)
	sub_lbl.add_theme_color_override("font_color", Color("#5C3A28"))
	_apply_extrabold(sub_lbl)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_pill.add_child(sub_lbl)

	# Bottom skip hint
	splash_hint_lbl = Label.new()
	splash_hint_lbl.text = "タップでスキップ"
	splash_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	splash_hint_lbl.offset_top = -68
	splash_hint_lbl.offset_bottom = -34
	splash_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	splash_hint_lbl.add_theme_font_size_override("font_size", 14)
	splash_hint_lbl.add_theme_color_override("font_color", Color("#5C3A28"))
	_apply_extrabold(splash_hint_lbl)
	splash_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_view.add_child(splash_hint_lbl)


func _draw_splash_emblem(c: Control) -> void:
	var center := c.size * 0.5
	var r: float = 92.0
	# 3D bottom lip
	var lip_pts := _make_hex_pts(center + Vector2(0.0, 7.0), r)
	c.draw_colored_polygon(lip_pts, Color("#71B870"))
	# Main green hex face
	var pts := _make_hex_pts(center, r)
	c.draw_colored_polygon(pts, Color("#8FD18E"))
	# Crisp white outer stroke
	var out_w := pts.duplicate()
	out_w.append(pts[0])
	c.draw_polyline(out_w, Color.WHITE, 6.5, true)
	for pt: Vector2 in pts:
		c.draw_circle(pt, 3.2, Color.WHITE)
	# Inner cozy brown hex outline
	var in_pts := _make_hex_pts(center, r - 8.0)
	var in_out := in_pts.duplicate()
	in_out.append(in_pts[0])
	c.draw_polyline(in_out, Color("#6B4C3B"), 3.0, true)
	# Warm cream oval backdrop behind the mole
	var oval := PackedVector2Array()
	for i in range(28):
		var a: float = TAU * float(i) / 28.0
		oval.append(center + Vector2(cos(a) * 48.0, sin(a) * 54.0 - 2.0))
	c.draw_colored_polygon(oval, Color("#FFFDF9"))


func _play_splash_intro() -> void:
	if splash_content == null:
		return
	splash_content.pivot_offset = Vector2(202, 190)
	splash_content.scale = Vector2(0.86, 0.86)
	splash_content.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(splash_content, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(splash_content, "modulate:a", 1.0, 0.34).set_ease(Tween.EASE_OUT)


func _finish_splash() -> void:
	if splash_done:
		return
	splash_done = true
	_refresh_title_ui()
	_switch_screen(Screen.TITLE, true)
	if not checked_first_howto:
		checked_first_howto = true
		if not bool(stats.get_setting("seen_howto", false)) and not stats.has_any_hex_clear():
			stats.set_setting("seen_howto", true)
			call_deferred("_show_howto_modal")


# ==============================================================================
# SCREEN 1: TITLE (HOME — Centered Meadow Diorama + 2 Visual Cards + 5-Hex Cluster)
# ==============================================================================
func _build_title_view() -> void:
	title_view = Control.new()
	title_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_view)

	# Full-bleed meadow illustration width-fitted & vertically locked to the centered cards
	# with seamless meadow-green gradient extension below for tall 20:9+ screens!
	title_home_bg = Control.new()
	title_home_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_home_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_home_bg.draw.connect(_draw_home_meadow_bg.bind(title_home_bg))
	title_view.add_child(title_home_bg)

	# Main interactive stack (reserves bottom 84px for bottom navigation bar)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 42)
	margin.add_theme_constant_override("margin_bottom", 90)
	title_view.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# 1. Top Status Bar (Stage stars + Daily streak pills | ? and Gear circles)
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(top_bar)

	var stage_pill_btn := _make_top_stat_pill("star", Color("#F5B82E"), "0 / 30", func():
		sfx.play("ui_click")
		_open_stages_screen()
	)
	title_stage_pill_lbl = stage_pill_btn.get_meta("val_label") as Label
	top_bar.add_child(stage_pill_btn)

	var streak_pill_btn := _make_top_stat_pill("flame", Color("#E57E48"), "デイリー", func():
		sfx.play("ui_click")
		_open_daily_calendar(false)
	)
	title_streak_pill_lbl = streak_pill_btn.get_meta("val_label") as Label
	top_bar.add_child(streak_pill_btn)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(top_spacer)

	var help_circle := _make_top_circle_btn("help", func():
		sfx.play("ui_click")
		_show_howto_modal()
	)
	top_bar.add_child(help_circle)

	var gear_circle := _make_top_circle_btn("settings", func():
		sfx.play("ui_click")
		_show_settings_modal()
	)
	top_bar.add_child(gear_circle)

	# Upper centering spacer (absorbs ~38% of extra height on tall 20:9 screens)
	var upper_flex := Control.new()
	upper_flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upper_flex.size_flags_stretch_ratio = 0.38
	upper_flex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(upper_flex)

	# 2. Living Meadow Diorama (fixed balanced height so tree-stump house + mole hug the cards)
	var diorama := Control.new()
	diorama.custom_minimum_size = Vector2(0, 204)
	diorama.mouse_filter = Control.MOUSE_FILTER_PASS
	vbox.add_child(diorama)

	# Speech bubble anchored cleanly above the left-side mole
	var bubble_wrap := Control.new()
	bubble_wrap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bubble_wrap.offset_left = 10
	bubble_wrap.offset_right = 260
	bubble_wrap.offset_top = -204
	bubble_wrap.offset_bottom = -120
	bubble_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diorama.add_child(bubble_wrap)

	var bubble_vbox := VBoxContainer.new()
	bubble_vbox.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bubble_vbox.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bubble_vbox.add_theme_constant_override("separation", 0)
	bubble_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_wrap.add_child(bubble_vbox)

	var bubble_panel := PanelContainer.new()
	var bubble_sb := _make_pill_style(Color.WHITE, 20, true, Color("#5C3A28"), 3)
	bubble_sb.content_margin_left = 15
	bubble_sb.content_margin_right = 15
	bubble_sb.content_margin_top = 9
	bubble_sb.content_margin_bottom = 9
	bubble_panel.add_theme_stylebox_override("panel", bubble_sb)
	bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_vbox.add_child(bubble_panel)

	title_speech_lbl = Label.new()
	title_speech_lbl.text = "きょうのデイリー\nいっしょに掘ろうよ！"
	title_speech_lbl.add_theme_font_size_override("font_size", 14)
	title_speech_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(title_speech_lbl)
	title_speech_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_panel.add_child(title_speech_lbl)

	# Speech bubble pointer triangle
	var tail_ctrl := Control.new()
	tail_ctrl.custom_minimum_size = Vector2(96, 13)
	tail_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tail_ctrl.draw.connect(func():
		var pts := PackedVector2Array([
			Vector2(34.0, -3.0),
			Vector2(54.0, -3.0),
			Vector2(42.0, 11.0),
		])
		tail_ctrl.draw_colored_polygon(pts, Color.WHITE)
		tail_ctrl.draw_line(Vector2(34.0, -1.0), Vector2(42.0, 11.0), Color("#5C3A28"), 3.0, true)
		tail_ctrl.draw_line(Vector2(54.0, -1.0), Vector2(42.0, 11.0), Color("#5C3A28"), 3.0, true)
	)
	bubble_vbox.add_child(tail_ctrl)

	# Interactive Mole anchored on the left meadow hill
	var mole_anchor := Control.new()
	mole_anchor.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	mole_anchor.offset_left = 14
	mole_anchor.offset_right = 136
	mole_anchor.offset_top = -124
	mole_anchor.offset_bottom = -2
	mole_anchor.mouse_filter = Control.MOUSE_FILTER_STOP
	mole_anchor.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_on_title_mole_tapped()
	)
	diorama.add_child(mole_anchor)

	title_mole_base_y = 6.0
	title_mole_rect = TextureRect.new()
	title_mole_rect.texture = tex_mole_happy
	title_mole_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_mole_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_mole_rect.size = Vector2(114, 114)
	title_mole_rect.position = Vector2(4.0, title_mole_base_y)
	title_mole_rect.pivot_offset = Vector2(57.0, 96.0)
	title_mole_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mole_anchor.add_child(title_mole_rect)

	# 3. Side-by-side Visual Mode Cards (Daily & Stage)
	title_cards_row = HBoxContainer.new()
	title_cards_row.add_theme_constant_override("separation", 12)
	title_cards_row.item_rect_changed.connect(func():
		if title_home_bg != null:
			title_home_bg.queue_redraw()
	)
	vbox.add_child(title_cards_row)

	var daily_card := _build_visual_mode_card(
		tex_card_daily,
		"★ 12/3",
		"デイリー",
		"幅9・毎日1問",
		"プレイ",
		Color("#2B8A72"),
		func():
			sfx.play("ui_click")
			if stats.is_today_daily_cleared():
				_open_daily_calendar(false)
			else:
				_start_daily_game()
	)
	daily_ribbon_panel = daily_card["ribbon_panel"]
	daily_ribbon_lbl = daily_card["ribbon_lbl"]
	daily_meta_lbl = daily_card["meta_lbl"]
	daily_cta_lbl = daily_card["cta_lbl"]
	title_cards_row.add_child(daily_card["root"])

	var stage_card := _build_visual_mode_card(
		tex_card_stage,
		"0 / 30",
		"ステージ",
		"次は Stage 1",
		"ぼうけん",
		Color("#C96A22"),
		func():
			sfx.play("ui_click")
			_open_stages_screen()
	)
	stage_ribbon_lbl = stage_card["ribbon_lbl"]
	stage_meta_lbl = stage_card["meta_lbl"]
	title_cards_row.add_child(stage_card["root"])

	# Slight middle breathing spacer between cards & 5-hex cluster
	var mid_flex := Control.new()
	mid_flex.custom_minimum_size = Vector2(0, 4)
	mid_flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_flex.size_flags_stretch_ratio = 0.14
	mid_flex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mid_flex)

	# 4. 5-Hex Honeycomb Free Play Cluster (UL/UR/LL/LR sizes + Center Hub)
	hex_cluster_picker = HexClusterPicker.new()
	hex_cluster_picker.custom_minimum_size = Vector2(0, 246)
	hex_cluster_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hex_cluster_picker.last_radius = current_hex_radius
	hex_cluster_picker.size_selected.connect(func(rad: int):
		sfx.play("ui_click")
		_start_free_game(rad)
	)
	vbox.add_child(hex_cluster_picker)

	# Lower centering spacer (balances tall 20:9 screens so content sits cleanly in the center!)
	var lower_flex := Control.new()
	lower_flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lower_flex.size_flags_stretch_ratio = 0.48
	lower_flex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(lower_flex)

	# 5. Bottom Navigation Bar
	title_view.add_child(_build_bottom_nav_bar("home"))


func _draw_home_meadow_bg(c: Control) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	if w <= 0.0 or h <= 0.0:
		return

	# Seamless sky-to-meadow base fill (ensures zero seams above/below artwork on any aspect ratio)
	var mid_y: float = h * 0.48
	var top_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, mid_y), Vector2(0, mid_y)])
	c.draw_polygon(top_pts, PackedColorArray([Color("#AEE6F9"), Color("#AEE6F9"), Color("#C3E799"), Color("#C3E799")]))
	var bot_pts := PackedVector2Array([Vector2(0, mid_y), Vector2(w, mid_y), Vector2(w, h), Vector2(0, h)])
	c.draw_polygon(bot_pts, PackedColorArray([Color("#C3E799"), Color("#C3E799"), Color("#97CD68"), Color("#97CD68")]))

	if tex_home_bg == null:
		return
	var ts: Vector2 = tex_home_bg.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return

	# Fit by width (~1.10x) so the full tree-stump house + chimney + left mound ALWAYS stay in frame!
	var draw_w: float = w * 1.10
	var draw_h: float = draw_w * (ts.y / ts.x)
	var dx: float = (w - draw_w) * 0.5

	# Lock the tree-stump house base (~51.5% down the artwork) directly to the top of the mode cards!
	var cards_top_y: float = h * 0.36
	if title_cards_row != null and title_cards_row.size.y > 0.0:
		cards_top_y = title_cards_row.global_position.y - c.global_position.y
	var dy: float = cards_top_y - draw_h * 0.515
	# Never leave a gap at the very top of the sky
	dy = minf(dy, 0.0)

	c.draw_texture_rect(tex_home_bg, Rect2(dx, dy, draw_w, draw_h), false)

	# Smoothly blend bottom edge of meadow artwork into the lower meadow gradient on tall phones
	var img_bot: float = dy + draw_h
	if img_bot < h:
		var fade_top: float = maxf(0.0, img_bot - 120.0)
		var f_pts := PackedVector2Array([
			Vector2(0, fade_top), Vector2(w, fade_top), Vector2(w, img_bot + 2.0), Vector2(0, img_bot + 2.0)
		])
		var meadow_col := Color("#A3D372")
		var meadow_clear := Color(meadow_col.r, meadow_col.g, meadow_col.b, 0.0)
		c.draw_polygon(f_pts, PackedColorArray([meadow_clear, meadow_clear, meadow_col, meadow_col]))
		var ext_pts := PackedVector2Array([
			Vector2(0, img_bot), Vector2(w, img_bot), Vector2(w, h), Vector2(0, h)
		])
		c.draw_polygon(ext_pts, PackedColorArray([meadow_col, meadow_col, Color("#96CB67"), Color("#96CB67")]))


func _make_top_stat_pill(icon_name: String, icon_col: Color, initial_text: String, on_pressed: Callable) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(106, 42)
	var sb_n := _make_pill_style(Color(1.0, 1.0, 1.0, 0.95), 999, true, Color("#E9DEC9"), 2)
	sb_n.content_margin_left = 10
	sb_n.content_margin_right = 14
	sb_n.content_margin_top = 5
	sb_n.content_margin_bottom = 5
	var sb_p := _make_pill_style(Color("#F4EDE2"), 999, false, Color("#E9DEC9"), 2)
	sb_p.content_margin_left = 10
	sb_p.content_margin_right = 14
	sb_p.content_margin_top = 5
	sb_p.content_margin_bottom = 5
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_n)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(on_pressed)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hbox)

	hbox.add_child(_make_icon_ctrl(icon_name, icon_col, Vector2(18, 18)))

	var lbl := Label.new()
	lbl.text = initial_text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(lbl)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(lbl)

	btn.set_meta("val_label", lbl)
	return btn


func _make_top_circle_btn(icon_name: String, on_pressed: Callable) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(44, 44)
	_style_button(btn, Color(1.0, 1.0, 1.0, 0.96), TEXT_DARK, 22, Color("#E9DEC9"), 2)
	btn.pressed.connect(on_pressed)
	_attach_centered_icon(btn, icon_name, func(): return Color("#5A4236"), Vector2(21, 21))
	return btn


func _build_visual_mode_card(art_tex: Texture2D, ribbon_text: String, title_text: String, meta_text: String, cta_text: String, cta_color: Color, on_pressed: Callable) -> Dictionary:
	var root := Control.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.custom_minimum_size = Vector2(0, 240)

	# Drop-shadow container behind card
	var shadow_bg := Panel.new()
	shadow_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	shadow_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color.WHITE
	sh_sb.set_corner_radius_all(24)
	sh_sb.shadow_color = Color(0.24, 0.14, 0.08, 0.24)
	sh_sb.shadow_size = 12
	sh_sb.shadow_offset = Vector2(0, 5)
	shadow_bg.add_theme_stylebox_override("panel", sh_sb)
	root.add_child(shadow_bg)

	# Clipped rounded artwork + bottom readability gradient
	var clip_panel := Panel.new()
	clip_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_panel.offset_left = 3
	clip_panel.offset_top = 3
	clip_panel.offset_right = -3
	clip_panel.offset_bottom = -3
	clip_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	clip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clip_sb := StyleBoxFlat.new()
	clip_sb.bg_color = Color("#8FD18E")
	clip_sb.set_corner_radius_all(21)
	clip_panel.add_theme_stylebox_override("panel", clip_sb)
	root.add_child(clip_panel)

	var art_ctrl := Control.new()
	art_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	art_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_ctrl.draw.connect(func():
		_draw_cover_texture(art_ctrl, art_tex, 0.06, 0.0)
		# Soft lower scrim so white text pops without muddying the illustration
		var w: float = art_ctrl.size.x
		var h: float = art_ctrl.size.y
		var y0: float = h * 0.48
		var pts := PackedVector2Array([
			Vector2(0.0, y0), Vector2(w, y0), Vector2(w, h), Vector2(0.0, h)
		])
		var cols := PackedColorArray([
			Color(0.16, 0.10, 0.06, 0.0),
			Color(0.16, 0.10, 0.06, 0.0),
			Color(0.16, 0.10, 0.06, 0.34),
			Color(0.16, 0.10, 0.06, 0.34),
		])
		art_ctrl.draw_polygon(pts, cols)
	)
	clip_panel.add_child(art_ctrl)

	# Crisp white outer border on top of clipped art
	var border_frame := Panel.new()
	border_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	border_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bf_sb := StyleBoxFlat.new()
	bf_sb.bg_color = Color(0, 0, 0, 0)
	bf_sb.border_color = Color.WHITE
	bf_sb.set_border_width_all(4)
	bf_sb.set_corner_radius_all(24)
	border_frame.add_theme_stylebox_override("panel", bf_sb)
	root.add_child(border_frame)

	# Top-right ribbon badge
	var ribbon_margin := MarginContainer.new()
	ribbon_margin.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ribbon_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ribbon_margin.add_theme_constant_override("margin_top", 10)
	ribbon_margin.add_theme_constant_override("margin_right", 10)
	ribbon_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ribbon_margin)

	var ribbon_panel := PanelContainer.new()
	var rb_sb := _make_pill_style(Color("#FFD84D"), 999, true, Color.WHITE, 2)
	rb_sb.content_margin_left = 10
	rb_sb.content_margin_right = 10
	rb_sb.content_margin_top = 3
	rb_sb.content_margin_bottom = 3
	ribbon_panel.add_theme_stylebox_override("panel", rb_sb)
	ribbon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_margin.add_child(ribbon_panel)

	var ribbon_lbl := Label.new()
	ribbon_lbl.text = ribbon_text
	ribbon_lbl.add_theme_font_size_override("font_size", 12)
	ribbon_lbl.add_theme_color_override("font_color", Color("#5C3A28"))
	_apply_extrabold(ribbon_lbl)
	ribbon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_panel.add_child(ribbon_lbl)

	# Bottom text & white pill CTA
	var body_margin := MarginContainer.new()
	body_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	body_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	body_margin.add_theme_constant_override("margin_left", 12)
	body_margin.add_theme_constant_override("margin_right", 12)
	body_margin.add_theme_constant_override("margin_bottom", 12)
	body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(body_margin)

	var body_vbox := VBoxContainer.new()
	body_vbox.add_theme_constant_override("separation", 3)
	body_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_margin.add_child(body_vbox)

	var title_lbl := Label.new()
	title_lbl.text = title_text
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.add_theme_color_override("font_outline_color", Color("#4A352B"))
	title_lbl.add_theme_constant_override("outline_size", 5)
	_apply_extrabold(title_lbl)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_vbox.add_child(title_lbl)

	var meta_lbl := Label.new()
	meta_lbl.text = meta_text
	meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_lbl.add_theme_font_size_override("font_size", 13)
	meta_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.96))
	meta_lbl.add_theme_color_override("font_shadow_color", Color(0.24, 0.14, 0.08, 0.65))
	meta_lbl.add_theme_constant_override("shadow_offset_x", 0)
	meta_lbl.add_theme_constant_override("shadow_offset_y", 2)
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_vbox.add_child(meta_lbl)

	var cta_panel := PanelContainer.new()
	var cta_sb := _make_pill_style(Color.WHITE, 999, true)
	cta_sb.content_margin_left = 10
	cta_sb.content_margin_right = 10
	cta_sb.content_margin_top = 5
	cta_sb.content_margin_bottom = 5
	cta_panel.add_theme_stylebox_override("panel", cta_sb)
	cta_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_vbox.add_child(cta_panel)

	var cta_lbl := Label.new()
	cta_lbl.text = cta_text
	cta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cta_lbl.add_theme_font_size_override("font_size", 15)
	cta_lbl.add_theme_color_override("font_color", cta_color)
	_apply_extrabold(cta_lbl)
	cta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cta_panel.add_child(cta_lbl)

	# Full-card invisible tactile hit button with springy press feedback
	var hit_btn := Button.new()
	hit_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit_btn.text = ""
	var empty_sb := StyleBoxEmpty.new()
	hit_btn.add_theme_stylebox_override("normal", empty_sb)
	hit_btn.add_theme_stylebox_override("hover", empty_sb)
	hit_btn.add_theme_stylebox_override("pressed", empty_sb)
	hit_btn.add_theme_stylebox_override("focus", empty_sb)
	hit_btn.button_down.connect(func():
		root.pivot_offset = root.size * 0.5
		var tw := create_tween()
		tw.tween_property(root, "scale", Vector2(0.96, 0.96), 0.08).set_ease(Tween.EASE_OUT)
	)
	hit_btn.button_up.connect(func():
		root.pivot_offset = root.size * 0.5
		var tw := create_tween()
		tw.tween_property(root, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	hit_btn.pressed.connect(on_pressed)
	root.add_child(hit_btn)

	return {
		"root": root,
		"ribbon_panel": ribbon_panel,
		"ribbon_lbl": ribbon_lbl,
		"meta_lbl": meta_lbl,
		"cta_lbl": cta_lbl,
	}


func _build_bottom_nav_bar(active_tab: String) -> Control:
	var nav_panel := PanelContainer.new()
	nav_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav_panel.offset_top = -82
	nav_panel.offset_bottom = 0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.992, 0.976, 0.98)
	sb.corner_radius_top_left = 24
	sb.corner_radius_top_right = 24
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.border_width_top = 2
	sb.border_color = Color("#EDE3D6")
	sb.shadow_color = Color(0.28, 0.18, 0.12, 0.10)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, -3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	nav_panel.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	nav_panel.add_child(row)

	var tabs: Array = [
		{"id": "home", "label": "ホーム", "icon": "home"},
		{"id": "stages", "label": "ステージ", "icon": "stages_hex"},
		{"id": "stats", "label": "マイ記録", "icon": "trophy"},
		{"id": "settings", "label": "設定", "icon": "settings"},
	]

	for tab_var in tabs:
		var tab: Dictionary = tab_var
		var tid: String = str(tab["id"])
		var is_active: bool = (tid == active_tab)
		var col: Color = Color("#3E9A84") if is_active else Color("#9A867A")

		var btn := Button.new()
		btn.text = ""
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var empty_sb := StyleBoxEmpty.new()
		var active_bg := StyleBoxFlat.new()
		active_bg.bg_color = Color("#E8F5F1")
		active_bg.set_corner_radius_all(16)
		btn.add_theme_stylebox_override("normal", active_bg if is_active else empty_sb)
		btn.add_theme_stylebox_override("hover", active_bg if is_active else empty_sb)
		btn.add_theme_stylebox_override("pressed", active_bg)
		btn.add_theme_stylebox_override("focus", empty_sb)

		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(center)

		var col_box := VBoxContainer.new()
		col_box.alignment = BoxContainer.ALIGNMENT_CENTER
		col_box.add_theme_constant_override("separation", 3)
		col_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(col_box)

		col_box.add_child(_make_icon_ctrl(str(tab["icon"]), col, Vector2(24, 24)))

		var lbl := Label.new()
		lbl.text = str(tab["label"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", col)
		_apply_extrabold(lbl)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_box.add_child(lbl)

		var captured_id: String = tid
		btn.pressed.connect(func():
			sfx.play("ui_click")
			if captured_id == "home":
				if current_screen != Screen.TITLE:
					_go_to_title()
				else:
					_on_title_mole_tapped()
			elif captured_id == "stages":
				if current_screen != Screen.STAGES:
					_open_stages_screen()
			elif captured_id == "stats":
				_show_stats_modal()
			elif captured_id == "settings":
				_show_settings_modal()
		)
		row.add_child(btn)

	return nav_panel


func _on_title_mole_tapped() -> void:
	sfx.play("mole_pop", 0.06)
	if hex_board_view != null and hex_board_view.haptics_enabled:
		HapticsHelper.vibrate(20, 125)
	title_mole_quote_idx = (title_mole_quote_idx + 1) % MOLE_QUOTES.size()
	if title_speech_lbl != null:
		title_speech_lbl.text = MOLE_QUOTES[title_mole_quote_idx]
	if title_mole_rect != null:
		var tw := create_tween()
		tw.tween_property(self, "title_mole_jump_y", -22.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "title_mole_jump_y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var stw := create_tween()
		stw.tween_property(title_mole_rect, "scale", Vector2(1.12, 0.90), 0.07)
		stw.tween_property(title_mole_rect, "scale", Vector2(0.94, 1.12), 0.10)
		stw.tween_property(title_mole_rect, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _get_next_uncleared_stage_id() -> int:
	for sid in range(1, StatsManager.TOTAL_STAGES + 1):
		if not stats.is_stage_cleared(sid):
			return sid
	return 0


static func _make_hex_pts(center: Vector2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(6)
	for i in range(6):
		var ang: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts[i] = center + Vector2(cos(ang) * rad, sin(ang) * rad)
	return pts


func _make_icon_ctrl(icon_name: String, col: Color, sz: Vector2) -> Control:
	var wrap := CenterContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ctrl := Control.new()
	ctrl.custom_minimum_size = sz
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(func():
		UiIcons.draw_icon(ctrl, icon_name, col)
	)
	wrap.add_child(ctrl)
	return wrap


func _refresh_title_ui() -> void:
	var cleared_cnt: int = stats.get_stages_cleared_count()
	var streak: int = stats.get_daily_streak()
	var today_disp: String = StatsManager.get_today_display()
	var next_stage: int = _get_next_uncleared_stage_id()

	if title_stage_pill_lbl != null:
		title_stage_pill_lbl.text = "%d / %d" % [cleared_cnt, StatsManager.TOTAL_STAGES]
	if title_streak_pill_lbl != null:
		title_streak_pill_lbl.text = ("%d日連続" % streak) if streak > 0 else "デイリー"

	if stats.is_today_daily_cleared():
		var rec: Dictionary = stats.get_daily_record(StatsManager.get_today_key())
		if daily_ribbon_lbl != null:
			daily_ribbon_lbl.text = "Today CLEAR!"
			daily_ribbon_lbl.add_theme_color_override("font_color", Color.WHITE)
		if daily_ribbon_panel != null:
			var cl_sb := _make_pill_style(Color("#4CB572"), 999, true, Color.WHITE, 2)
			cl_sb.content_margin_left = 10
			cl_sb.content_margin_right = 10
			cl_sb.content_margin_top = 3
			cl_sb.content_margin_bottom = 3
			daily_ribbon_panel.add_theme_stylebox_override("panel", cl_sb)
		if daily_meta_lbl != null:
			daily_meta_lbl.text = "ベスト %s" % StatsManager.format_time(float(rec.get("time", -1.0)))
		if daily_cta_lbl != null:
			daily_cta_lbl.text = "カレンダー"
	else:
		if daily_ribbon_lbl != null:
			daily_ribbon_lbl.text = "★ %s" % today_disp
			daily_ribbon_lbl.add_theme_color_override("font_color", Color("#5C3A28"))
		if daily_ribbon_panel != null:
			var dy_sb := _make_pill_style(Color("#FFD84D"), 999, true, Color.WHITE, 2)
			dy_sb.content_margin_left = 10
			dy_sb.content_margin_right = 10
			dy_sb.content_margin_top = 3
			dy_sb.content_margin_bottom = 3
			daily_ribbon_panel.add_theme_stylebox_override("panel", dy_sb)
		if daily_meta_lbl != null:
			daily_meta_lbl.text = "幅9・毎日1問"
		if daily_cta_lbl != null:
			daily_cta_lbl.text = "プレイ"

	if stage_ribbon_lbl != null:
		stage_ribbon_lbl.text = "%d / %d" % [cleared_cnt, StatsManager.TOTAL_STAGES]
	if stage_meta_lbl != null:
		stage_meta_lbl.text = ("次は Stage %d" % next_stage) if next_stage > 0 else "全ステージ制覇！"

	if hex_cluster_picker != null:
		hex_cluster_picker.last_radius = current_hex_radius

	title_mole_quote_idx = -1
	if title_speech_lbl != null:
		if not stats.is_today_daily_cleared():
			title_speech_lbl.text = "きょうのデイリー\nいっしょに掘ろうよ！"
		elif next_stage > 0:
			title_speech_lbl.text = "つぎは Stage %d だね！\nいっしょに冒険しよう！" % next_stage
		else:
			title_speech_lbl.text = "全ステージ制覇すごい！\nフリーで最速めざそう！"


# ==============================================================================
# SCREEN 2: STAGE SELECT (Connected Honeycomb Adventure Map — Infinitely Scalable)
# ==============================================================================
func _build_stages_view() -> void:
	stages_view = Control.new()
	stages_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	stages_view.visible = false
	add_child(stages_view)

	# Full-bleed vertical scrollable Honeycomb Adventure Map
	stages_scroll = ScrollContainer.new()
	stages_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	stages_scroll.offset_bottom = -74
	stages_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stages_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	stages_view.add_child(stages_scroll)

	hex_stage_map = HexStageMap.new()
	hex_stage_map.top_pad = 138.0
	hex_stage_map.bottom_pad = 120.0
	hex_stage_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hex_stage_map.stage_selected.connect(func(sid: int):
		sfx.play("ui_click")
		_start_stage_game(sid)
	)
	stages_scroll.add_child(hex_stage_map)

	# Translucent sticky top HUD (header + 4 biome quick-jump tabs)
	var hud_bg := Control.new()
	hud_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_bg.offset_bottom = 178
	hud_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_bg.draw.connect(func():
		var w: float = hud_bg.size.x
		var h: float = hud_bg.size.y
		var y_mid: float = h * 0.78
		var c_top := Color(1.0, 0.992, 0.976, 0.97)
		var c_mid := Color(1.0, 0.992, 0.976, 0.92)
		var c_bot := Color(1.0, 0.992, 0.976, 0.0)
		hud_bg.draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, y_mid), Vector2(0, y_mid)]),
			PackedColorArray([c_top, c_top, c_mid, c_mid])
		)
		hud_bg.draw_polygon(
			PackedVector2Array([Vector2(0, y_mid), Vector2(w, y_mid), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([c_mid, c_mid, c_bot, c_bot])
		)
	)
	stages_view.add_child(hud_bg)

	var hud_margin := MarginContainer.new()
	hud_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_margin.offset_bottom = 166
	hud_margin.add_theme_constant_override("margin_left", 16)
	hud_margin.add_theme_constant_override("margin_right", 16)
	hud_margin.add_theme_constant_override("margin_top", 40)
	hud_margin.add_theme_constant_override("margin_bottom", 6)
	hud_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	stages_view.add_child(hud_margin)

	var hud_vbox := VBoxContainer.new()
	hud_vbox.add_theme_constant_override("separation", 10)
	hud_margin.add_child(hud_vbox)

	# Row 1: Back | Title | Progress Star Pill
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	hud_vbox.add_child(header)

	var back_btn := _make_top_circle_btn("back", func():
		sfx.play("ui_click")
		_go_to_title()
	)
	header.add_child(back_btn)

	var title_lbl := Label.new()
	title_lbl.text = "ステージぼうけん"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(title_lbl)
	header.add_child(title_lbl)

	var prog_pill := PanelContainer.new()
	var pp_sb := _make_pill_style(Color.WHITE, 999, true, Color("#E9DEC9"), 2)
	pp_sb.content_margin_left = 10
	pp_sb.content_margin_right = 12
	pp_sb.content_margin_top = 6
	pp_sb.content_margin_bottom = 6
	prog_pill.add_theme_stylebox_override("panel", pp_sb)
	header.add_child(prog_pill)

	var pp_hbox := HBoxContainer.new()
	pp_hbox.add_theme_constant_override("separation", 5)
	prog_pill.add_child(pp_hbox)
	pp_hbox.add_child(_make_icon_ctrl("star", Color("#F5B82E"), Vector2(16, 16)))

	stages_progress_lbl = Label.new()
	stages_progress_lbl.text = "0 / 30"
	stages_progress_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stages_progress_lbl.add_theme_font_size_override("font_size", 14)
	stages_progress_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(stages_progress_lbl)
	pp_hbox.add_child(stages_progress_lbl)

	# Row 2: 4 Biome Quick-Jump Tabs
	var tier_row := HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 7)
	hud_vbox.add_child(tier_row)

	stage_tier_btns.clear()
	for b_idx in range(HexStageMap.BIOMES.size()):
		var b: Dictionary = HexStageMap.BIOMES[b_idx]
		var tbtn := Button.new()
		tbtn.text = ""
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size = Vector2(0, 50)
		var captured_b: int = b_idx
		tbtn.pressed.connect(func():
			sfx.play("ui_click")
			_scroll_stages_to_biome(captured_b)
		)

		var tcenter := CenterContainer.new()
		tcenter.set_anchors_preset(Control.PRESET_FULL_RECT)
		tcenter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tbtn.add_child(tcenter)

		var tvbox := VBoxContainer.new()
		tvbox.alignment = BoxContainer.ALIGNMENT_CENTER
		tvbox.add_theme_constant_override("separation", 1)
		tvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tcenter.add_child(tvbox)

		var l1 := Label.new()
		l1.name = "MainLbl"
		l1.text = str(b["short"])
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l1.add_theme_font_size_override("font_size", 14)
		_apply_extrabold(l1)
		l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tvbox.add_child(l1)

		var l2 := Label.new()
		l2.name = "SubLbl"
		l2.text = str(b["sub"])
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l2.add_theme_font_size_override("font_size", 10)
		l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tvbox.add_child(l2)

		tbtn.set_meta("main_lbl", l1)
		tbtn.set_meta("sub_lbl", l2)
		tier_row.add_child(tbtn)
		stage_tier_btns.append(tbtn)

	_refresh_stage_tier_tabs(0)

	# Bottom Navigation Bar
	stages_view.add_child(_build_bottom_nav_bar("stages"))


func _refresh_stage_tier_tabs(active_idx: int) -> void:
	stage_active_biome = active_idx
	for i in range(mini(stage_tier_btns.size(), HexStageMap.BIOMES.size())):
		var b: Dictionary = HexStageMap.BIOMES[i]
		var btn: Button = stage_tier_btns[i]
		var l1 := btn.get_meta("main_lbl") as Label
		var l2 := btn.get_meta("sub_lbl") as Label
		if i == active_idx:
			var fill_col: Color = b["fill"]
			var text_col: Color = b["text"]
			_style_button(btn, fill_col, text_col, 15, Color.WHITE, 2)
			l1.add_theme_color_override("font_color", text_col)
			l2.add_theme_color_override("font_color", Color(text_col.r, text_col.g, text_col.b, 0.85))
		else:
			_style_button(btn, Color(1.0, 1.0, 1.0, 0.94), Color("#7A6357"), 15, Color("#E9DEC9"), 2)
			l1.add_theme_color_override("font_color", Color("#6E584D"))
			l2.add_theme_color_override("font_color", TEXT_MUTED)


func _scroll_stages_to_y(target_y: float, animate: bool = true) -> void:
	if stages_scroll == null:
		return
	if stages_scroll_tween != null and stages_scroll_tween.is_valid():
		stages_scroll_tween.kill()
	var clamped: float = maxf(0.0, target_y)
	if animate:
		stages_scroll_tween = create_tween()
		stages_scroll_tween.tween_property(stages_scroll, "scroll_vertical", int(roundf(clamped)), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		stages_scroll.scroll_vertical = int(roundf(clamped))


func _scroll_stages_to_biome(biome_idx: int) -> void:
	if hex_stage_map == null:
		return
	_refresh_stage_tier_tabs(biome_idx)
	var target_y: float = hex_stage_map.get_biome_scroll_y(biome_idx)
	_scroll_stages_to_y(target_y, true)


func _scroll_stages_to_next() -> void:
	if hex_stage_map == null:
		return
	var next_id: int = _get_next_uncleared_stage_id()
	if next_id <= 3:
		_scroll_stages_to_y(0.0, false)
		_refresh_stage_tier_tabs(0)
	else:
		var target_y: float = maxf(0.0, hex_stage_map.get_stage_scroll_y(next_id) - 120.0)
		_scroll_stages_to_y(target_y, false)
		_refresh_stage_tier_tabs(hex_stage_map.get_active_biome_for_scroll(target_y))


func _open_stages_screen() -> void:
	_rebuild_stages_grid()
	_switch_screen(Screen.STAGES, true)
	call_deferred("_scroll_stages_to_next")


func _rebuild_stages_grid() -> void:
	var cleared_cnt: int = stats.get_stages_cleared_count()
	if stages_progress_lbl != null:
		stages_progress_lbl.text = "%d / %d" % [cleared_cnt, StatsManager.TOTAL_STAGES]
	if hex_stage_map != null:
		hex_stage_map.refresh_data(stats)


# ==============================================================================
# SCREEN 2.5: DAILY CALENDAR (Honeycomb Stamp Book + Clear Celebration)
# ==============================================================================
func _build_daily_calendar_view() -> void:
	daily_calendar_view = Control.new()
	daily_calendar_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	daily_calendar_view.visible = false
	add_child(daily_calendar_view)

	# Soft sunlit sky-to-cream meadow backdrop with subtle top clouds
	var cal_bg := Control.new()
	cal_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cal_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cal_bg.draw.connect(func():
		var w: float = cal_bg.size.x
		var h: float = cal_bg.size.y
		var y1: float = h * 0.24
		var y2: float = h * 0.56
		cal_bg.draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, y1), Vector2(0, y1)]),
			PackedColorArray([Color("#BBE8F9"), Color("#BBE8F9"), Color("#DCF4DE"), Color("#DCF4DE")])
		)
		cal_bg.draw_polygon(
			PackedVector2Array([Vector2(0, y1), Vector2(w, y1), Vector2(w, y2), Vector2(0, y2)]),
			PackedColorArray([Color("#DCF4DE"), Color("#DCF4DE"), Color("#F8F4EC"), Color("#F8F4EC")])
		)
		cal_bg.draw_polygon(
			PackedVector2Array([Vector2(0, y2), Vector2(w, y2), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([Color("#F8F4EC"), Color("#F8F4EC"), Color("#F4ECE0"), Color("#F4ECE0")])
		)
		# Soft decorative sky clouds (subtle airy puffs)
		var cloud := Color(1.0, 1.0, 1.0, 0.38)
		cal_bg.draw_circle(Vector2(w * 0.16, 68.0), 46.0, cloud)
		cal_bg.draw_circle(Vector2(w * 0.25, 76.0), 34.0, cloud)
		cal_bg.draw_circle(Vector2(w * 0.85, 62.0), 44.0, cloud)
		cal_bg.draw_circle(Vector2(w * 0.76, 72.0), 30.0, cloud)
	)
	daily_calendar_view.add_child(cal_bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 42)
	margin.add_theme_constant_override("margin_bottom", 94)
	daily_calendar_view.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	# 1. Top Bar: Back | Title | Streak Pill
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(top_bar)

	var back_btn := _make_top_circle_btn("back", func():
		sfx.play("ui_click")
		_go_to_title()
	)
	top_bar.add_child(back_btn)

	var title_lbl := Label.new()
	title_lbl.text = "デイリーカレンダー"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(title_lbl)
	top_bar.add_child(title_lbl)

	cal_streak_panel = PanelContainer.new()
	var sp_sb := _make_pill_style(Color(1.0, 1.0, 1.0, 0.96), 999, true, Color("#E8DEC9"), 2)
	sp_sb.content_margin_left = 10
	sp_sb.content_margin_right = 12
	sp_sb.content_margin_top = 6
	sp_sb.content_margin_bottom = 6
	cal_streak_panel.add_theme_stylebox_override("panel", sp_sb)
	top_bar.add_child(cal_streak_panel)

	var sp_hbox := HBoxContainer.new()
	sp_hbox.add_theme_constant_override("separation", 5)
	cal_streak_panel.add_child(sp_hbox)
	sp_hbox.add_child(_make_icon_ctrl("flame", Color("#E57E48"), Vector2(16, 16)))

	cal_streak_lbl = Label.new()
	cal_streak_lbl.text = "0日連続"
	cal_streak_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cal_streak_lbl.add_theme_font_size_override("font_size", 14)
	cal_streak_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(cal_streak_lbl)
	sp_hbox.add_child(cal_streak_lbl)

	# Upper centering spacer for tall 20:9 screens
	var top_sp := Control.new()
	top_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_sp.size_flags_stretch_ratio = 0.14
	top_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_sp)

	# 2. Monthly Trophy & Progress Card
	var hero_card := PanelContainer.new()
	var hc_sb := _make_pill_style(Color(1.0, 0.992, 0.976, 0.96), 24, true, Color.WHITE, 3)
	hc_sb.content_margin_left = 14
	hc_sb.content_margin_right = 14
	hc_sb.content_margin_top = 12
	hc_sb.content_margin_bottom = 12
	hero_card.add_theme_stylebox_override("panel", hc_sb)
	vbox.add_child(hero_card)

	var hero_hbox := HBoxContainer.new()
	hero_hbox.add_theme_constant_override("separation", 12)
	hero_card.add_child(hero_hbox)

	var badge_box := PanelContainer.new()
	badge_box.custom_minimum_size = Vector2(64, 64)
	var bb_sb := _make_pill_style(Color("#5EB882"), 18, true, Color.WHITE, 3)
	bb_sb.content_margin_left = 6
	bb_sb.content_margin_right = 6
	bb_sb.content_margin_top = 6
	bb_sb.content_margin_bottom = 6
	badge_box.add_theme_stylebox_override("panel", bb_sb)
	hero_hbox.add_child(badge_box)

	var badge_mole := TextureRect.new()
	badge_mole.texture = tex_mole_happy
	badge_mole.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge_mole.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge_box.add_child(badge_mole)

	var hero_info := VBoxContainer.new()
	hero_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_info.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_info.add_theme_constant_override("separation", 6)
	hero_hbox.add_child(hero_info)

	var hero_top_row := HBoxContainer.new()
	hero_info.add_child(hero_top_row)

	cal_month_title_lbl = Label.new()
	cal_month_title_lbl.text = "12月のスタンプ"
	cal_month_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cal_month_title_lbl.add_theme_font_size_override("font_size", 16)
	cal_month_title_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(cal_month_title_lbl)
	hero_top_row.add_child(cal_month_title_lbl)

	cal_month_count_lbl = Label.new()
	cal_month_count_lbl.text = "0 / 31日"
	cal_month_count_lbl.add_theme_font_size_override("font_size", 17)
	cal_month_count_lbl.add_theme_color_override("font_color", Color("#2E8B70"))
	_apply_extrabold(cal_month_count_lbl)
	hero_top_row.add_child(cal_month_count_lbl)

	# Smooth custom-drawn progress bar
	cal_prog_fill_ctrl = Control.new()
	cal_prog_fill_ctrl.custom_minimum_size = Vector2(0, 14)
	cal_prog_fill_ctrl.draw.connect(func():
		var w: float = cal_prog_fill_ctrl.size.x
		var h: float = cal_prog_fill_ctrl.size.y
		var r: float = h * 0.5
		# Track
		cal_prog_fill_ctrl.draw_circle(Vector2(r, r), r, Color("#EFE6D9"))
		cal_prog_fill_ctrl.draw_circle(Vector2(w - r, r), r, Color("#EFE6D9"))
		cal_prog_fill_ctrl.draw_rect(Rect2(r, 0, maxf(0.0, w - h), h), Color("#EFE6D9"))
		# Fill
		var pad: float = 2.5
		var fh: float = h - pad * 2.0
		var fr: float = fh * 0.5
		var fw: float = (w - pad * 2.0) * clampf(cal_prog_ratio, 0.0, 1.0)
		if fw > 2.0:
			var fill_c := Color("#55B386")
			var end_x: float = maxf(pad + fr, pad + fw - fr)
			cal_prog_fill_ctrl.draw_circle(Vector2(pad + fr, r), fr, fill_c)
			cal_prog_fill_ctrl.draw_circle(Vector2(end_x, r), fr, fill_c)
			if end_x > pad + fr:
				cal_prog_fill_ctrl.draw_rect(Rect2(pad + fr, pad, end_x - (pad + fr), fh), fill_c)
	)
	hero_info.add_child(cal_prog_fill_ctrl)

	var ms_row := HBoxContainer.new()
	hero_info.add_child(ms_row)
	cal_milestone_lbls.clear()
	for ms_text: String in ["7日", "15日", "25日", "全制覇"]:
		var ml := Label.new()
		ml.text = ms_text
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ml.add_theme_font_size_override("font_size", 11)
		ml.add_theme_color_override("font_color", TEXT_MUTED)
		_apply_extrabold(ml)
		ms_row.add_child(ml)
		cal_milestone_lbls.append(ml)

	# 3. Main Honeycomb Stamp Calendar Card
	var cal_card := PanelContainer.new()
	var cc_sb := _make_pill_style(Color(1.0, 0.992, 0.976, 0.98), 26, true, Color.WHITE, 3)
	cc_sb.content_margin_left = 12
	cc_sb.content_margin_right = 12
	cc_sb.content_margin_top = 12
	cc_sb.content_margin_bottom = 12
	cal_card.add_theme_stylebox_override("panel", cc_sb)
	vbox.add_child(cal_card)

	var cal_vbox := VBoxContainer.new()
	cal_vbox.add_theme_constant_override("separation", 8)
	cal_card.add_child(cal_vbox)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	cal_vbox.add_child(nav_row)

	var prev_btn := Button.new()
	prev_btn.text = "‹"
	prev_btn.custom_minimum_size = Vector2(44, 38)
	prev_btn.add_theme_font_size_override("font_size", 22)
	_style_button(prev_btn, Color("#F4EDE2"), TEXT_DARK, 12)
	prev_btn.pressed.connect(func():
		sfx.play("ui_click")
		_shift_calendar_month(-1)
	)
	nav_row.add_child(prev_btn)

	cal_nav_month_lbl = Label.new()
	cal_nav_month_lbl.text = "2026年 12月"
	cal_nav_month_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cal_nav_month_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cal_nav_month_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cal_nav_month_lbl.add_theme_font_size_override("font_size", 19)
	cal_nav_month_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(cal_nav_month_lbl)
	nav_row.add_child(cal_nav_month_lbl)

	cal_next_month_btn = Button.new()
	cal_next_month_btn.text = "›"
	cal_next_month_btn.custom_minimum_size = Vector2(44, 38)
	cal_next_month_btn.add_theme_font_size_override("font_size", 22)
	_style_button(cal_next_month_btn, Color("#F4EDE2"), TEXT_DARK, 12)
	cal_next_month_btn.pressed.connect(func():
		sfx.play("ui_click")
		_shift_calendar_month(1)
	)
	nav_row.add_child(cal_next_month_btn)

	hex_calendar_view = HexCalendarView.new()
	hex_calendar_view.custom_minimum_size = Vector2(0, 380)
	hex_calendar_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hex_calendar_view.day_selected.connect(func(y: int, mo: int, d: int):
		sfx.play("ui_click")
		cal_celebrate_mode = false
		cal_view_year = y
		cal_view_month = mo
		cal_selected_day = d
		_refresh_daily_calendar_detail()
	)
	hex_calendar_view.stamp_landed.connect(_on_calendar_stamp_landed)
	cal_vbox.add_child(hex_calendar_view)

	# Middle flex spacer
	var mid_sp := Control.new()
	mid_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_sp.size_flags_stretch_ratio = 0.16
	mid_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mid_sp)

	# 4. Selected Day Detail / Celebration Action Card
	cal_detail_card = PanelContainer.new()
	vbox.add_child(cal_detail_card)

	var det_vbox := VBoxContainer.new()
	det_vbox.add_theme_constant_override("separation", 10)
	cal_detail_card.add_child(det_vbox)

	var det_top := HBoxContainer.new()
	det_top.add_theme_constant_override("separation", 8)
	det_vbox.add_child(det_top)

	cal_detail_date_lbl = Label.new()
	cal_detail_date_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cal_detail_date_lbl.add_theme_font_size_override("font_size", 18)
	cal_detail_date_lbl.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(cal_detail_date_lbl)
	det_top.add_child(cal_detail_date_lbl)

	cal_detail_tag_panel = PanelContainer.new()
	det_top.add_child(cal_detail_tag_panel)

	cal_detail_tag_lbl = Label.new()
	cal_detail_tag_lbl.add_theme_font_size_override("font_size", 12)
	_apply_extrabold(cal_detail_tag_lbl)
	cal_detail_tag_panel.add_child(cal_detail_tag_lbl)

	var det_mid := HBoxContainer.new()
	det_vbox.add_child(det_mid)

	cal_detail_left_lbl = Label.new()
	cal_detail_left_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cal_detail_left_lbl.add_theme_font_size_override("font_size", 14)
	cal_detail_left_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	det_mid.add_child(cal_detail_left_lbl)

	cal_detail_right_lbl = Label.new()
	cal_detail_right_lbl.add_theme_font_size_override("font_size", 16)
	cal_detail_right_lbl.add_theme_color_override("font_color", Color("#2E8B70"))
	_apply_extrabold(cal_detail_right_lbl)
	det_mid.add_child(cal_detail_right_lbl)

	var det_btns := HBoxContainer.new()
	det_btns.add_theme_constant_override("separation", 10)
	det_vbox.add_child(det_btns)

	cal_detail_home_btn = Button.new()
	cal_detail_home_btn.text = "ホームへ"
	cal_detail_home_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cal_detail_home_btn.custom_minimum_size = Vector2(0, 50)
	cal_detail_home_btn.add_theme_font_size_override("font_size", 16)
	_apply_extrabold(cal_detail_home_btn)
	_style_button(cal_detail_home_btn, ACCENT_SOFT, TEXT_DARK, 16)
	cal_detail_home_btn.pressed.connect(func():
		sfx.play("ui_click")
		_go_to_title()
	)
	det_btns.add_child(cal_detail_home_btn)

	cal_detail_play_btn = Button.new()
	cal_detail_play_btn.text = "もういちど遊ぶ"
	cal_detail_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cal_detail_play_btn.custom_minimum_size = Vector2(0, 50)
	cal_detail_play_btn.add_theme_font_size_override("font_size", 16)
	_apply_extrabold(cal_detail_play_btn)
	_style_button(cal_detail_play_btn, ACCENT_TEAL, Color.WHITE, 16)
	cal_detail_play_btn.pressed.connect(func():
		sfx.play("ui_click")
		_start_daily_for_date(cal_view_year, cal_view_month, cal_selected_day, true)
	)
	det_btns.add_child(cal_detail_play_btn)

	# Bottom centering spacer
	var bot_sp := Control.new()
	bot_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_sp.size_flags_stretch_ratio = 0.34
	bot_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(bot_sp)

	# 5. Bottom Navigation Bar
	daily_calendar_view.add_child(_build_bottom_nav_bar("home"))


func _open_daily_calendar(celebrate: bool = false, summary: Dictionary = {}) -> void:
	cal_celebrate_mode = celebrate
	cal_celebrate_summary = summary

	if celebrate and summary.has("date_key"):
		var parsed: Dictionary = StatsManager.parse_date_key(str(summary["date_key"]))
		cal_view_year = int(parsed["year"])
		cal_view_month = int(parsed["month"])
		cal_selected_day = int(parsed["day"])
	else:
		var td: Dictionary = Time.get_date_dict_from_system()
		cal_view_year = int(td["year"])
		cal_view_month = int(td["month"])
		cal_selected_day = int(td["day"])

	_refresh_daily_calendar_month(celebrate)
	_switch_screen(Screen.DAILY_CALENDAR, true)

	if celebrate and hex_calendar_view != null:
		hex_calendar_view.play_stamp_animation(cal_selected_day)


func _shift_calendar_month(delta_month: int) -> void:
	var td: Dictionary = Time.get_date_dict_from_system()
	var ty: int = int(td["year"])
	var tm: int = int(td["month"])

	var ny: int = cal_view_year
	var nm: int = cal_view_month + delta_month
	if nm < 1:
		nm = 12
		ny -= 1
	elif nm > 12:
		nm = 1
		ny += 1

	# Prevent navigating into future months
	if ny > ty or (ny == ty and nm > tm):
		return

	cal_celebrate_mode = false
	cal_view_year = ny
	cal_view_month = nm
	if ny == ty and nm == tm:
		cal_selected_day = int(td["day"])
	else:
		cal_selected_day = StatsManager.get_days_in_month(ny, nm)
	_refresh_daily_calendar_month(false)


func _refresh_daily_calendar_month(pre_stamp: bool = false) -> void:
	var td: Dictionary = Time.get_date_dict_from_system()
	var ty: int = int(td["year"])
	var tm: int = int(td["month"])

	if hex_calendar_view != null:
		hex_calendar_view.setup_month(cal_view_year, cal_view_month, stats, cal_selected_day)

	if cal_nav_month_lbl != null:
		cal_nav_month_lbl.text = "%d年 %d月" % [cal_view_year, cal_view_month]
	if cal_next_month_btn != null:
		cal_next_month_btn.disabled = (cal_view_year > ty or (cal_view_year == ty and cal_view_month >= tm))

	var days_in_m: int = StatsManager.get_days_in_month(cal_view_year, cal_view_month)
	var m_clears: int = stats.get_month_clear_count(cal_view_year, cal_view_month)
	var was_first: bool = bool(cal_celebrate_summary.get("was_first_clear", false))
	var shown_clears: int = maxi(0, m_clears - 1) if (pre_stamp and was_first) else m_clears

	_update_calendar_progress_ui(shown_clears, days_in_m, false)
	_update_calendar_streak_ui(false)
	_refresh_daily_calendar_detail()


func _update_calendar_progress_ui(clears: int, days_in_m: int, show_plus_one: bool) -> void:
	if cal_month_title_lbl != null:
		cal_month_title_lbl.text = "%d月のスタンプ" % cal_view_month
	if cal_month_count_lbl != null:
		cal_month_count_lbl.text = "%d / %d日%s" % [clears, days_in_m, " (+1)" if show_plus_one else ""]
	cal_prog_ratio = float(clears) / float(maxi(1, days_in_m))
	if cal_prog_fill_ctrl != null:
		cal_prog_fill_ctrl.queue_redraw()
	var thresholds: Array[int] = [7, 15, 25, days_in_m]
	for i in range(mini(cal_milestone_lbls.size(), thresholds.size())):
		var reached: bool = (clears >= thresholds[i])
		var base_t: String = ["7日", "15日", "25日", "全制覇"][i]
		cal_milestone_lbls[i].text = ("★ " + base_t) if reached else base_t
		cal_milestone_lbls[i].add_theme_color_override("font_color", Color("#2E8B70") if reached else TEXT_MUTED)


func _update_calendar_streak_ui(glow: bool) -> void:
	var streak: int = stats.get_daily_streak()
	if cal_streak_lbl != null:
		cal_streak_lbl.text = ("%d日連続!" % streak) if (glow and streak > 0) else ("%d日連続" % streak)
		cal_streak_lbl.add_theme_color_override("font_color", Color("#9A5512") if glow else TEXT_DARK)
	if cal_streak_panel != null:
		var bg_c: Color = Color("#FFF6DC") if glow else Color(1.0, 1.0, 1.0, 0.96)
		var bd_c: Color = Color("#F4B942") if glow else Color("#E8DEC9")
		var sp_sb := _make_pill_style(bg_c, 999, true, bd_c, 2)
		sp_sb.content_margin_left = 10
		sp_sb.content_margin_right = 12
		sp_sb.content_margin_top = 6
		sp_sb.content_margin_bottom = 6
		cal_streak_panel.add_theme_stylebox_override("panel", sp_sb)


func _refresh_daily_calendar_detail() -> void:
	var dow: int = StatsManager.get_weekday(cal_view_year, cal_view_month, cal_selected_day)
	var dow_s: String = HexCalendarView.WEEKDAY_LABELS[clampi(dow, 0, 6)]
	var date_key: String = StatsManager.make_date_key(cal_view_year, cal_view_month, cal_selected_day)
	var rec: Dictionary = stats.get_daily_record(date_key)
	var is_cleared: bool = not rec.is_empty()

	if cal_celebrate_mode:
		var card_sb := _make_pill_style(Color("#FFFBF0"), 22, true, Color("#FFD84D"), 3)
		card_sb.content_margin_left = 16
		card_sb.content_margin_right = 16
		card_sb.content_margin_top = 14
		card_sb.content_margin_bottom = 14
		cal_detail_card.add_theme_stylebox_override("panel", card_sb)

		cal_detail_date_lbl.text = "%d月%d日（%s）クリア！" % [cal_view_month, cal_selected_day, dow_s]
		var was_first: bool = bool(cal_celebrate_summary.get("was_first_clear", true))
		var is_best: bool = bool(cal_celebrate_summary.get("is_new_best", false))
		cal_detail_tag_lbl.text = "★ スタンプGET" if was_first else ("★ ベスト更新！" if is_best else "★ クリア済")
		cal_detail_tag_lbl.add_theme_color_override("font_color", Color("#5C3A28"))
		var tag_sb := _make_pill_style(Color("#FFD84D"), 999, false)
		tag_sb.content_margin_left = 10
		tag_sb.content_margin_right = 10
		tag_sb.content_margin_top = 3
		tag_sb.content_margin_bottom = 3
		cal_detail_tag_panel.add_theme_stylebox_override("panel", tag_sb)

		var t_val: float = float(cal_celebrate_summary.get("elapsed", float(rec.get("time", -1.0))))
		var mis_val: int = int(cal_celebrate_summary.get("mistakes", 0))
		cal_detail_left_lbl.text = "ミス %d回   ｜   %d日連続" % [mis_val, stats.get_daily_streak()]
		cal_detail_right_lbl.text = "タイム %s" % StatsManager.format_time(t_val)

		cal_detail_home_btn.visible = true
		cal_detail_home_btn.text = "ホームへもどる"
		_style_button(cal_detail_home_btn, ACCENT_TEAL, Color.WHITE, 16)
		cal_detail_play_btn.visible = false
	else:
		var card_sb := _make_pill_style(Color(1.0, 0.992, 0.976, 0.98), 22, true, Color.WHITE, 3)
		card_sb.content_margin_left = 16
		card_sb.content_margin_right = 16
		card_sb.content_margin_top = 14
		card_sb.content_margin_bottom = 14
		cal_detail_card.add_theme_stylebox_override("panel", card_sb)

		cal_detail_date_lbl.text = "%d月%d日（%s）のデイリー" % [cal_view_month, cal_selected_day, dow_s]
		var tag_bg: Color = Color("#E3F5EB") if is_cleared else Color("#F3EAE0")
		var tag_col: Color = Color("#287D5B") if is_cleared else TEXT_MUTED
		var no_mis: bool = bool(rec.get("no_mistake", int(rec.get("mistakes", 1)) == 0)) if is_cleared else false
		cal_detail_tag_lbl.text = ("★ クリア済" if no_mis else "✓ クリア済") if is_cleared else "未クリア"
		cal_detail_tag_lbl.add_theme_color_override("font_color", tag_col)
		var tag_sb := _make_pill_style(tag_bg, 999, false)
		tag_sb.content_margin_left = 10
		tag_sb.content_margin_right = 10
		tag_sb.content_margin_top = 3
		tag_sb.content_margin_bottom = 3
		cal_detail_tag_panel.add_theme_stylebox_override("panel", tag_sb)

		cal_detail_left_lbl.text = "幅9（61マス・9匹）"
		if is_cleared:
			cal_detail_right_lbl.text = "ベスト %s" % StatsManager.format_time(float(rec.get("time", -1.0)))
			cal_detail_play_btn.text = "もういちど遊ぶ"
		else:
			cal_detail_right_lbl.text = "バックナンバー"
			cal_detail_play_btn.text = "%d/%d をプレイ" % [cal_view_month, cal_selected_day]

		cal_detail_home_btn.visible = true
		cal_detail_home_btn.text = "ホームへ"
		_style_button(cal_detail_home_btn, ACCENT_SOFT, TEXT_DARK, 16)
		cal_detail_play_btn.visible = true


func _on_calendar_stamp_landed(_year: int, _month: int, _day: int) -> void:
	sfx.play("mole_pop", 0.04)
	if hex_board_view != null and hex_board_view.haptics_enabled:
		HapticsHelper.vibrate(48, 230)

	var days_in_m: int = StatsManager.get_days_in_month(cal_view_year, cal_view_month)
	var m_clears: int = stats.get_month_clear_count(cal_view_year, cal_view_month)
	var was_first: bool = bool(cal_celebrate_summary.get("was_first_clear", false))

	# Smoothly tween monthly progress fill + pop streak pill & celebration card!
	var start_ratio: float = cal_prog_ratio
	var target_ratio: float = float(m_clears) / float(maxi(1, days_in_m))
	_update_calendar_progress_ui(m_clears, days_in_m, was_first)
	cal_prog_ratio = start_ratio
	var tw := create_tween()
	tw.tween_method(func(val: float):
		cal_prog_ratio = val
		if cal_prog_fill_ctrl != null:
			cal_prog_fill_ctrl.queue_redraw()
	, start_ratio, target_ratio, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_calendar_streak_ui(true)

	if cal_streak_panel != null:
		cal_streak_panel.pivot_offset = cal_streak_panel.size * 0.5
		cal_streak_panel.scale = Vector2(1.24, 1.24)
		var stw := create_tween()
		stw.tween_property(cal_streak_panel, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if cal_detail_card != null:
		cal_detail_card.pivot_offset = cal_detail_card.size * 0.5
		cal_detail_card.scale = Vector2(1.05, 1.05)
		var ctw := create_tween()
		ctw.tween_property(cal_detail_card, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ==============================================================================
# SCREEN 3: GAMEPLAY (100% Honeycomb)
# ==============================================================================
func _build_game_view() -> void:
	game_view = Control.new()
	game_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_view.visible = false
	add_child(game_view)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 26)
	game_view.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	var home_btn := Button.new()
	home_btn.text = ""
	home_btn.custom_minimum_size = Vector2(46, 44)
	_style_button(home_btn, CARD_COLOR, TEXT_DARK, 22)
	home_btn.pressed.connect(func():
		sfx.play("ui_click")
		if current_mode == GameMode.STAGE:
			_open_stages_screen()
		elif current_mode == GameMode.DAILY and daily_launched_from_calendar:
			_open_daily_calendar(false)
		else:
			_go_to_title()
	)
	header.add_child(home_btn)
	_attach_centered_icon(home_btn, "back", func(): return TEXT_DARK, Vector2(20, 20))

	mode_btn = Button.new()
	mode_btn.text = ""
	mode_btn.custom_minimum_size = Vector2(102, 44)
	_style_button(mode_btn, CARD_COLOR, TEXT_DARK, 22)
	mode_btn.pressed.connect(func():
		sfx.play("ui_click")
		if current_mode == GameMode.FREE:
			_show_hex_size_modal(true)
		elif current_mode == GameMode.STAGE:
			_open_stages_screen()
		elif current_mode == GameMode.DAILY:
			_open_daily_calendar(false)
	)
	header.add_child(mode_btn)

	var mode_center := CenterContainer.new()
	mode_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	mode_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_btn.add_child(mode_center)

	var mode_hbox := HBoxContainer.new()
	mode_hbox.add_theme_constant_override("separation", 5)
	mode_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_center.add_child(mode_hbox)

	mode_hbox.add_child(_make_icon_ctrl("hex_badge", ACCENT_TEAL, Vector2(16, 16)))

	mode_btn_lbl = Label.new()
	mode_btn_lbl.text = "幅7 ▾"
	mode_btn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mode_btn_lbl.add_theme_font_size_override("font_size", 15)
	mode_btn_lbl.add_theme_color_override("font_color", TEXT_DARK)
	mode_btn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_hbox.add_child(mode_btn_lbl)

	var timer_wrap := PanelContainer.new()
	timer_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timer_wrap.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 22, true))
	header.add_child(timer_wrap)

	var timer_center := CenterContainer.new()
	timer_wrap.add_child(timer_center)

	var timer_hbox := HBoxContainer.new()
	timer_hbox.add_theme_constant_override("separation", 6)
	timer_center.add_child(timer_hbox)

	timer_hbox.add_child(_make_icon_ctrl("clock", TEXT_MUTED, Vector2(18, 18)))

	timer_label = Label.new()
	timer_label.text = "00:00.0"
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_size_override("font_size", 21)
	timer_label.add_theme_color_override("font_color", TEXT_DARK)
	timer_hbox.add_child(timer_label)

	mistake_badge = PanelContainer.new()
	mistake_badge.custom_minimum_size = Vector2(66, 44)
	mistake_badge.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 22, true))
	header.add_child(mistake_badge)

	var mis_center := CenterContainer.new()
	mistake_badge.add_child(mis_center)

	var mis_hbox := HBoxContainer.new()
	mis_hbox.add_theme_constant_override("separation", 5)
	mis_center.add_child(mis_hbox)

	mistake_icon = Control.new()
	mistake_icon.custom_minimum_size = Vector2(18, 18)
	mistake_icon.draw.connect(func():
		var col: Color = Color.WHITE if mistakes_this_game > 0 else TEXT_MUTED
		UiIcons.draw_icon(mistake_icon, "rock_mistake", col)
	)
	mis_hbox.add_child(mistake_icon)

	mistake_label = Label.new()
	mistake_label.text = "0"
	mistake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mistake_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mistake_label.add_theme_font_size_override("font_size", 17)
	mistake_label.add_theme_color_override("font_color", TEXT_MUTED)
	mis_hbox.add_child(mistake_label)

	var settings_btn := Button.new()
	settings_btn.text = ""
	settings_btn.custom_minimum_size = Vector2(46, 44)
	_style_button(settings_btn, CARD_COLOR, TEXT_DARK, 22)
	settings_btn.pressed.connect(func():
		sfx.play("ui_click")
		_show_settings_modal()
	)
	header.add_child(settings_btn)
	_attach_centered_icon(settings_btn, "settings", func(): return TEXT_DARK, Vector2(21, 21))

	# Rule Sub-bar
	var hint_bar := PanelContainer.new()
	hint_bar.add_theme_stylebox_override("panel", _make_pill_style(ACCENT_SOFT, 14, false))
	vbox.add_child(hint_bar)

	var hint_lbl := Label.new()
	hint_lbl.text = "1色に1匹 ・ 3方向の直線に1匹ずつ"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	hint_bar.add_child(hint_lbl)

	# Progress Mole Indicator
	var ind_center := CenterContainer.new()
	vbox.add_child(ind_center)

	var ind_panel := PanelContainer.new()
	ind_panel.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 20, true))
	ind_center.add_child(ind_panel)

	indicator_hbox = HBoxContainer.new()
	indicator_hbox.add_theme_constant_override("separation", 6)
	ind_panel.add_child(indicator_hbox)

	# 3-Direction Guide Bar (above white rounded board card)
	var guide_bar := CenterContainer.new()
	vbox.add_child(guide_bar)

	var guide_hbox := HBoxContainer.new()
	guide_hbox.add_theme_constant_override("separation", 12)
	guide_bar.add_child(guide_hbox)

	var guide_lbl := Label.new()
	guide_lbl.text = "ガイド"
	guide_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide_lbl.add_theme_font_size_override("font_size", 13)
	guide_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	guide_hbox.add_child(guide_lbl)

	hex_guide_btns.clear()
	hex_guide_icons.clear()
	var axis_order: Array[int] = [0, 2, 1] # ↘, ↔, ↙
	for ax_idx: int in axis_order:
		var gbtn := Button.new()
		gbtn.custom_minimum_size = Vector2(68, 38)
		gbtn.focus_mode = Control.FOCUS_NONE
		var captured_ax: int = ax_idx
		gbtn.pressed.connect(func():
			if hex_board_view != null:
				hex_board_view.toggle_guide_axis(captured_ax)
		)
		guide_hbox.add_child(gbtn)
		hex_guide_btns.append(gbtn)

		var icon := Control.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.draw.connect(func():
			var is_on: bool = (hex_board_view != null and hex_board_view.active_guide_axis == captured_ax)
			HexBoardView.draw_guide_arrow_icon(icon, captured_ax, is_on)
		)
		gbtn.add_child(icon)
		hex_guide_icons.append(icon)

	# Board Card
	var board_outer := CenterContainer.new()
	board_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(board_outer)

	var board_card := PanelContainer.new()
	board_card.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 20, true))
	board_outer.add_child(board_card)

	hex_board_view = HexBoardView.new()
	hex_board_view.custom_minimum_size = Vector2(468, 468)
	hex_board_view.auto_x_enabled = bool(stats.get_setting("auto_x", false))
	hex_board_view.haptics_enabled = bool(stats.get_setting("haptics", true))
	hex_board_view.state_changed.connect(_on_board_state_changed)
	hex_board_view.mistake_occurred.connect(_on_mistake_occurred)
	hex_board_view.correct_mole_placed.connect(_on_correct_mole_placed)
	hex_board_view.puzzle_solved.connect(_on_puzzle_solved)
	hex_board_view.guide_axis_changed.connect(_on_hex_guide_axis_changed)
	hex_board_view.sfx_requested.connect(func(sname: String, jitter: float): sfx.play(sname, jitter))
	hex_board_view.sfx_pitched_requested.connect(func(sname: String, pitch: float): sfx.play_pitched(sname, pitch))
	board_card.add_child(hex_board_view)
	_refresh_hex_guide_buttons(-1)

	# Operation Hint
	var op_hint := Label.new()
	if OS.has_feature("web") and not OS.has_feature("web_android") and not OS.has_feature("web_ios"):
		op_hint.text = "クリック/ドラッグ：草をふむ   ｜   長押し/右クリック：モグラ"
	else:
		op_hint.text = "タップ / なぞる：草をふむ   ｜   長押し：モグラを引っこ抜く"
	op_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	op_hint.add_theme_font_size_override("font_size", 12)
	op_hint.add_theme_color_override("font_color", TEXT_MUTED)
	vbox.add_child(op_hint)

	# Footer (4 polished icon + caption action buttons)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	vbox.add_child(footer)

	undo_btn = Button.new()
	undo_btn.text = ""
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.custom_minimum_size = Vector2(0, 62)
	_style_button(undo_btn, CARD_COLOR, TEXT_DARK, 18)
	undo_btn.pressed.connect(_on_undo_pressed)
	footer.add_child(undo_btn)
	var undo_parts: Dictionary = _build_footer_icon_content(undo_btn, "戻す", func(ctrl: Control):
		var col: Color = TEXT_MUTED.lerp(BG_COLOR, 0.45) if undo_btn.disabled else TEXT_DARK
		UiIcons.draw_icon(ctrl, "undo", col)
	)
	undo_icon = undo_parts["icon"]
	undo_lbl = undo_parts["label"]

	clear_x_btn = Button.new()
	clear_x_btn.text = ""
	clear_x_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_x_btn.custom_minimum_size = Vector2(0, 62)
	_style_button(clear_x_btn, CARD_COLOR, TEXT_DARK, 18)
	clear_x_btn.pressed.connect(func():
		if hex_board_view.clear_normal_crosses():
			_refresh_undo_button()
	)
	footer.add_child(clear_x_btn)
	var clear_parts: Dictionary = _build_footer_icon_content(clear_x_btn, "草もどし", func(ctrl: Control):
		UiIcons.draw_icon(ctrl, "grass_reset", ACCENT_GREEN.darkened(0.12))
	)
	clear_x_icon = clear_parts["icon"]
	clear_x_lbl = clear_parts["label"]

	auto_x_btn = Button.new()
	auto_x_btn.text = ""
	auto_x_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_x_btn.custom_minimum_size = Vector2(0, 62)
	auto_x_btn.pressed.connect(func():
		sfx.play("ui_click")
		_on_toggle_auto_x()
	)
	footer.add_child(auto_x_btn)
	var auto_parts: Dictionary = _build_footer_icon_content(auto_x_btn, "オート OFF", func(ctrl: Control):
		var col: Color = Color.WHITE if (hex_board_view != null and hex_board_view.auto_x_enabled) else TEXT_MUTED
		UiIcons.draw_icon(ctrl, "auto_sparkle", col)
	)
	auto_x_icon = auto_parts["icon"]
	auto_x_lbl = auto_parts["label"]
	_refresh_auto_x_button()

	new_board_btn = Button.new()
	new_board_btn.text = ""
	new_board_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_board_btn.custom_minimum_size = Vector2(0, 62)
	_style_button(new_board_btn, ACCENT_BROWN, Color.WHITE, 18)
	new_board_btn.pressed.connect(func():
		sfx.play("ui_click")
		_restart_current_mode()
	)
	footer.add_child(new_board_btn)
	var new_parts: Dictionary = _build_footer_icon_content(new_board_btn, "新規", func(ctrl: Control):
		UiIcons.draw_icon(ctrl, "refresh", Color.WHITE)
	, Color.WHITE)
	new_board_icon = new_parts["icon"]
	new_board_lbl = new_parts["label"]


func _attach_centered_icon(btn: Button, icon_name: String, color_fn: Callable, icon_sz: Vector2) -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var icon := Control.new()
	icon.custom_minimum_size = icon_sz
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func():
		UiIcons.draw_icon(icon, icon_name, color_fn.call())
	)
	center.add_child(icon)
	return icon


func _build_footer_icon_content(btn: Button, caption: String, draw_fn: Callable, label_col: Color = TEXT_DARK) -> Dictionary:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var col_box := VBoxContainer.new()
	col_box.add_theme_constant_override("separation", 3)
	col_box.alignment = BoxContainer.ALIGNMENT_CENTER
	col_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(col_box)

	var icon_wrap := CenterContainer.new()
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_box.add_child(icon_wrap)

	var icon := Control.new()
	icon.custom_minimum_size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func():
		draw_fn.call(icon)
	)
	icon_wrap.add_child(icon)

	var lbl := Label.new()
	lbl.text = caption
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", label_col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_box.add_child(lbl)

	return {"icon": icon, "label": lbl}


# ==============================================================================
# NAVIGATION & GAME LAUNCH
# ==============================================================================
func _switch_screen(target: int, animate: bool = true) -> void:
	_close_modals()
	current_screen = target
	if target != Screen.GAME:
		timer_running = false

	var views: Dictionary = {
		Screen.SPLASH: splash_view,
		Screen.TITLE: title_view,
		Screen.STAGES: stages_view,
		Screen.DAILY_CALENDAR: daily_calendar_view,
		Screen.GAME: game_view,
	}
	for k: int in views.keys():
		var v: Control = views[k]
		if v == null:
			continue
		if k == target:
			v.visible = true
			if animate:
				v.modulate.a = 0.0
				v.position.y = 14.0
				var tw := create_tween().set_parallel(true)
				tw.tween_property(v, "modulate:a", 1.0, 0.22).set_ease(Tween.EASE_OUT)
				tw.tween_property(v, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				v.modulate.a = 1.0
				v.position.y = 0.0
		else:
			v.visible = false


func _go_to_title() -> void:
	_refresh_title_ui()
	_switch_screen(Screen.TITLE, true)


static func _hex_short(radius: int) -> String:
	return "幅%d" % (2 * radius + 1)


static func _hex_label(radius: int) -> String:
	var d: int = 2 * radius + 1
	var cells: int = 3 * radius * radius + 3 * radius + 1
	var tier: String = "入門"
	if radius == 3:
		tier = "初級"
	elif radius == 4:
		tier = "中級"
	elif radius >= 5:
		tier = "上級"
	return "幅%d（%s・%d匹 / %dマス）" % [d, tier, d, cells]


func _start_free_game(radius: int) -> void:
	current_mode = GameMode.FREE
	current_hex_radius = radius
	stats.set_setting("last_hex_radius", radius)
	mode_btn_lbl.text = "%s ▾" % _hex_short(radius)
	new_board_lbl.text = "新規"
	_switch_screen(Screen.GAME, true)
	_launch_hex_generation(radius, 0)


func _start_stage_game(stage_id: int) -> void:
	current_mode = GameMode.STAGE
	current_stage_id = clampi(stage_id, 1, StatsManager.TOTAL_STAGES)
	var radius: int = StatsManager.get_stage_radius(current_stage_id)
	var seed_val: int = StatsManager.get_stage_seed(current_stage_id)
	mode_btn_lbl.text = "Stage %d" % current_stage_id
	new_board_lbl.text = "やり直す"
	_switch_screen(Screen.GAME, true)
	_launch_hex_generation(radius, seed_val)


func _start_daily_game() -> void:
	var td: Dictionary = Time.get_date_dict_from_system()
	_start_daily_for_date(int(td["year"]), int(td["month"]), int(td["day"]), false)


func _start_daily_for_date(year: int, month: int, day: int, from_calendar: bool = false) -> void:
	current_mode = GameMode.DAILY
	current_daily_year = year
	current_daily_month = month
	current_daily_day = day
	current_daily_key = StatsManager.make_date_key(year, month, day)
	daily_launched_from_calendar = from_calendar
	var seed_val: int = StatsManager.get_seed_for_date(year, month, day)
	mode_btn_lbl.text = "%d/%d" % [month, day]
	new_board_lbl.text = "やり直す"
	_switch_screen(Screen.GAME, true)
	_launch_hex_generation(StatsManager.DAILY_RADIUS, seed_val)


func _restart_current_mode() -> void:
	if current_mode == GameMode.FREE:
		_launch_hex_generation(current_hex_radius, 0)
	elif current_mode == GameMode.STAGE:
		_launch_hex_generation(StatsManager.get_stage_radius(current_stage_id), StatsManager.get_stage_seed(current_stage_id))
	else:
		_launch_hex_generation(StatsManager.DAILY_RADIUS, StatsManager.get_seed_for_date(current_daily_year, current_daily_month, current_daily_day))


func _launch_hex_generation(radius: int, seed_val: int) -> void:
	if is_generating:
		return
	_close_modals()
	timer_running = false
	elapsed_time = 0.0
	mistakes_this_game = 0
	_refresh_mistake_badge(false)
	timer_label.text = "00:00.0"

	is_generating = true
	loading_overlay.visible = true
	gen_result = {}
	if OS.has_feature("web"):
		call_deferred("_generate_board_sync", radius, seed_val)
	else:
		gen_task_id = WorkerThreadPool.add_task(func():
			gen_result = HexBoardGenerator.generate(radius, seed_val)
		)


func _generate_board_sync(radius: int, seed_val: int) -> void:
	await get_tree().process_frame
	var puzzle: Dictionary = HexBoardGenerator.generate(radius, seed_val)
	is_generating = false
	loading_overlay.visible = false
	_on_board_generated(puzzle)


func _on_board_generated(puzzle: Dictionary) -> void:
	hex_board_view.setup_board(puzzle)
	_refresh_mistake_badge(false)
	_refresh_auto_x_button()
	_rebuild_indicators(int(puzzle["size"]))
	_refresh_undo_button()
	timer_running = true


func _on_hex_guide_axis_changed(axis_idx: int) -> void:
	_refresh_hex_guide_buttons(axis_idx)


func _refresh_hex_guide_buttons(active_axis: int) -> void:
	var axis_order: Array[int] = [0, 2, 1]
	for i in range(mini(hex_guide_btns.size(), axis_order.size())):
		var is_on: bool = (active_axis == axis_order[i])
		var bg: Color = ACCENT_TEAL if is_on else CARD_COLOR
		var border_col: Color = ACCENT_TEAL.darkened(0.15) if is_on else Color("#D9CEC2")
		_style_button(hex_guide_btns[i], bg, Color.WHITE if is_on else TEXT_DARK, 19, border_col, 2)
		if i < hex_guide_icons.size():
			hex_guide_icons[i].queue_redraw()


func _rebuild_indicators(n: int) -> void:
	for ch in indicator_hbox.get_children():
		ch.queue_free()

	var pal: Array[Color] = HexBoardView.PALETTE
	var icon_sz: int = 34 if n <= 7 else (28 if n <= 9 else 25)
	indicator_hbox.add_theme_constant_override("separation", 4 if n >= 10 else 6)
	for i in range(n):
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(icon_sz, icon_sz + 4)

		var tex_rect := TextureRect.new()
		tex_rect.name = "Icon"
		tex_rect.texture = tex_mole_sil
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.custom_minimum_size = Vector2(icon_sz, icon_sz)
		tex_rect.size = Vector2(icon_sz, icon_sz)
		tex_rect.modulate = pal[i % pal.size()]
		slot.add_child(tex_rect)

		var dot := ColorRect.new()
		dot.name = "Dot"
		dot.color = pal[i % pal.size()]
		dot.size = Vector2(8, 8) if n >= 10 else Vector2(9, 9)
		dot.position = Vector2(icon_sz - dot.size.x, icon_sz - 7)
		dot.visible = false
		slot.add_child(dot)

		indicator_hbox.add_child(slot)


func _on_board_state_changed(region_status: Array) -> void:
	_refresh_undo_button()
	var pal: Array[Color] = HexBoardView.PALETTE
	var slots: Array[Node] = indicator_hbox.get_children()
	for i in range(mini(slots.size(), region_status.size())):
		var tex_rect := slots[i].get_node("Icon") as TextureRect
		var dot := slots[i].get_node("Dot") as ColorRect
		var st: int = int(region_status[i])
		if st == 0:
			tex_rect.texture = tex_mole_sil
			tex_rect.modulate = pal[i % pal.size()]
			dot.visible = false
		elif st == 1:
			tex_rect.texture = tex_mole_happy
			tex_rect.modulate = Color.WHITE
			dot.visible = true
		else:
			tex_rect.texture = tex_mole_panic
			tex_rect.modulate = Color.WHITE
			dot.visible = true


func _on_mistake_occurred() -> void:
	mistakes_this_game += 1
	_refresh_mistake_badge(true)


func _refresh_mistake_badge(animate: bool = false) -> void:
	if mistake_label == null or mistake_badge == null:
		return
	mistake_label.text = "%d" % mistakes_this_game
	if mistakes_this_game == 0:
		mistake_badge.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 22, true))
		mistake_label.add_theme_color_override("font_color", TEXT_MUTED)
	else:
		mistake_badge.add_theme_stylebox_override("panel", _make_pill_style(ACCENT_RED, 22, true))
		mistake_label.add_theme_color_override("font_color", Color.WHITE)
	if mistake_icon != null:
		mistake_icon.queue_redraw()
	if animate:
		mistake_badge.pivot_offset = mistake_badge.size * 0.5
		mistake_badge.scale = Vector2(1.28, 1.28)
		var tw := create_tween()
		tw.tween_property(mistake_badge, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_correct_mole_placed(region_id: int) -> void:
	var slots: Array[Node] = indicator_hbox.get_children()
	if region_id >= 0 and region_id < slots.size():
		var slot := slots[region_id] as Control
		slot.pivot_offset = slot.size * 0.5
		slot.scale = Vector2(1.45, 1.45)
		var tw := create_tween()
		tw.tween_property(slot, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_undo_button() -> void:
	if undo_btn == null or hex_board_view == null:
		return
	undo_btn.disabled = not hex_board_view.can_undo()
	var col: Color = TEXT_MUTED.lerp(BG_COLOR, 0.45) if undo_btn.disabled else TEXT_DARK
	if undo_lbl != null:
		undo_lbl.add_theme_color_override("font_color", col)
	if undo_icon != null:
		undo_icon.queue_redraw()


func _on_undo_pressed() -> void:
	hex_board_view.undo()
	_refresh_undo_button()


func _on_toggle_auto_x() -> void:
	var next_val: bool = not hex_board_view.auto_x_enabled
	hex_board_view.auto_x_enabled = next_val
	stats.set_setting("auto_x", next_val)
	_refresh_auto_x_button()


func _refresh_auto_x_button() -> void:
	if auto_x_btn == null or hex_board_view == null:
		return
	if hex_board_view.auto_x_enabled:
		auto_x_lbl.text = "オート ON"
		auto_x_lbl.add_theme_color_override("font_color", Color.WHITE)
		_style_button(auto_x_btn, ACCENT_GREEN, Color.WHITE, 18)
	else:
		auto_x_lbl.text = "オート OFF"
		auto_x_lbl.add_theme_color_override("font_color", TEXT_MUTED)
		_style_button(auto_x_btn, CARD_COLOR, TEXT_MUTED, 18)
	if auto_x_icon != null:
		auto_x_icon.queue_redraw()


func _on_puzzle_solved() -> void:
	timer_running = false
	var summary: Dictionary = {}
	if current_mode == GameMode.FREE:
		summary = stats.record_hex_clear(current_hex_radius, elapsed_time, mistakes_this_game)
	elif current_mode == GameMode.STAGE:
		summary = stats.record_stage_clear(current_stage_id, elapsed_time, mistakes_this_game)
	else:
		summary = stats.record_daily_clear(current_daily_key, elapsed_time, mistakes_this_game)

	await get_tree().create_timer(0.85).timeout
	if current_mode == GameMode.DAILY:
		_open_daily_calendar(true, summary)
	else:
		_show_clear_modal(summary)


# ==============================================================================
# MODALS
# ==============================================================================
func _close_modals() -> void:
	for ch in modal_layer.get_children():
		ch.queue_free()
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if current_screen == Screen.GAME and hex_board_view != null and not hex_board_view.is_solved and not is_generating:
		timer_running = true


func _create_modal_shell(title_text: String, close_on_backdrop: bool = true) -> VBoxContainer:
	_close_modals()
	timer_running = false
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.18, 0.12, 0.08, 0.45)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	if close_on_backdrop:
		backdrop.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
				sfx.play("ui_click")
				_close_modals()
		)
	modal_layer.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(444, 0)
	var sb: StyleBoxFlat = _make_pill_style(BG_COLOR, 26, true, ACCENT_SOFT, 2)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	card.scale = Vector2(0.88, 0.88)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.16)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", TEXT_DARK)
	_apply_extrabold(title)
	vbox.add_child(title)

	return vbox


func _show_hex_size_modal(start_immediately: bool) -> void:
	var vbox: VBoxContainer = _create_modal_shell("草原サイズをえらぶ")
	for rad: int in AVAILABLE_HEX_RADII:
		var st: Dictionary = stats.get_hex_stats(rad)
		var best_str: String = StatsManager.format_time(float(st.get("best_time", -1.0)))
		var clears: int = int(st.get("clears", 0))
		var btn := Button.new()
		btn.text = "%s\nベスト %s ／ %d勝" % [_hex_label(rad), best_str, clears]
		btn.custom_minimum_size = Vector2(0, 62)
		btn.add_theme_font_size_override("font_size", 15)
		if rad == current_hex_radius:
			_style_button(btn, ACCENT_TEAL, Color.WHITE, 16)
		else:
			_style_button(btn, CARD_COLOR, TEXT_DARK, 16)
		var chosen_rad: int = rad
		btn.pressed.connect(func():
			sfx.play("ui_click")
			current_hex_radius = chosen_rad
			stats.set_setting("last_hex_radius", chosen_rad)
			if start_immediately:
				_start_free_game(chosen_rad)
			else:
				_refresh_title_ui()
				_close_modals()
		)
		vbox.add_child(btn)

	var cancel := Button.new()
	cancel.text = "とじる"
	cancel.custom_minimum_size = Vector2(0, 44)
	_style_button(cancel, ACCENT_SOFT, TEXT_MUTED, 14)
	cancel.pressed.connect(func():
		sfx.play("ui_click")
		_close_modals()
	)
	vbox.add_child(cancel)


func _show_howto_modal() -> void:
	var vbox: VBoxContainer = _create_modal_shell("あそびかた")

	var steps: Array = [
		{
			"title": "① 1色に1匹・3方向の直線に1匹ずつ",
			"desc": "それぞれの色エリアに1匹ずつ、さらに\n↘・↔・↙ のどの直線にも1匹ずつモグラがいます。",
			"step": 1,
		},
		{
			"title": "② タップ / なぞりで「草をふむ」",
			"desc": "モグラがいないマスは草をふんでマーク。\n盤面上のガイドボタンで3方向の列を確認できます。",
			"step": 2,
		},
		{
			"title": "③ 長押しでモグラを引っこ抜く！",
			"desc": "ここだ！というマスを長押しでスポン！\nいない場所を掘ると硬い岩が出てミスになります。",
			"step": 3,
		},
	]

	for s_var in steps:
		var s_dict: Dictionary = s_var
		var card := PanelContainer.new()
		var psb := _make_pill_style(CARD_COLOR, 16, false)
		psb.content_margin_left = 12
		psb.content_margin_right = 12
		psb.content_margin_top = 10
		psb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", psb)
		vbox.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var illus := Control.new()
		illus.custom_minimum_size = Vector2(76, 68)
		var step_id: int = int(s_dict["step"])
		illus.draw.connect(func():
			_draw_howto_illustration(illus, step_id)
		)
		row.add_child(illus)

		var tvbox := VBoxContainer.new()
		tvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvbox.alignment = BoxContainer.ALIGNMENT_CENTER
		tvbox.add_theme_constant_override("separation", 3)
		row.add_child(tvbox)

		var t_lbl := Label.new()
		t_lbl.text = str(s_dict["title"])
		t_lbl.add_theme_font_size_override("font_size", 14)
		t_lbl.add_theme_color_override("font_color", TEXT_DARK)
		tvbox.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = str(s_dict["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", TEXT_MUTED)
		tvbox.add_child(d_lbl)

	var try_btn := Button.new()
	try_btn.text = "入門（幅5）を遊んでみる"
	try_btn.custom_minimum_size = Vector2(0, 50)
	try_btn.add_theme_font_size_override("font_size", 16)
	_style_button(try_btn, ACCENT_TEAL, Color.WHITE, 16)
	try_btn.pressed.connect(func():
		sfx.play("ui_click")
		_start_free_game(2)
	)
	vbox.add_child(try_btn)

	var close_btn := Button.new()
	close_btn.text = "とじる"
	close_btn.custom_minimum_size = Vector2(0, 44)
	_style_button(close_btn, ACCENT_SOFT, TEXT_DARK, 14)
	close_btn.pressed.connect(func():
		sfx.play("ui_click")
		_close_modals()
	)
	vbox.add_child(close_btn)


func _draw_howto_illustration(c: Control, step_id: int) -> void:
	var mid: Vector2 = c.size * 0.5
	if step_id == 1:
		# Mini 7-cell flower hex with 3-axis lines crossing center
		var r: float = 12.5
		var offs: Array[Vector2] = [
			Vector2.ZERO,
			Vector2(r * 1.732, 0.0), Vector2(-r * 1.732, 0.0),
			Vector2(r * 0.866, -r * 1.5), Vector2(-r * 0.866, -r * 1.5),
			Vector2(r * 0.866, r * 1.5), Vector2(-r * 0.866, r * 1.5),
		]
		var cols: Array[Color] = [
			Color("#F7D46B"), Color("#7DC4E8"), Color("#F5A3B7"),
			Color("#8FD18E"), Color("#C3A6E8"), Color("#F5A875"), Color("#6EC9BD")
		]
		for i in range(offs.size()):
			var pts := _make_hex_pts(mid + offs[i], r - 0.6)
			c.draw_colored_polygon(pts, cols[i])
			var out := pts.duplicate()
			out.append(pts[0])
			c.draw_polyline(out, Color("#7A5D4D"), 1.3, true)
		# 3 straight axis guide lines across center
		var line_col := Color(1.0, 1.0, 1.0, 0.88)
		c.draw_line(mid - Vector2(26, 0), mid + Vector2(26, 0), line_col, 2.2, true)
		c.draw_line(mid - Vector2(13, 22), mid + Vector2(13, 22), line_col, 2.2, true)
		c.draw_line(mid - Vector2(-13, 22), mid + Vector2(-13, 22), line_col, 2.2, true)
		if tex_mole_happy != null:
			c.draw_texture_rect(tex_mole_happy, Rect2(mid - Vector2(10, 10), Vector2(20, 20)), false)
	elif step_id == 2:
		# Left: lush grass hex  ->  Right: recessed trampled grass hex
		var r: float = 18.0
		var c1 := Vector2(mid.x - 19.0, mid.y)
		var c2 := Vector2(mid.x + 19.0, mid.y)
		var p1 := _make_hex_pts(c1, r)
		var col1 := Color("#8FD18E")
		c.draw_colored_polygon(p1, col1)
		c.draw_polyline(PackedVector2Array([p1[3], p1[4], p1[5], p1[0]]), col1.lightened(0.32), 2.4, true)
		var o1 := p1.duplicate()
		o1.append(p1[0])
		c.draw_polyline(o1, Color("#7A5D4D"), 1.6, true)
		var g1 := col1.darkened(0.26)
		c.draw_line(c1 + Vector2(-3, 5), c1 + Vector2(-6, -4), g1, 2.0, true)
		c.draw_line(c1 + Vector2(0, 5), c1 + Vector2(0, -7), g1, 2.2, true)
		c.draw_line(c1 + Vector2(3, 5), c1 + Vector2(6, -4), g1, 2.0, true)

		var p2 := _make_hex_pts(c2, r)
		var col2 := col1.lerp(Color("#C9BEB2"), 0.44).darkened(0.14)
		c.draw_colored_polygon(p2, col2)
		c.draw_polyline(PackedVector2Array([p2[3], p2[4], p2[5], p2[0]]), Color(0.18, 0.12, 0.08, 0.30), 2.8, true)
		var o2 := p2.duplicate()
		o2.append(p2[0])
		c.draw_polyline(o2, Color("#7A5D4D"), 1.6, true)
		var g2 := col1.lerp(Color("#7A685A"), 0.40)
		c.draw_line(c2 + Vector2(-9, 2), c2 + Vector2(9, 2), g2, 2.0, true)
		c.draw_line(c2 + Vector2(-7, 5), c2 + Vector2(7, 5), g2, 1.8, true)
	else:
		# Left: popped mole with charge ring, Right: small buried rock
		var r: float = 20.0
		var c1 := Vector2(mid.x - 14.0, mid.y)
		var p1 := _make_hex_pts(c1, r)
		c.draw_colored_polygon(p1, Color("#F7D46B"))
		var o1 := p1.duplicate()
		o1.append(p1[0])
		c.draw_polyline(o1, Color("#7A5D4D"), 1.6, true)
		c.draw_arc(c1, 16.0, -PI * 0.5, PI * 1.1, 20, Color(1, 1, 1, 0.9), 2.5, true)
		if tex_mole_happy != null:
			c.draw_texture_rect(tex_mole_happy, Rect2(c1 - Vector2(13, 13), Vector2(26, 26)), false)

		var c2 := Vector2(mid.x + 22.0, mid.y + 12.0)
		var rp := PackedVector2Array([
			c2 + Vector2(-10, 4), c2 + Vector2(-8, -5), c2 + Vector2(-1, -9),
			c2 + Vector2(7, -6), c2 + Vector2(10, 2), c2 + Vector2(6, 7), c2 + Vector2(-6, 7)
		])
		c.draw_arc(c2 + Vector2(0, 1), 13.0, 0.0, TAU, 18, Color(0.88, 0.28, 0.26, 0.72), 2.0, true)
		c.draw_colored_polygon(rp, Color("#7A706A"))
		var ro := rp.duplicate()
		ro.append(rp[0])
		c.draw_polyline(ro, Color("#4D443F"), 1.6, true)


func _show_clear_modal(summary: Dictionary) -> void:
	var heading: String = "クリア！"
	if current_mode == GameMode.FREE:
		heading = "草原（%s）クリア！" % _hex_short(current_hex_radius)
	elif current_mode == GameMode.STAGE:
		heading = "Stage %d クリア！" % current_stage_id
	elif current_mode == GameMode.DAILY:
		heading = "デイリー (%s) クリア！" % StatsManager.get_today_display()

	var vbox: VBoxContainer = _create_modal_shell(heading, false)

	var time_lbl := Label.new()
	time_lbl.text = StatsManager.format_time(elapsed_time)
	time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_lbl.add_theme_font_size_override("font_size", 42)
	time_lbl.add_theme_color_override("font_color", ACCENT_TEAL)
	_apply_extrabold(time_lbl)
	vbox.add_child(time_lbl)

	var badge_lbl := Label.new()
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 16)
	var prev_best: float = float(summary.get("prev_best", -1.0))
	if bool(summary.get("is_new_best", false)):
		if prev_best < 0.0:
			badge_lbl.text = "★ 初クリア記録！"
		else:
			badge_lbl.text = "★ 自己ベスト更新！（-%.1f秒）" % absf(float(summary.get("diff", 0.0)))
		badge_lbl.add_theme_color_override("font_color", ACCENT_GREEN)
	else:
		badge_lbl.text = "自己ベストまで +%.1f秒（ベスト %s）" % [float(summary.get("diff", 0.0)), StatsManager.format_time(prev_best)]
		badge_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	vbox.add_child(badge_lbl)

	var detail_panel := PanelContainer.new()
	detail_panel.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 16, false))
	vbox.add_child(detail_panel)

	var d_lbl := Label.new()
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.add_theme_font_size_override("font_size", 15)
	d_lbl.add_theme_color_override("font_color", TEXT_DARK)
	if current_mode == GameMode.FREE:
		d_lbl.text = "ミス回数: %d回   ｜   直近10戦平均: %s\n総クリア数: %d回   ｜   ノーミス連続: %d回" % [
			mistakes_this_game,
			StatsManager.format_time(float(summary.get("avg_recent", -1.0))),
			int(summary.get("clears", 0)),
			int(summary.get("streak", 0))
		]
	elif current_mode == GameMode.STAGE:
		d_lbl.text = "ミス回数: %d回   ｜   進捗: %d / %d（★%d）" % [
			mistakes_this_game,
			int(summary.get("cleared_count", 0)),
			StatsManager.TOTAL_STAGES,
			int(summary.get("star_count", 0))
		]
	else:
		d_lbl.text = "ミス回数: %d回   ｜   連続クリア: %d日\nデイリー累計: %d日クリア" % [
			mistakes_this_game,
			int(summary.get("daily_streak", 1)),
			int(summary.get("total_daily", 0))
		]
	detail_panel.add_child(d_lbl)

	if current_mode == GameMode.FREE:
		var next_btn := Button.new()
		next_btn.text = "もう一問あそぶ（%s）" % _hex_short(current_hex_radius)
		next_btn.custom_minimum_size = Vector2(0, 54)
		next_btn.add_theme_font_size_override("font_size", 18)
		_style_button(next_btn, ACCENT_TEAL, Color.WHITE, 18)
		next_btn.pressed.connect(func():
			sfx.play("ui_click")
			_start_free_game(current_hex_radius)
		)
		vbox.add_child(next_btn)
	elif current_mode == GameMode.STAGE and current_stage_id < StatsManager.TOTAL_STAGES:
		var next_st_btn := Button.new()
		next_st_btn.text = "次のステージへ (Stage %d)" % (current_stage_id + 1)
		next_st_btn.custom_minimum_size = Vector2(0, 54)
		next_st_btn.add_theme_font_size_override("font_size", 18)
		_style_button(next_st_btn, ACCENT_TEAL, Color.WHITE, 18)
		next_st_btn.pressed.connect(func():
			sfx.play("ui_click")
			_start_stage_game(current_stage_id + 1)
		)
		vbox.add_child(next_st_btn)

	if current_mode == GameMode.STAGE:
		var list_btn := Button.new()
		list_btn.text = "ステージ一覧へ"
		list_btn.custom_minimum_size = Vector2(0, 46)
		_style_button(list_btn, CARD_COLOR, TEXT_DARK, 16)
		list_btn.pressed.connect(func():
			sfx.play("ui_click")
			_open_stages_screen()
		)
		vbox.add_child(list_btn)

	var home_btn := Button.new()
	home_btn.text = "タイトルへもどる"
	home_btn.custom_minimum_size = Vector2(0, 46)
	_style_button(home_btn, ACCENT_SOFT, TEXT_DARK, 16)
	home_btn.pressed.connect(func():
		sfx.play("ui_click")
		_go_to_title()
	)
	vbox.add_child(home_btn)


func _show_stats_modal() -> void:
	var vbox: VBoxContainer = _create_modal_shell("マイ記録")

	var summary_panel := PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", _make_pill_style(ACCENT_SOFT, 16, false))
	vbox.add_child(summary_panel)

	var sum_lbl := Label.new()
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sum_lbl.add_theme_font_size_override("font_size", 14)
	sum_lbl.add_theme_color_override("font_color", TEXT_DARK)
	sum_lbl.text = "ステージ: %d / %d（★%d）\nデイリー累計: %d日   ｜   連続: %d日" % [
		stats.get_stages_cleared_count(),
		StatsManager.TOTAL_STAGES,
		stats.get_stages_star_count(),
		stats.get_daily_total_clears(),
		stats.get_daily_streak()
	]
	summary_panel.add_child(sum_lbl)

	var free_head := Label.new()
	free_head.text = "フリープレイ（サイズ別ベスト）"
	free_head.add_theme_font_size_override("font_size", 13)
	free_head.add_theme_color_override("font_color", TEXT_MUTED)
	vbox.add_child(free_head)

	for rad: int in AVAILABLE_HEX_RADII:
		var st: Dictionary = stats.get_hex_stats(rad)
		var avg: float = stats.get_hex_average_recent(rad)
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 14, false))
		vbox.add_child(row_panel)

		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", TEXT_DARK)
		lbl.text = "%s   最速: %s  /  平均: %s  /  %d勝" % [
			_hex_short(rad),
			StatsManager.format_time(float(st.get("best_time", -1.0))),
			StatsManager.format_time(avg),
			int(st.get("clears", 0))
		]
		row_panel.add_child(lbl)

	var close_btn := Button.new()
	close_btn.text = "とじる"
	close_btn.custom_minimum_size = Vector2(0, 46)
	_style_button(close_btn, ACCENT_TEAL, Color.WHITE, 16)
	close_btn.pressed.connect(func():
		sfx.play("ui_click")
		_close_modals()
	)
	vbox.add_child(close_btn)


func _show_settings_modal() -> void:
	var vbox: VBoxContainer = _create_modal_shell("設定")

	var ax_btn := Button.new()
	ax_btn.custom_minimum_size = Vector2(0, 50)
	var update_ax := func():
		ax_btn.text = "オート草ふみ（自動マーク）: %s" % ("ON" if hex_board_view.auto_x_enabled else "OFF")
		_style_button(ax_btn, ACCENT_GREEN if hex_board_view.auto_x_enabled else CARD_COLOR, Color.WHITE if hex_board_view.auto_x_enabled else TEXT_DARK, 16)
	update_ax.call()
	ax_btn.pressed.connect(func():
		sfx.play("ui_click")
		_on_toggle_auto_x()
		update_ax.call()
	)
	vbox.add_child(ax_btn)

	var sfx_btn := Button.new()
	sfx_btn.custom_minimum_size = Vector2(0, 50)
	var update_sfx := func():
		sfx_btn.text = "効果音（SE）: %s" % ("ON" if sfx.enabled else "OFF")
		_style_button(sfx_btn, ACCENT_GREEN if sfx.enabled else CARD_COLOR, Color.WHITE if sfx.enabled else TEXT_DARK, 16)
	update_sfx.call()
	sfx_btn.pressed.connect(func():
		sfx.enabled = not sfx.enabled
		stats.set_setting("sfx", sfx.enabled)
		if sfx.enabled:
			sfx.play("ui_click")
		update_sfx.call()
	)
	vbox.add_child(sfx_btn)

	var hap_btn := Button.new()
	hap_btn.custom_minimum_size = Vector2(0, 50)
	var update_hap := func():
		hap_btn.text = "バイブレーション: %s" % ("ON" if hex_board_view.haptics_enabled else "OFF")
		_style_button(hap_btn, ACCENT_GREEN if hex_board_view.haptics_enabled else CARD_COLOR, Color.WHITE if hex_board_view.haptics_enabled else TEXT_DARK, 16)
	update_hap.call()
	hap_btn.pressed.connect(func():
		sfx.play("ui_click")
		hex_board_view.haptics_enabled = not hex_board_view.haptics_enabled
		stats.set_setting("haptics", hex_board_view.haptics_enabled)
		if hex_board_view.haptics_enabled:
			HapticsHelper.vibrate(28, 180)
		update_hap.call()
	)
	vbox.add_child(hap_btn)

	var howto_link := Button.new()
	howto_link.text = "あそびかたを見る"
	howto_link.custom_minimum_size = Vector2(0, 46)
	_style_button(howto_link, ACCENT_SOFT, TEXT_DARK, 16)
	howto_link.pressed.connect(func():
		sfx.play("ui_click")
		_show_howto_modal()
	)
	vbox.add_child(howto_link)

	var close_btn := Button.new()
	close_btn.text = "とじる"
	close_btn.custom_minimum_size = Vector2(0, 46)
	_style_button(close_btn, ACCENT_TEAL, Color.WHITE, 16)
	close_btn.pressed.connect(func():
		sfx.play("ui_click")
		_close_modals()
	)
	vbox.add_child(close_btn)
