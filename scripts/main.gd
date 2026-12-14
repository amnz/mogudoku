class_name Main
extends Control

const BG_COLOR: Color = Color("#FAF5EE")
const CARD_COLOR: Color = Color("#FFFFFF")
const TEXT_DARK: Color = Color("#4A352B")
const TEXT_MUTED: Color = Color("#8F786C")
const ACCENT_BROWN: Color = Color("#8C5E46")
const ACCENT_TEAL: Color = Color("#5A9E8F")
const ACCENT_GREEN: Color = Color("#62B078")
const ACCENT_ORANGE: Color = Color("#E5935A")
const ACCENT_RED: Color = Color("#E55353")
const ACCENT_SOFT: Color = Color("#F0E6DA")
const MOLE_QUOTES: Array[String] = ["3方向の直線に1匹ずつ\nモグラがかくれているよ！", "盤面の上の回転ボタンで\n傾けると列が見やすいよ！", "草をなぞると一気に\nふみつぶせて気持ちいいよ！", "ここだ！ってマスを長押しで\nぼくを引っこ抜いてね！", "ハニカム草原はぽかぽかで\nおひるね日和だなぁ〜"]

var stats: StatsManager = null
var sfx: SoundManager = null
var current_screen: Screen.Type = Screen.SPLASH
var current_mode: GameMode.Type = GameMode.FREE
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
var hints_used_this_game: int = 0
var tutorial_step: int = 0
var autosave_elapsed_accum: float = 0.0
var has_session_for_current_board: bool = false
var is_generating: bool = false
var gen_task_id: int = -1
var gen_result: Dictionary = {}
var title_anim_time: float = 0.0
var title_mole_jump_y: float = 0.0
var title_mole_quote_idx: int = -1
var splash_elapsed: float = 0.0
var splash_done: bool = false
var checked_first_howto: bool = false
var font_bold: Font = null
var font_extrabold: Font = null
var tex_mole_happy: Texture2D = null
var tex_mole_panic: Texture2D = null
var tex_mole_sil: Texture2D = null
var tex_home_bg: Texture2D = null
var tex_title_logo: Texture2D = null
var splash_view: Control = null
var splash_content: VBoxContainer = null
var splash_mole_rect: TextureRect = null
var splash_hint_lbl: Label = null
var title_view: Control = null
var stages_view: Control = null
var daily_calendar_view: Control = null
var medals_view: Control = null
var medal_collection: MedalCollectionView = null
var game_view: Control = null
var loading_overlay: ColorRect = null
var modal_layer: Control = null
var medal_award_popup: ColorRect = null
var title_home_bg: Control = null
var title_mole_anchor: Control = null
var title_bubble_anchor: VBoxContainer = null
var title_mole_rect: TextureRect = null
var title_mole_base_y: float = 0.0
var title_speech_lbl: Label = null
var title_stage_pill_lbl: Label = null
var title_streak_pill_lbl: Label = null
var resume_banner_wrap: MarginContainer = null
var resume_banner_btn: Button = null
var resume_meta_lbl: Label = null
var hex_cluster_picker: HexClusterPicker = null
var stages_progress_lbl: Label = null
var stages_scroll: ScrollContainer = null
var hex_stage_map: HexStageMap = null
var stage_tier_btns: Array[Button] = []
var stage_active_biome: int = -1
var stages_scroll_tween: Tween = null
var cal_view_year: int = 2026
var cal_view_month: int = 12
var cal_selected_day: int = 1
var cal_celebrate_mode: bool = false
var cal_celebrate_summary: Dictionary = {}
var cal_streak_panel: PanelContainer = null
var cal_streak_lbl: Label = null
var cal_month_title_lbl: Label = null
var cal_month_count_lbl: Label = null
var cal_prog_fill_ctrl: Control = null
var cal_prog_ratio: float = 0.0
var cal_milestone_lbls: Array[Label] = []
var cal_nav_month_lbl: Label = null
var cal_next_month_btn: Button = null
var hex_calendar_view: HexCalendarView = null
var cal_detail_card: PanelContainer = null
var cal_detail_date_lbl: Label = null
var cal_detail_tag_panel: PanelContainer = null
var cal_detail_tag_lbl: Label = null
var cal_detail_left_lbl: Label = null
var cal_detail_right_lbl: Label = null
var cal_detail_medal_lbl: Label = null
var cal_detail_home_btn: Button = null
var cal_detail_share_btn: Button = null
var cal_detail_play_btn: Button = null
var cal_share_feedback_seq: int = 0
var hex_board_view: HexBoardView = null
var hex_tilt_btns: Array[Button] = []
var hex_tilt_icons: Array[Control] = []
var memo_btn: Button = null
var memo_icon: Control = null
var hint_btn: Button = null
var hint_icon: Control = null
var rule_hint_bar: PanelContainer = null
var rule_hint_lbl: Label = null
var board_card: PanelContainer = null
var op_hint_lbl: Label = null
var mode_btn: Button = null
var mode_btn_lbl: Label = null
var timer_label: Label = null
var mistake_badge: PanelContainer = null
var mistake_icon: Control = null
var mistake_label: Label = null
var undo_btn: Button = null
var undo_icon: Control = null
var undo_lbl: Label = null
var clear_x_btn: Button = null
var clear_x_icon: Control = null
var clear_x_lbl: Label = null
var auto_x_btn: Button = null
var auto_x_icon: Control = null
var auto_x_lbl: Label = null
var new_board_btn: Button = null
var new_board_icon: Control = null
var new_board_lbl: Label = null
var indicator_hbox: HBoxContainer = null


func _ready() -> void:
	self.stats = StatsManager.new()
	self.stats.load_data()
	self.current_hex_radius = int(self.stats.get_setting("last_hex_radius", 3))
	if not StatsManager.FREE_RADII.has(self.current_hex_radius):
		self.current_hex_radius = 3
	self.sfx = SoundManager.new()
	self.sfx.enabled = bool(self.stats.get_setting("sfx", true))
	self.sfx.bgm_enabled = bool(self.stats.get_setting("bgm", true))
	self.add_child(self.sfx)
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-Bold.ttf"):
		self.font_bold = load("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
	if ResourceLoader.exists("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf"):
		self.font_extrabold = load("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf")
	self.tex_mole_happy = load("res://assets/mole_happy.png")
	self.tex_mole_panic = load("res://assets/mole_panic.png")
	self.tex_mole_sil = load("res://assets/mole_silhouette.png")
	if ResourceLoader.exists("res://assets/home_bg_meadow.jpg"):
		self.tex_home_bg = load("res://assets/home_bg_meadow.jpg")
	if ResourceLoader.exists("res://assets/title_logo.png"):
		self.tex_title_logo = load("res://assets/title_logo.png")
	self._apply_cozy_theme()
	self._build_root_ui()
	self._refresh_title_ui()
	self._switch_screen(Screen.SPLASH, false)
	self._play_splash_intro()


func _process(delta: float) -> void:
	if self.current_screen == Screen.SPLASH and not self.splash_done:
		self.splash_elapsed += delta
		if self.splash_mole_rect != null:
			self.splash_mole_rect.position.y = 26.0 + sin(self.splash_elapsed * 4.2) * 5.0
		if self.splash_hint_lbl != null:
			self.splash_hint_lbl.modulate.a = 0.55 + 0.30 * (0.5 + 0.5 * sin(self.splash_elapsed * 4.0))
		if self.splash_elapsed >= 1.45:
			self._finish_splash()
	if self.current_screen == Screen.TITLE and self.title_mole_rect != null:
		self.title_anim_time += delta
		var bob: float = sin(self.title_anim_time * 3.1) * 4.5
		self.title_mole_rect.position.y = self.title_mole_base_y + bob + self.title_mole_jump_y
	if self.current_screen == Screen.STAGES and self.stages_scroll != null and self.hex_stage_map != null:
		var active_b: int = self.hex_stage_map.get_active_biome_for_scroll(float(self.stages_scroll.scroll_vertical))
		if active_b != self.stage_active_biome:
			self._refresh_stage_tier_tabs(active_b)
	if self.current_screen == Screen.GAME and self.timer_running and not self.is_generating:
		self.elapsed_time += delta
		self.timer_label.text = StatsManager.format_time(self.elapsed_time)
		self.autosave_elapsed_accum += delta
		if self.autosave_elapsed_accum >= 5.0:
			self.autosave_elapsed_accum = 0.0
			self._autosave_current_game()
	if self.is_generating and self.gen_task_id != -1:
		if WorkerThreadPool.is_task_completed(self.gen_task_id):
			WorkerThreadPool.wait_for_task_completion(self.gen_task_id)
			self.gen_task_id = -1
			self.is_generating = false
			self.loading_overlay.visible = false
			self._on_board_generated(self.gen_result)


func _input(event: InputEvent) -> void:
	if self.sfx == null:
		return
	var is_gesture: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		is_gesture = mb.pressed
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		is_gesture = st.pressed
	elif event is InputEventKey:
		var ke: InputEventKey = event
		is_gesture = ke.pressed and not ke.echo
	if is_gesture:
		self.sfx.ensure_bgm_playing()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		self.timer_running = false
		self._autosave_current_game()
		if self.sfx != null:
			self.sfx.set_bgm_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if self.sfx != null:
			self.sfx.set_bgm_paused(false)
		if self.current_screen == Screen.GAME and self.hex_board_view != null and not self.hex_board_view.is_solved and not self.is_generating and self.modal_layer.get_child_count() == 0:
			self.timer_running = true
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if self.medal_award_popup != null:
			self._close_medal_award_popup()
		elif self.modal_layer.get_child_count() > 0:
			self._close_modals()
		elif self.current_screen == Screen.SPLASH:
			self._finish_splash()
		elif self.current_screen == Screen.GAME:
			if self.current_mode == GameMode.STAGE:
				self._open_stages_screen()
			elif self.current_mode == GameMode.DAILY and self.daily_launched_from_calendar:
				self._open_daily_calendar(false)
			else:
				self._go_to_title()
		elif self.current_screen == Screen.STAGES or self.current_screen == Screen.DAILY_CALENDAR or self.current_screen == Screen.MEDALS:
			self._go_to_title()


func _apply_cozy_theme() -> void:
	var t: Theme = Theme.new()
	if self.font_bold != null:
		t.default_font = self.font_bold
	else:
		var sys_font: SystemFont = SystemFont.new()
		sys_font.font_names = PackedStringArray(["Hiragino Maru Gothic ProN", "Hiragino Sans", "Noto Sans CJK JP", "Noto Sans JP", "Yu Gothic UI", "Meiryo", "Roboto", "sans-serif"])
		t.default_font = sys_font
	t.default_font_size = 18
	self.theme = t


func _apply_extrabold(ctrl: Control) -> void:
	if self.font_extrabold != null:
		ctrl.add_theme_font_override("font", self.font_extrabold)


func _make_pill_style(bg: Color, radius: int = 18, shadow: bool = true, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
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
	btn.add_theme_stylebox_override("normal", self._make_pill_style(bg, radius, true, border_col, border_w))
	btn.add_theme_stylebox_override("hover", self._make_pill_style(bg.lightened(0.04), radius, true, border_col, border_w))
	btn.add_theme_stylebox_override("pressed", self._make_pill_style(bg.darkened(0.06), radius, false, border_col, border_w))
	btn.add_theme_stylebox_override("disabled", self._make_pill_style(bg.lerp(BG_COLOR, 0.5), radius, false))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED.lerp(BG_COLOR, 0.4))


func _build_root_ui() -> void:
	var bg: Control = Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(func(): self._draw_bg_honeycomb(bg))
	self.add_child(bg)
	self._build_splash_view()
	self._build_title_view()
	self._build_stages_view()
	self._build_daily_calendar_view()
	self._build_medals_view()
	self._build_game_view()
	self.loading_overlay = ColorRect.new()
	self.loading_overlay.color = Color(0.98, 0.96, 0.93, 0.86)
	self.loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.loading_overlay.visible = false
	self.add_child(self.loading_overlay)
	var load_lbl: Label = Label.new()
	load_lbl.text = "ハニカム草原をほっています..."
	load_lbl.set_anchors_preset(Control.PRESET_CENTER)
	load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	load_lbl.add_theme_font_size_override("font_size", 19)
	load_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(load_lbl)
	self.loading_overlay.add_child(load_lbl)
	self.modal_layer = Control.new()
	self.modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.add_child(self.modal_layer)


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
	var r: float = 34.0
	var dx: float = r * 1.7320508
	var dy: float = r * 1.5
	var line_col: Color = Color(0.76, 0.68, 0.59, 0.16)
	var accent_cols: Array[Color] = [Color("#8FD18E", 0.12), Color("#F7D46B", 0.12), Color("#7DC4E8", 0.11), Color("#F5A3B7", 0.11)]
	var rows: int = int(ceilf(c.size.y / dy)) + 2
	var cols: int = int(ceilf(c.size.x / dx)) + 2
	for row in range(-1, rows):
		for col in range(-1, cols):
			var cx: float = float(col) * dx + (dx * 0.5 if row % 2 != 0 else 0.0)
			var cy: float = float(row) * dy
			var center: Vector2 = Vector2(cx, cy)
			var pts: PackedVector2Array = PackedVector2Array()
			pts.resize(7)
			for k in range(0, 6):
				var ang: float = deg_to_rad(60.0 * float(k) - 30.0)
				pts[k] = center + Vector2(cos(ang) * r, sin(ang) * r)
			pts[6] = pts[0]
			var h_hash: int = absi(row * 31 + col * 17)
			var near_edge: bool = row <= 1 or row >= rows - 3 or col <= 0 or col >= cols - 2
			if near_edge and h_hash % 5 == 0:
				c.draw_colored_polygon(pts.slice(0, 6), accent_cols[h_hash % accent_cols.size()])
			c.draw_polyline(pts, line_col, 1.2, true)


func _build_splash_view() -> void:
	self.splash_view = Control.new()
	self.splash_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.splash_view.mouse_filter = Control.MOUSE_FILTER_STOP
	self.splash_view.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev
			if mb.pressed:
				self._finish_splash())
	self.add_child(self.splash_view)
	var bg_ctrl: Control = Control.new()
	bg_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_ctrl.draw.connect(func() -> void:
		self._draw_cover_texture(bg_ctrl, self.tex_home_bg, 0.0, 0.5)
		bg_ctrl.draw_rect(Rect2(Vector2.ZERO, bg_ctrl.size), Color(1.0, 0.99, 0.96, 0.24))
		var glow_c: Vector2 = Vector2(bg_ctrl.size.x * 0.5, bg_ctrl.size.y * 0.44)
		for k in range(0, 5):
			var gr: float = bg_ctrl.size.x * (0.28 + float(k) * 0.12)
			bg_ctrl.draw_circle(glow_c, gr, Color(1.0, 0.99, 0.95, 0.045)))
	self.splash_view.add_child(bg_ctrl)
	var center_margin: MarginContainer = MarginContainer.new()
	center_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_margin.add_theme_constant_override("margin_bottom", 76)
	center_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.splash_view.add_child(center_margin)
	var center_wrap: CenterContainer = CenterContainer.new()
	center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_margin.add_child(center_wrap)
	self.splash_content = VBoxContainer.new()
	self.splash_content.alignment = BoxContainer.ALIGNMENT_CENTER
	self.splash_content.add_theme_constant_override("separation", 12)
	self.splash_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_wrap.add_child(self.splash_content)
	var emb_center: CenterContainer = CenterContainer.new()
	emb_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.splash_content.add_child(emb_center)
	var emb_box: Control = Control.new()
	emb_box.custom_minimum_size = Vector2(212, 212)
	emb_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emb_box.draw.connect(func(): self._draw_splash_emblem(emb_box))
	emb_center.add_child(emb_box)
	self.splash_mole_rect = TextureRect.new()
	self.splash_mole_rect.texture = self.tex_mole_happy
	self.splash_mole_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	self.splash_mole_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	self.splash_mole_rect.size = Vector2(154, 154)
	self.splash_mole_rect.position = Vector2(29.0, 26.0)
	self.splash_mole_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emb_box.add_child(self.splash_mole_rect)
	var logo_center: CenterContainer = CenterContainer.new()
	logo_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.splash_content.add_child(logo_center)
	if self.tex_title_logo != null:
		var logo_rect: TextureRect = TextureRect.new()
		logo_rect.texture = self.tex_title_logo
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_rect.custom_minimum_size = Vector2(404, 162)
		logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_center.add_child(logo_rect)
	else:
		var fallback_lbl: Label = Label.new()
		fallback_lbl.text = "モグドク"
		fallback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback_lbl.add_theme_font_size_override("font_size", 52)
		fallback_lbl.add_theme_color_override("font_color", TEXT_DARK)
		self._apply_extrabold(fallback_lbl)
		logo_center.add_child(fallback_lbl)
	var sub_center: CenterContainer = CenterContainer.new()
	sub_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.splash_content.add_child(sub_center)
	var sub_pill: PanelContainer = PanelContainer.new()
	var sub_sb: StyleBoxFlat = self._make_pill_style(Color(1.0, 0.99, 0.96, 0.94), 999, true, Color("#E8DAC5"), 2)
	sub_sb.content_margin_left = 20
	sub_sb.content_margin_right = 20
	sub_sb.content_margin_top = 7
	sub_sb.content_margin_bottom = 7
	sub_pill.add_theme_stylebox_override("panel", sub_sb)
	sub_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_center.add_child(sub_pill)
	var sub_lbl: Label = Label.new()
	sub_lbl.text = "ハニカム草原のもぐらパズル"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 16)
	sub_lbl.add_theme_color_override("font_color", Color("#5C3A28"))
	self._apply_extrabold(sub_lbl)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_pill.add_child(sub_lbl)
	self.splash_hint_lbl = Label.new()
	self.splash_hint_lbl.text = "タップでスキップ"
	self.splash_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	self.splash_hint_lbl.offset_top = -68
	self.splash_hint_lbl.offset_bottom = -34
	self.splash_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	self.splash_hint_lbl.add_theme_font_size_override("font_size", 14)
	self.splash_hint_lbl.add_theme_color_override("font_color", Color("#5C3A28"))
	self._apply_extrabold(self.splash_hint_lbl)
	self.splash_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.splash_view.add_child(self.splash_hint_lbl)


func _draw_splash_emblem(c: Control) -> void:
	var center: Vector2 = c.size * 0.5
	var r: float = 92.0
	var lip_pts: PackedVector2Array = _make_hex_pts(center + Vector2(0.0, 7.0), r)
	c.draw_colored_polygon(lip_pts, Color("#71B870"))
	var pts: PackedVector2Array = _make_hex_pts(center, r)
	c.draw_colored_polygon(pts, Color("#8FD18E"))
	var out_w: PackedVector2Array = pts.duplicate()
	out_w.append(pts[0])
	c.draw_polyline(out_w, Color.WHITE, 6.5, true)
	for pt: Vector2 in pts:
		c.draw_circle(pt, 3.2, Color.WHITE)
	var in_pts: PackedVector2Array = _make_hex_pts(center, r - 8.0)
	var in_out: PackedVector2Array = in_pts.duplicate()
	in_out.append(in_pts[0])
	c.draw_polyline(in_out, Color("#6B4C3B"), 3.0, true)
	var oval: PackedVector2Array = PackedVector2Array()
	for i in range(0, 28):
		var a: float = TAU * float(i) / 28.0
		oval.append(center + Vector2(cos(a) * 48.0, sin(a) * 54.0 - 2.0))
	c.draw_colored_polygon(oval, Color("#FFFDF9"))


func _play_splash_intro() -> void:
	if self.splash_content == null:
		return
	self.splash_content.pivot_offset = Vector2(202, 190)
	self.splash_content.scale = Vector2(0.86, 0.86)
	self.splash_content.modulate.a = 0.0
	var tw: Tween = self.create_tween().set_parallel(true)
	tw.tween_property(self.splash_content, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self.splash_content, "modulate:a", 1.0, 0.34).set_ease(Tween.EASE_OUT)


func _finish_splash() -> void:
	if self.splash_done:
		return
	self.splash_done = true
	self._refresh_title_ui()
	var will_auto_tutorial: bool = false
	if not self.checked_first_howto:
		self.checked_first_howto = true
		if not bool(self.stats.get_setting("seen_howto", false)) and not self.stats.has_any_hex_clear() and not self.stats.has_saved_session():
			self.stats.set_setting("seen_howto", true)
			will_auto_tutorial = true
	self._switch_screen(Screen.TITLE, not will_auto_tutorial, not will_auto_tutorial)
	if will_auto_tutorial:
		self.call_deferred("_start_tutorial_game")


func _build_title_view() -> void:
	self.title_view = Control.new()
	self.title_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.add_child(self.title_view)
	self.title_home_bg = Control.new()
	self.title_home_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.title_home_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.title_home_bg.draw.connect(func(): self._draw_home_meadow_bg(self.title_home_bg))
	self.title_view.add_child(self.title_home_bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 42)
	margin.add_theme_constant_override("margin_bottom", 86)
	self.title_view.add_child(margin)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)
	var top_pad: MarginContainer = MarginContainer.new()
	top_pad.add_theme_constant_override("margin_left", 10)
	top_pad.add_theme_constant_override("margin_right", 10)
	vbox.add_child(top_pad)
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	top_pad.add_child(top_bar)
	var stage_pill_btn: Button = self._make_top_stat_pill("star", Color("#F5B82E"), "0 / 30", func() -> void:
		self.sfx.play("ui_click")
		self._open_stages_screen())
	var stage_pill_lbl: Label = stage_pill_btn.get_meta("val_label")
	self.title_stage_pill_lbl = stage_pill_lbl
	top_bar.add_child(stage_pill_btn)
	var streak_pill_btn: Button = self._make_top_stat_pill("flame", Color("#E57E48"), "デイリー", func() -> void:
		self.sfx.play("ui_click")
		self._open_daily_calendar(false))
	var streak_pill_lbl: Label = streak_pill_btn.get_meta("val_label")
	self.title_streak_pill_lbl = streak_pill_lbl
	top_bar.add_child(streak_pill_btn)
	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(top_spacer)
	var help_circle: Button = self._make_top_circle_btn("help", func() -> void:
		self.sfx.play("ui_click")
		self._show_howto_modal())
	top_bar.add_child(help_circle)
	var gear_circle: Button = self._make_top_circle_btn("settings", func() -> void:
		self.sfx.play("ui_click")
		self._show_settings_modal())
	top_bar.add_child(gear_circle)
	self.resume_banner_wrap = MarginContainer.new()
	self.resume_banner_wrap.add_theme_constant_override("margin_left", 10)
	self.resume_banner_wrap.add_theme_constant_override("margin_right", 10)
	self.resume_banner_wrap.add_theme_constant_override("margin_top", 4)
	self.resume_banner_wrap.visible = false
	vbox.add_child(self.resume_banner_wrap)
	self.resume_banner_btn = Button.new()
	self.resume_banner_btn.text = ""
	self.resume_banner_btn.custom_minimum_size = Vector2(0, 48)
	self.resume_banner_btn.focus_mode = Control.FOCUS_NONE
	self._style_button(self.resume_banner_btn, ACCENT_TEAL, Color.WHITE, 20, ACCENT_TEAL.darkened(0.18), 2)
	self.resume_banner_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._resume_saved_session())
	self.resume_banner_wrap.add_child(self.resume_banner_btn)
	var res_pad: MarginContainer = MarginContainer.new()
	res_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	res_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_pad.add_theme_constant_override("margin_left", 14)
	res_pad.add_theme_constant_override("margin_right", 14)
	self.resume_banner_btn.add_child(res_pad)
	var res_hbox: HBoxContainer = HBoxContainer.new()
	res_hbox.add_theme_constant_override("separation", 8)
	res_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_pad.add_child(res_hbox)
	var res_icon_wrap: CenterContainer = CenterContainer.new()
	res_icon_wrap.custom_minimum_size = Vector2(22, 22)
	res_icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_hbox.add_child(res_icon_wrap)
	var res_icon: Control = Control.new()
	res_icon.custom_minimum_size = Vector2(18, 18)
	res_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_icon.draw.connect(func() -> void:
		UiIcons.draw_icon(res_icon, "play", Color.WHITE))
	res_icon_wrap.add_child(res_icon)
	var res_title: Label = Label.new()
	res_title.text = "つづきから"
	res_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	res_title.add_theme_font_size_override("font_size", 15)
	res_title.add_theme_color_override("font_color", Color.WHITE)
	res_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self._apply_extrabold(res_title)
	res_hbox.add_child(res_title)
	var res_spacer: Control = Control.new()
	res_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_hbox.add_child(res_spacer)
	self.resume_meta_lbl = Label.new()
	self.resume_meta_lbl.text = ""
	self.resume_meta_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	self.resume_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	self.resume_meta_lbl.add_theme_font_size_override("font_size", 13)
	self.resume_meta_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.92))
	self.resume_meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_hbox.add_child(self.resume_meta_lbl)
	var stage_layer: Control = Control.new()
	stage_layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	vbox.add_child(stage_layer)
	self.hex_cluster_picker = HexClusterPicker.new()
	self.hex_cluster_picker.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.hex_cluster_picker.last_radius = self.current_hex_radius
	self.hex_cluster_picker.daily_selected.connect(func() -> void:
		self.sfx.play("ui_click")
		if self.stats.is_today_daily_cleared():
			self._open_daily_calendar(false)
		else:
			self._start_daily_game())
	self.hex_cluster_picker.stage_selected.connect(func() -> void:
		self.sfx.play("ui_click")
		self._open_stages_screen())
	self.hex_cluster_picker.size_selected.connect(func(rad: int) -> void:
		self.sfx.play("ui_click")
		self._start_free_game(rad))
	self.hex_cluster_picker.item_rect_changed.connect(func() -> void:
		self._sync_title_diorama_positions())
	stage_layer.add_child(self.hex_cluster_picker)
	self.title_bubble_anchor = VBoxContainer.new()
	self.title_bubble_anchor.alignment = BoxContainer.ALIGNMENT_END
	self.title_bubble_anchor.add_theme_constant_override("separation", 0)
	self.title_bubble_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_layer.add_child(self.title_bubble_anchor)
	var bubble_panel: PanelContainer = PanelContainer.new()
	var bubble_sb: StyleBoxFlat = self._make_pill_style(Color.WHITE, 18, true, Color("#5C3A28"), 3)
	bubble_sb.content_margin_left = 12
	bubble_sb.content_margin_right = 12
	bubble_sb.content_margin_top = 7
	bubble_sb.content_margin_bottom = 7
	bubble_panel.add_theme_stylebox_override("panel", bubble_sb)
	bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.title_bubble_anchor.add_child(bubble_panel)
	self.title_speech_lbl = Label.new()
	self.title_speech_lbl.text = "きょうのデイリー\nいっしょに掘ろうよ！"
	self.title_speech_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	self.title_speech_lbl.add_theme_font_size_override("font_size", 12)
	self.title_speech_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(self.title_speech_lbl)
	self.title_speech_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_panel.add_child(self.title_speech_lbl)
	var tail_ctrl: Control = Control.new()
	tail_ctrl.custom_minimum_size = Vector2(28, 12)
	tail_ctrl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tail_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tail_ctrl.draw.connect(func() -> void:
		var pts: PackedVector2Array = PackedVector2Array([Vector2(5.0, -3.0), Vector2(23.0, -3.0), Vector2(14.0, 10.0)])
		tail_ctrl.draw_colored_polygon(pts, Color.WHITE)
		tail_ctrl.draw_line(Vector2(5.0, -1.0), Vector2(14.0, 10.0), Color("#5C3A28"), 3.0, true)
		tail_ctrl.draw_line(Vector2(23.0, -1.0), Vector2(14.0, 10.0), Color("#5C3A28"), 3.0, true))
	self.title_bubble_anchor.add_child(tail_ctrl)
	self.title_mole_anchor = Control.new()
	self.title_mole_anchor.mouse_filter = Control.MOUSE_FILTER_STOP
	self.title_mole_anchor.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				self._on_title_mole_tapped())
	stage_layer.add_child(self.title_mole_anchor)
	self.title_mole_base_y = 0.0
	self.title_mole_rect = TextureRect.new()
	self.title_mole_rect.texture = self.tex_mole_happy
	self.title_mole_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	self.title_mole_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	self.title_mole_rect.size = Vector2(110, 110)
	self.title_mole_rect.position = Vector2(0.0, 0.0)
	self.title_mole_rect.pivot_offset = Vector2(55.0, 92.0)
	self.title_mole_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.title_mole_anchor.add_child(self.title_mole_rect)
	self.title_view.add_child(self._build_bottom_nav_bar("home"))


func _sync_title_diorama_positions() -> void:
	if self.hex_cluster_picker == null or self.hex_cluster_picker.size.x <= 0.0 or self.hex_cluster_picker.size.y <= 0.0:
		return
	var m: Dictionary = self.hex_cluster_picker.get_layout_metrics()
	var s: float = float(m["s"])
	var mc: Vector2 = m["mole_center"]
	var mole_px: float = 72.0 * s
	if self.title_mole_anchor != null and self.title_mole_rect != null:
		self.title_mole_anchor.position = Vector2(mc.x - mole_px * 0.5, mc.y - mole_px * 0.5)
		self.title_mole_anchor.size = Vector2(mole_px, mole_px)
		self.title_mole_base_y = 0.0
		self.title_mole_rect.size = Vector2(mole_px, mole_px)
		self.title_mole_rect.position = Vector2(0.0, self.title_mole_base_y + self.title_mole_jump_y)
		self.title_mole_rect.pivot_offset = Vector2(mole_px * 0.5, mole_px * 0.85)
	if self.title_bubble_anchor != null:
		self.title_bubble_anchor.reset_size()
		var bsz: Vector2 = self.title_bubble_anchor.get_combined_minimum_size()
		var max_x: float = maxf(4.0, self.hex_cluster_picker.size.x - bsz.x - 6.0)
		var bx: float = clampf(mc.x - bsz.x * 0.5, 4.0, max_x)
		var by: float = mc.y - mole_px * 0.5 - bsz.y - 4.0 * s
		self.title_bubble_anchor.position = Vector2(bx, by)
		self.title_bubble_anchor.size = bsz
	if self.title_home_bg != null:
		self.title_home_bg.queue_redraw()


func _draw_home_meadow_bg(c: Control) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	if w <= 0.0 or h <= 0.0:
		return
	var mid_y: float = h * 0.48
	var top_pts: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, mid_y), Vector2(0, mid_y)])
	c.draw_polygon(top_pts, PackedColorArray([Color("#AEE6F9"), Color("#AEE6F9"), Color("#C3E799"), Color("#C3E799")]))
	var bot_pts: PackedVector2Array = PackedVector2Array([Vector2(0, mid_y), Vector2(w, mid_y), Vector2(w, h), Vector2(0, h)])
	c.draw_polygon(bot_pts, PackedColorArray([Color("#C3E799"), Color("#C3E799"), Color("#97CD68"), Color("#97CD68")]))
	if self.tex_home_bg == null:
		return
	var ts: Vector2 = self.tex_home_bg.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return
	var draw_w: float = w * 1.10
	var draw_h: float = draw_w * (ts.y / ts.x)
	var dx: float = (w - draw_w) * 0.5
	var horizon_y: float = h * 0.36
	if self.hex_cluster_picker != null and self.hex_cluster_picker.size.y > 0.0:
		var m: Dictionary = self.hex_cluster_picker.get_layout_metrics()
		horizon_y = self.hex_cluster_picker.global_position.y - c.global_position.y + float(m["house_horizon_y"])
	var dy: float = horizon_y - draw_h * 0.515
	dy = minf(dy, 0.0)
	c.draw_texture_rect(self.tex_home_bg, Rect2(dx, dy, draw_w, draw_h), false)
	var img_bot: float = dy + draw_h
	if img_bot < h:
		var fade_top: float = maxf(0.0, img_bot - 120.0)
		var f_pts: PackedVector2Array = PackedVector2Array([Vector2(0, fade_top), Vector2(w, fade_top), Vector2(w, img_bot + 2.0), Vector2(0, img_bot + 2.0)])
		var meadow_col: Color = Color("#A3D372")
		var meadow_clear: Color = Color(meadow_col.r, meadow_col.g, meadow_col.b, 0.0)
		c.draw_polygon(f_pts, PackedColorArray([meadow_clear, meadow_clear, meadow_col, meadow_col]))
		var ext_pts: PackedVector2Array = PackedVector2Array([Vector2(0, img_bot), Vector2(w, img_bot), Vector2(w, h), Vector2(0, h)])
		c.draw_polygon(ext_pts, PackedColorArray([meadow_col, meadow_col, Color("#96CB67"), Color("#96CB67")]))


func _make_top_stat_pill(icon_name: String, icon_col: Color, initial_text: String, on_pressed: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(106, 42)
	var sb_n: StyleBoxFlat = self._make_pill_style(Color(1.0, 1.0, 1.0, 0.95), 999, true, Color("#E9DEC9"), 2)
	sb_n.content_margin_left = 10
	sb_n.content_margin_right = 14
	sb_n.content_margin_top = 5
	sb_n.content_margin_bottom = 5
	var sb_p: StyleBoxFlat = self._make_pill_style(Color("#F4EDE2"), 999, false, Color("#E9DEC9"), 2)
	sb_p.content_margin_left = 10
	sb_p.content_margin_right = 14
	sb_p.content_margin_top = 5
	sb_p.content_margin_bottom = 5
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_n)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(on_pressed)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hbox)
	hbox.add_child(self._make_icon_ctrl(icon_name, icon_col, Vector2(18, 18)))
	var lbl: Label = Label.new()
	lbl.text = initial_text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(lbl)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(lbl)
	btn.set_meta("val_label", lbl)
	return btn


func _make_top_circle_btn(icon_name: String, on_pressed: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(44, 44)
	self._style_button(btn, Color(1.0, 1.0, 1.0, 0.96), TEXT_DARK, 22, Color("#E9DEC9"), 2)
	btn.pressed.connect(on_pressed)
	self._attach_centered_icon(btn, icon_name, func() -> Color: return Color("#5A4236"), Vector2(21, 21))
	return btn


func _build_bottom_nav_bar(active_tab: String) -> Control:
	var nav_panel: PanelContainer = PanelContainer.new()
	nav_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav_panel.offset_top = -82
	nav_panel.offset_bottom = 0
	var sb: StyleBoxFlat = StyleBoxFlat.new()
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
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	nav_panel.add_child(row)
	var tabs: Array = [{
		"id": "home",
		"label": "ホーム",
		"icon": "home"
	}, {
		"id": "stages",
		"label": "ステージ",
		"icon": "stages_hex"
	}, {
		"id": "medals",
		"label": "メダル",
		"icon": "medal"
	}, {
		"id": "settings",
		"label": "設定",
		"icon": "settings"
	}]
	for tab_var in tabs:
		var tab: Dictionary = tab_var
		var tid: String = str(tab["id"])
		var is_active: bool = tid == active_tab
		var is_medals: bool = tid == "medals"
		var col: Color = Color("#3E9A84") if is_active else Color("#9A867A")
		if is_medals:
			col = Color("#875516")
		var btn: Button = Button.new()
		btn.text = ""
		btn.accessibility_name = str(tab["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var empty_sb: StyleBoxEmpty = StyleBoxEmpty.new()
		var active_bg: StyleBoxFlat = StyleBoxFlat.new()
		active_bg.bg_color = Color("#F5DB9E") if is_medals else Color("#E8F5F1")
		active_bg.set_corner_radius_all(16)
		var rest_bg: StyleBox = empty_sb
		if is_active:
			rest_bg = active_bg
		elif is_medals:
			rest_bg = self._make_pill_style(Color("#FFF1D5"), 16, false)
		btn.add_theme_stylebox_override("normal", rest_bg)
		btn.add_theme_stylebox_override("hover", active_bg if is_medals else rest_bg)
		btn.add_theme_stylebox_override("pressed", active_bg)
		btn.add_theme_stylebox_override("focus", empty_sb)
		var center: CenterContainer = CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(center)
		var col_box: VBoxContainer = VBoxContainer.new()
		col_box.alignment = BoxContainer.ALIGNMENT_CENTER
		col_box.add_theme_constant_override("separation", 3)
		col_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(col_box)
		col_box.add_child(self._make_icon_ctrl(str(tab["icon"]), col, Vector2(24, 24)))
		var lbl: Label = Label.new()
		lbl.text = str(tab["label"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", col)
		self._apply_extrabold(lbl)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_box.add_child(lbl)
		var captured_id: String = tid
		btn.pressed.connect(func() -> void:
			self.sfx.play("ui_click")
			if captured_id == "home":
				if self.current_screen != Screen.TITLE:
					self._go_to_title()
				else:
					self._on_title_mole_tapped()
			elif captured_id == "stages":
				if self.current_screen != Screen.STAGES:
					self._open_stages_screen()
			elif captured_id == "medals":
				if self.current_screen != Screen.MEDALS:
					self._open_medals_screen()
			elif captured_id == "settings":
				self._show_settings_modal())
		row.add_child(btn)
	return nav_panel


func _on_title_mole_tapped() -> void:
	self.sfx.play("mole_pop", 0.06)
	if self.hex_board_view != null and self.hex_board_view.haptics_enabled:
		HapticsHelper.vibrate(20, 125)
	self.title_mole_quote_idx = (self.title_mole_quote_idx + 1) % MOLE_QUOTES.size()
	if self.title_speech_lbl != null:
		self.title_speech_lbl.text = str(MOLE_QUOTES[self.title_mole_quote_idx])
		self.call_deferred("_sync_title_diorama_positions")
	if self.title_mole_rect != null:
		var tw: Tween = self.create_tween()
		tw.tween_property(self, "title_mole_jump_y", -22.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "title_mole_jump_y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var stw: Tween = self.create_tween()
		stw.tween_property(self.title_mole_rect, "scale", Vector2(1.12, 0.90), 0.07)
		stw.tween_property(self.title_mole_rect, "scale", Vector2(0.94, 1.12), 0.10)
		stw.tween_property(self.title_mole_rect, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _get_next_uncleared_stage_id() -> int:
	for sid in range(1, (StatsManager.TOTAL_STAGES) + 1):
		if not self.stats.is_stage_cleared(sid):
			return sid
	return 0


static func _make_hex_pts(center: Vector2, rad: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(6)
	for i in range(0, 6):
		var ang: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts[i] = center + Vector2(cos(ang) * rad, sin(ang) * rad)
	return pts


func _make_icon_ctrl(icon_name: String, col: Color, sz: Vector2) -> Control:
	var wrap: CenterContainer = CenterContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ctrl: Control = Control.new()
	ctrl.custom_minimum_size = sz
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(func() -> void:
		UiIcons.draw_icon(ctrl, icon_name, col))
	wrap.add_child(ctrl)
	return wrap


func _refresh_title_ui() -> void:
	var cleared_cnt: int = self.stats.get_stages_cleared_count()
	var streak: int = self.stats.get_daily_streak()
	var today_disp: String = StatsManager.get_today_display()
	var next_stage: int = self._get_next_uncleared_stage_id()
	var daily_cleared: bool = self.stats.is_today_daily_cleared()
	if self.title_stage_pill_lbl != null:
		self.title_stage_pill_lbl.text = "%d / %d" % [cleared_cnt, StatsManager.TOTAL_STAGES]
	if self.title_streak_pill_lbl != null:
		self.title_streak_pill_lbl.text = "%d日連続" % [streak] if streak > 0 else "デイリー"
	if self.hex_cluster_picker != null:
		var daily_ribbon: String = "Today CLEAR!" if daily_cleared else "★ %s" % [today_disp]
		var daily_cta: String = "カレンダー" if daily_cleared else "プレイ"
		var stage_ribbon: String = "%d / %d" % [cleared_cnt, StatsManager.TOTAL_STAGES]
		self.hex_cluster_picker.set_home_state(daily_ribbon, daily_cleared, daily_cta, stage_ribbon, self.current_hex_radius)
	var saved_session: Dictionary = self.stats.load_session()
	var has_resume: bool = not saved_session.is_empty()
	if self.resume_banner_wrap != null:
		self.resume_banner_wrap.visible = has_resume
		if has_resume and self.resume_meta_lbl != null:
			self.resume_meta_lbl.text = _format_session_meta(saved_session)
	self.title_mole_quote_idx = -1
	if self.title_speech_lbl != null:
		if has_resume:
			self.title_speech_lbl.text = "とちゅうの草原が\nまってるよ〜！"
		elif not daily_cleared:
			self.title_speech_lbl.text = "きょうのデイリー\nいっしょに掘ろうよ！"
		elif next_stage > 0:
			self.title_speech_lbl.text = "つぎは Stage %d だね！\nいっしょに冒険しよう！" % [next_stage]
		else:
			self.title_speech_lbl.text = "全ステージ制覇すごい！\nフリーで最速めざそう！"
		self.call_deferred("_sync_title_diorama_positions")


func _build_stages_view() -> void:
	self.stages_view = Control.new()
	self.stages_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.stages_view.visible = false
	self.add_child(self.stages_view)
	self.stages_scroll = ScrollContainer.new()
	self.stages_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.stages_scroll.offset_bottom = -74
	self.stages_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	self.stages_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	self.stages_view.add_child(self.stages_scroll)
	self.hex_stage_map = HexStageMap.new()
	self.hex_stage_map.top_pad = 138.0
	self.hex_stage_map.bottom_pad = 120.0
	self.hex_stage_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.hex_stage_map.stage_selected.connect(func(sid: int) -> void:
		self.sfx.play("ui_click")
		self._start_stage_game(sid))
	self.stages_scroll.add_child(self.hex_stage_map)
	var hud_bg: Control = Control.new()
	hud_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_bg.offset_bottom = 178
	hud_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_bg.draw.connect(func() -> void:
		var w: float = hud_bg.size.x
		var h: float = hud_bg.size.y
		var y_mid: float = h * 0.78
		var c_top: Color = Color(1.0, 0.992, 0.976, 0.97)
		var c_mid: Color = Color(1.0, 0.992, 0.976, 0.92)
		var c_bot: Color = Color(1.0, 0.992, 0.976, 0.0)
		hud_bg.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, y_mid), Vector2(0, y_mid)]), PackedColorArray([c_top, c_top, c_mid, c_mid]))
		hud_bg.draw_polygon(PackedVector2Array([Vector2(0, y_mid), Vector2(w, y_mid), Vector2(w, h), Vector2(0, h)]), PackedColorArray([c_mid, c_mid, c_bot, c_bot])))
	self.stages_view.add_child(hud_bg)
	var hud_margin: MarginContainer = MarginContainer.new()
	hud_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_margin.offset_bottom = 166
	hud_margin.add_theme_constant_override("margin_left", 16)
	hud_margin.add_theme_constant_override("margin_right", 16)
	hud_margin.add_theme_constant_override("margin_top", 40)
	hud_margin.add_theme_constant_override("margin_bottom", 6)
	hud_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	self.stages_view.add_child(hud_margin)
	var hud_vbox: VBoxContainer = VBoxContainer.new()
	hud_vbox.add_theme_constant_override("separation", 10)
	hud_margin.add_child(hud_vbox)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	hud_vbox.add_child(header)
	var back_btn: Button = self._make_top_circle_btn("back", func() -> void:
		self.sfx.play("ui_click")
		self._go_to_title())
	header.add_child(back_btn)
	var title_lbl: Label = Label.new()
	title_lbl.text = "ステージぼうけん"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(title_lbl)
	header.add_child(title_lbl)
	var prog_pill: PanelContainer = PanelContainer.new()
	var pp_sb: StyleBoxFlat = self._make_pill_style(Color.WHITE, 999, true, Color("#E9DEC9"), 2)
	pp_sb.content_margin_left = 10
	pp_sb.content_margin_right = 12
	pp_sb.content_margin_top = 6
	pp_sb.content_margin_bottom = 6
	prog_pill.add_theme_stylebox_override("panel", pp_sb)
	header.add_child(prog_pill)
	var pp_hbox: HBoxContainer = HBoxContainer.new()
	pp_hbox.add_theme_constant_override("separation", 5)
	prog_pill.add_child(pp_hbox)
	pp_hbox.add_child(self._make_icon_ctrl("star", Color("#F5B82E"), Vector2(16, 16)))
	self.stages_progress_lbl = Label.new()
	self.stages_progress_lbl.text = "0 / 30"
	self.stages_progress_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	self.stages_progress_lbl.add_theme_font_size_override("font_size", 14)
	self.stages_progress_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(self.stages_progress_lbl)
	pp_hbox.add_child(self.stages_progress_lbl)
	var tier_row: HBoxContainer = HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 7)
	hud_vbox.add_child(tier_row)
	self.stage_tier_btns.clear()
	for b_idx in range(0, HexStageMap.BIOMES.size()):
		var b: Dictionary = HexStageMap.BIOMES[b_idx]
		var tbtn: Button = Button.new()
		tbtn.text = ""
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size = Vector2(0, 50)
		var captured_b: int = b_idx
		tbtn.pressed.connect(func() -> void:
			self.sfx.play("ui_click")
			self._scroll_stages_to_biome(captured_b))
		var tcenter: CenterContainer = CenterContainer.new()
		tcenter.set_anchors_preset(Control.PRESET_FULL_RECT)
		tcenter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tbtn.add_child(tcenter)
		var tvbox: VBoxContainer = VBoxContainer.new()
		tvbox.alignment = BoxContainer.ALIGNMENT_CENTER
		tvbox.add_theme_constant_override("separation", 1)
		tvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tcenter.add_child(tvbox)
		var l1: Label = Label.new()
		l1.name = "MainLbl"
		l1.text = str(b["short"])
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l1.add_theme_font_size_override("font_size", 14)
		self._apply_extrabold(l1)
		l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tvbox.add_child(l1)
		var l2: Label = Label.new()
		l2.name = "SubLbl"
		l2.text = str(b["sub"])
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l2.add_theme_font_size_override("font_size", 10)
		l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tvbox.add_child(l2)
		tbtn.set_meta("main_lbl", l1)
		tbtn.set_meta("sub_lbl", l2)
		tier_row.add_child(tbtn)
		self.stage_tier_btns.append(tbtn)
	self._refresh_stage_tier_tabs(0)
	self.stages_view.add_child(self._build_bottom_nav_bar("stages"))


func _refresh_stage_tier_tabs(active_idx: int) -> void:
	self.stage_active_biome = active_idx
	var cnt: int = mini(self.stage_tier_btns.size(), HexStageMap.BIOMES.size())
	for i in range(0, cnt):
		var b: Dictionary = HexStageMap.BIOMES[i]
		var btn: Button = self.stage_tier_btns[i]
		var l1: Label = btn.get_meta("main_lbl")
		var l2: Label = btn.get_meta("sub_lbl")
		if i == active_idx:
			var fill_col: Color = b["fill"]
			var text_col: Color = b["text"]
			self._style_button(btn, fill_col, text_col, 15, Color.WHITE, 2)
			l1.add_theme_color_override("font_color", text_col)
			l2.add_theme_color_override("font_color", Color(text_col.r, text_col.g, text_col.b, 0.85))
		else:
			self._style_button(btn, Color(1.0, 1.0, 1.0, 0.94), Color("#7A6357"), 15, Color("#E9DEC9"), 2)
			l1.add_theme_color_override("font_color", Color("#6E584D"))
			l2.add_theme_color_override("font_color", TEXT_MUTED)


func _scroll_stages_to_y(target_y: float, animate: bool = true) -> void:
	if self.stages_scroll == null:
		return
	if self.stages_scroll_tween != null and self.stages_scroll_tween.is_valid():
		self.stages_scroll_tween.kill()
	var clamped: float = maxf(0.0, target_y)
	if animate:
		self.stages_scroll_tween = self.create_tween()
		self.stages_scroll_tween.tween_property(self.stages_scroll, "scroll_vertical", int(roundf(clamped)), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		self.stages_scroll.scroll_vertical = int(roundf(clamped))


func _scroll_stages_to_biome(biome_idx: int) -> void:
	if self.hex_stage_map == null:
		return
	self._refresh_stage_tier_tabs(biome_idx)
	var target_y: float = self.hex_stage_map.get_biome_scroll_y(biome_idx)
	self._scroll_stages_to_y(target_y, true)


func _scroll_stages_to_next() -> void:
	if self.hex_stage_map == null:
		return
	var next_id: int = self._get_next_uncleared_stage_id()
	if next_id <= 3:
		self._scroll_stages_to_y(0.0, false)
		self._refresh_stage_tier_tabs(0)
	else:
		var target_y: float = maxf(0.0, self.hex_stage_map.get_stage_scroll_y(next_id) - 120.0)
		self._scroll_stages_to_y(target_y, false)
		self._refresh_stage_tier_tabs(self.hex_stage_map.get_active_biome_for_scroll(target_y))


func _open_stages_screen() -> void:
	self._rebuild_stages_grid()
	self._switch_screen(Screen.STAGES, true)
	self.call_deferred("_scroll_stages_to_next")


func _rebuild_stages_grid() -> void:
	var cleared_cnt: int = self.stats.get_stages_cleared_count()
	if self.stages_progress_lbl != null:
		self.stages_progress_lbl.text = "%d / %d" % [cleared_cnt, StatsManager.TOTAL_STAGES]
	if self.hex_stage_map != null:
		self.hex_stage_map.refresh_data(self.stats)


func _build_daily_calendar_view() -> void:
	self.daily_calendar_view = Control.new()
	self.daily_calendar_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.daily_calendar_view.visible = false
	self.add_child(self.daily_calendar_view)
	var cal_bg: Control = Control.new()
	cal_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cal_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cal_bg.draw.connect(func() -> void:
		var w: float = cal_bg.size.x
		var h: float = cal_bg.size.y
		var y1: float = h * 0.24
		var y2: float = h * 0.56
		cal_bg.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, y1), Vector2(0, y1)]), PackedColorArray([Color("#BBE8F9"), Color("#BBE8F9"), Color("#DCF4DE"), Color("#DCF4DE")]))
		cal_bg.draw_polygon(PackedVector2Array([Vector2(0, y1), Vector2(w, y1), Vector2(w, y2), Vector2(0, y2)]), PackedColorArray([Color("#DCF4DE"), Color("#DCF4DE"), Color("#F8F4EC"), Color("#F8F4EC")]))
		cal_bg.draw_polygon(PackedVector2Array([Vector2(0, y2), Vector2(w, y2), Vector2(w, h), Vector2(0, h)]), PackedColorArray([Color("#F8F4EC"), Color("#F8F4EC"), Color("#F4ECE0"), Color("#F4ECE0")]))
		var cloud: Color = Color(1.0, 1.0, 1.0, 0.38)
		cal_bg.draw_circle(Vector2(w * 0.16, 68.0), 46.0, cloud)
		cal_bg.draw_circle(Vector2(w * 0.25, 76.0), 34.0, cloud)
		cal_bg.draw_circle(Vector2(w * 0.85, 62.0), 44.0, cloud)
		cal_bg.draw_circle(Vector2(w * 0.76, 72.0), 30.0, cloud))
	self.daily_calendar_view.add_child(cal_bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 92)
	self.daily_calendar_view.add_child(margin)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(top_bar)
	var back_btn: Button = self._make_top_circle_btn("back", func() -> void:
		self.sfx.play("ui_click")
		self._go_to_title())
	top_bar.add_child(back_btn)
	var title_lbl: Label = Label.new()
	title_lbl.text = "デイリーカレンダー"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(title_lbl)
	top_bar.add_child(title_lbl)
	self.cal_streak_panel = PanelContainer.new()
	var sp_sb: StyleBoxFlat = self._make_pill_style(Color(1.0, 1.0, 1.0, 0.96), 999, true, Color("#E8DEC9"), 2)
	sp_sb.content_margin_left = 10
	sp_sb.content_margin_right = 12
	sp_sb.content_margin_top = 6
	sp_sb.content_margin_bottom = 6
	self.cal_streak_panel.add_theme_stylebox_override("panel", sp_sb)
	top_bar.add_child(self.cal_streak_panel)
	var sp_hbox: HBoxContainer = HBoxContainer.new()
	sp_hbox.add_theme_constant_override("separation", 5)
	self.cal_streak_panel.add_child(sp_hbox)
	sp_hbox.add_child(self._make_icon_ctrl("flame", Color("#E57E48"), Vector2(16, 16)))
	self.cal_streak_lbl = Label.new()
	self.cal_streak_lbl.text = "0日連続"
	self.cal_streak_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	self.cal_streak_lbl.add_theme_font_size_override("font_size", 14)
	self.cal_streak_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(self.cal_streak_lbl)
	sp_hbox.add_child(self.cal_streak_lbl)
	var hero_card: PanelContainer = PanelContainer.new()
	var hc_sb: StyleBoxFlat = self._make_pill_style(Color(1.0, 0.992, 0.976, 0.96), 24, true, Color.WHITE, 3)
	hc_sb.content_margin_left = 14
	hc_sb.content_margin_right = 14
	hc_sb.content_margin_top = 10
	hc_sb.content_margin_bottom = 10
	hero_card.add_theme_stylebox_override("panel", hc_sb)
	vbox.add_child(hero_card)
	var hero_hbox: HBoxContainer = HBoxContainer.new()
	hero_hbox.add_theme_constant_override("separation", 12)
	hero_card.add_child(hero_hbox)
	var badge_box: PanelContainer = PanelContainer.new()
	badge_box.custom_minimum_size = Vector2(58, 58)
	var bb_sb: StyleBoxFlat = self._make_pill_style(Color("#5EB882"), 18, true, Color.WHITE, 3)
	bb_sb.content_margin_left = 6
	bb_sb.content_margin_right = 6
	bb_sb.content_margin_top = 6
	bb_sb.content_margin_bottom = 6
	badge_box.add_theme_stylebox_override("panel", bb_sb)
	hero_hbox.add_child(badge_box)
	var badge_mole: TextureRect = TextureRect.new()
	badge_mole.texture = self.tex_mole_happy
	badge_mole.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge_mole.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge_box.add_child(badge_mole)
	var hero_info: VBoxContainer = VBoxContainer.new()
	hero_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_info.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_info.add_theme_constant_override("separation", 6)
	hero_hbox.add_child(hero_info)
	var hero_top_row: HBoxContainer = HBoxContainer.new()
	hero_info.add_child(hero_top_row)
	self.cal_month_title_lbl = Label.new()
	self.cal_month_title_lbl.text = "12月のスタンプ"
	self.cal_month_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.cal_month_title_lbl.add_theme_font_size_override("font_size", 16)
	self.cal_month_title_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(self.cal_month_title_lbl)
	hero_top_row.add_child(self.cal_month_title_lbl)
	self.cal_month_count_lbl = Label.new()
	self.cal_month_count_lbl.text = "0 / 31日"
	self.cal_month_count_lbl.add_theme_font_size_override("font_size", 17)
	self.cal_month_count_lbl.add_theme_color_override("font_color", Color("#2E8B70"))
	self._apply_extrabold(self.cal_month_count_lbl)
	hero_top_row.add_child(self.cal_month_count_lbl)
	self.cal_prog_fill_ctrl = Control.new()
	self.cal_prog_fill_ctrl.custom_minimum_size = Vector2(0, 14)
	self.cal_prog_fill_ctrl.draw.connect(func() -> void:
		var w: float = self.cal_prog_fill_ctrl.size.x
		var h: float = self.cal_prog_fill_ctrl.size.y
		var r: float = h * 0.5
		self.cal_prog_fill_ctrl.draw_circle(Vector2(r, r), r, Color("#EFE6D9"))
		self.cal_prog_fill_ctrl.draw_circle(Vector2(w - r, r), r, Color("#EFE6D9"))
		self.cal_prog_fill_ctrl.draw_rect(Rect2(r, 0, maxf(0.0, w - h), h), Color("#EFE6D9"))
		var pad: float = 2.5
		var fh: float = h - pad * 2.0
		var fr: float = fh * 0.5
		var fw: float = (w - pad * 2.0) * clampf(self.cal_prog_ratio, 0.0, 1.0)
		if fw > 2.0:
			var fill_c: Color = Color("#55B386")
			var end_x: float = maxf(pad + fr, pad + fw - fr)
			self.cal_prog_fill_ctrl.draw_circle(Vector2(pad + fr, r), fr, fill_c)
			self.cal_prog_fill_ctrl.draw_circle(Vector2(end_x, r), fr, fill_c)
			if end_x > pad + fr:
				self.cal_prog_fill_ctrl.draw_rect(Rect2(pad + fr, pad, end_x - (pad + fr), fh), fill_c))
	hero_info.add_child(self.cal_prog_fill_ctrl)
	var ms_row: HBoxContainer = HBoxContainer.new()
	hero_info.add_child(ms_row)
	self.cal_milestone_lbls.clear()
	for ms_text: String in ["7日", "15日", "25日", "全制覇"]:
		var ml: Label = Label.new()
		ml.text = ms_text
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ml.add_theme_font_size_override("font_size", 11)
		ml.add_theme_color_override("font_color", TEXT_MUTED)
		self._apply_extrabold(ml)
		ms_row.add_child(ml)
		self.cal_milestone_lbls.append(ml)
	var cal_card: PanelContainer = PanelContainer.new()
	cal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cc_sb: StyleBoxFlat = self._make_pill_style(Color(1.0, 0.992, 0.976, 0.98), 26, true, Color.WHITE, 3)
	cc_sb.content_margin_left = 12
	cc_sb.content_margin_right = 12
	cc_sb.content_margin_top = 10
	cc_sb.content_margin_bottom = 10
	cal_card.add_theme_stylebox_override("panel", cc_sb)
	vbox.add_child(cal_card)
	var cal_vbox: VBoxContainer = VBoxContainer.new()
	cal_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cal_vbox.add_theme_constant_override("separation", 6)
	cal_card.add_child(cal_vbox)
	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	cal_vbox.add_child(nav_row)
	var prev_btn: Button = Button.new()
	prev_btn.text = "‹"
	prev_btn.custom_minimum_size = Vector2(44, 38)
	prev_btn.add_theme_font_size_override("font_size", 22)
	self._style_button(prev_btn, Color("#F4EDE2"), TEXT_DARK, 12)
	prev_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._shift_calendar_month(-1))
	nav_row.add_child(prev_btn)
	self.cal_nav_month_lbl = Label.new()
	self.cal_nav_month_lbl.text = "2026年 12月"
	self.cal_nav_month_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.cal_nav_month_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	self.cal_nav_month_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	self.cal_nav_month_lbl.add_theme_font_size_override("font_size", 19)
	self.cal_nav_month_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(self.cal_nav_month_lbl)
	nav_row.add_child(self.cal_nav_month_lbl)
	self.cal_next_month_btn = Button.new()
	self.cal_next_month_btn.text = "›"
	self.cal_next_month_btn.custom_minimum_size = Vector2(44, 38)
	self.cal_next_month_btn.add_theme_font_size_override("font_size", 22)
	self._style_button(self.cal_next_month_btn, Color("#F4EDE2"), TEXT_DARK, 12)
	self.cal_next_month_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._shift_calendar_month(1))
	nav_row.add_child(self.cal_next_month_btn)
	self.hex_calendar_view = HexCalendarView.new()
	self.hex_calendar_view.custom_minimum_size = Vector2(0, 280)
	self.hex_calendar_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.hex_calendar_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	self.hex_calendar_view.day_selected.connect(func(y: int, mo: int, d: int) -> void:
		self.sfx.play("ui_click")
		self.cal_celebrate_mode = false
		self.cal_view_year = y
		self.cal_view_month = mo
		self.cal_selected_day = d
		self._refresh_daily_calendar_detail())
	self.hex_calendar_view.stamp_landed.connect(self._on_calendar_stamp_landed)
	cal_vbox.add_child(self.hex_calendar_view)
	self.cal_detail_card = PanelContainer.new()
	vbox.add_child(self.cal_detail_card)
	var det_vbox: VBoxContainer = VBoxContainer.new()
	det_vbox.add_theme_constant_override("separation", 8)
	self.cal_detail_card.add_child(det_vbox)
	var det_top: HBoxContainer = HBoxContainer.new()
	det_top.add_theme_constant_override("separation", 8)
	det_vbox.add_child(det_top)
	self.cal_detail_date_lbl = Label.new()
	self.cal_detail_date_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.cal_detail_date_lbl.add_theme_font_size_override("font_size", 18)
	self.cal_detail_date_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(self.cal_detail_date_lbl)
	det_top.add_child(self.cal_detail_date_lbl)
	self.cal_detail_tag_panel = PanelContainer.new()
	det_top.add_child(self.cal_detail_tag_panel)
	self.cal_detail_tag_lbl = Label.new()
	self.cal_detail_tag_lbl.add_theme_font_size_override("font_size", 12)
	self._apply_extrabold(self.cal_detail_tag_lbl)
	self.cal_detail_tag_panel.add_child(self.cal_detail_tag_lbl)
	var det_mid: HBoxContainer = HBoxContainer.new()
	det_vbox.add_child(det_mid)
	self.cal_detail_left_lbl = Label.new()
	self.cal_detail_left_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.cal_detail_left_lbl.add_theme_font_size_override("font_size", 14)
	self.cal_detail_left_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	det_mid.add_child(self.cal_detail_left_lbl)
	self.cal_detail_right_lbl = Label.new()
	self.cal_detail_right_lbl.add_theme_font_size_override("font_size", 16)
	self.cal_detail_right_lbl.add_theme_color_override("font_color", Color("#2E8B70"))
	self._apply_extrabold(self.cal_detail_right_lbl)
	det_mid.add_child(self.cal_detail_right_lbl)
	self.cal_detail_medal_lbl = self._make_medal_notice_label()
	det_vbox.add_child(self.cal_detail_medal_lbl)
	var det_btns: HBoxContainer = HBoxContainer.new()
	det_btns.add_theme_constant_override("separation", 10)
	det_vbox.add_child(det_btns)
	self.cal_detail_home_btn = Button.new()
	self.cal_detail_home_btn.text = "ホームへ"
	self.cal_detail_home_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.cal_detail_home_btn.custom_minimum_size = Vector2(0, 50)
	self.cal_detail_home_btn.add_theme_font_size_override("font_size", 15)
	self._apply_extrabold(self.cal_detail_home_btn)
	self._style_button(self.cal_detail_home_btn, ACCENT_SOFT, TEXT_DARK, 16)
	self.cal_detail_home_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._go_to_title())
	det_btns.add_child(self.cal_detail_home_btn)
	self.cal_detail_share_btn = Button.new()
	self.cal_detail_share_btn.text = "結果をコピー"
	self.cal_detail_share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.cal_detail_share_btn.custom_minimum_size = Vector2(0, 50)
	self.cal_detail_share_btn.add_theme_font_size_override("font_size", 15)
	self._apply_extrabold(self.cal_detail_share_btn)
	self._style_button(self.cal_detail_share_btn, ACCENT_ORANGE, Color.WHITE, 16)
	self.cal_detail_share_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._copy_daily_share_text())
	det_btns.add_child(self.cal_detail_share_btn)
	self.cal_detail_play_btn = Button.new()
	self.cal_detail_play_btn.text = "もういちど遊ぶ"
	self.cal_detail_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.cal_detail_play_btn.custom_minimum_size = Vector2(0, 50)
	self.cal_detail_play_btn.add_theme_font_size_override("font_size", 15)
	self._apply_extrabold(self.cal_detail_play_btn)
	self._style_button(self.cal_detail_play_btn, ACCENT_TEAL, Color.WHITE, 16)
	self.cal_detail_play_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._start_daily_for_date(self.cal_view_year, self.cal_view_month, self.cal_selected_day, true))
	det_btns.add_child(self.cal_detail_play_btn)
	self.daily_calendar_view.add_child(self._build_bottom_nav_bar("home"))


func _open_daily_calendar(celebrate: bool = false, summary: Dictionary = {}) -> void:
	self.cal_celebrate_mode = celebrate
	self.cal_celebrate_summary = summary
	if celebrate and summary.has("date_key"):
		var parsed: Dictionary[String, int] = StatsManager.parse_date_key(str(summary["date_key"]))
		self.cal_view_year = int(parsed["year"])
		self.cal_view_month = int(parsed["month"])
		self.cal_selected_day = int(parsed["day"])
	else:
		var td: Dictionary = Time.get_date_dict_from_system()
		self.cal_view_year = int(td["year"])
		self.cal_view_month = int(td["month"])
		self.cal_selected_day = int(td["day"])
	self._refresh_daily_calendar_month(celebrate)
	self._switch_screen(Screen.DAILY_CALENDAR, true)
	if celebrate and self.hex_calendar_view != null:
		self.hex_calendar_view.play_stamp_animation(self.cal_selected_day)


func _shift_calendar_month(delta_month: int) -> void:
	var td: Dictionary = Time.get_date_dict_from_system()
	var ty: int = int(td["year"])
	var tm: int = int(td["month"])
	var ny: int = self.cal_view_year
	var nm: int = self.cal_view_month + delta_month
	if nm < 1:
		nm = 12
		ny -= 1
	elif nm > 12:
		nm = 1
		ny += 1
	if ny > ty or ny == ty and nm > tm:
		return
	self.cal_celebrate_mode = false
	self.cal_view_year = ny
	self.cal_view_month = nm
	if ny == ty and nm == tm:
		self.cal_selected_day = int(td["day"])
	else:
		self.cal_selected_day = StatsManager.get_days_in_month(ny, nm)
	self._refresh_daily_calendar_month(false)


func _refresh_daily_calendar_month(pre_stamp: bool = false) -> void:
	var td: Dictionary = Time.get_date_dict_from_system()
	var ty: int = int(td["year"])
	var tm: int = int(td["month"])
	if self.hex_calendar_view != null:
		self.hex_calendar_view.setup_month(self.cal_view_year, self.cal_view_month, self.stats, self.cal_selected_day)
	if self.cal_nav_month_lbl != null:
		self.cal_nav_month_lbl.text = "%d年 %d月" % [self.cal_view_year, self.cal_view_month]
	if self.cal_next_month_btn != null:
		self.cal_next_month_btn.disabled = self.cal_view_year > ty or self.cal_view_year == ty and self.cal_view_month >= tm
	var days_in_m: int = StatsManager.get_days_in_month(self.cal_view_year, self.cal_view_month)
	var m_clears: int = self.stats.get_month_clear_count(self.cal_view_year, self.cal_view_month)
	var was_first: bool = bool(self.cal_celebrate_summary.get("was_first_clear", false))
	var shown_clears: int = maxi(0, m_clears - 1) if pre_stamp and was_first else m_clears
	self._update_calendar_progress_ui(shown_clears, days_in_m, false)
	self._update_calendar_streak_ui(false)
	self._refresh_daily_calendar_detail()


func _update_calendar_progress_ui(clears: int, days_in_m: int, show_plus_one: bool) -> void:
	if self.cal_month_title_lbl != null:
		self.cal_month_title_lbl.text = "%d月のスタンプ" % [self.cal_view_month]
	if self.cal_month_count_lbl != null:
		self.cal_month_count_lbl.text = "%d / %d日%s" % [clears, days_in_m, " (+1)" if show_plus_one else ""]
	self.cal_prog_ratio = float(clears) / float(maxi(1, days_in_m))
	if self.cal_prog_fill_ctrl != null:
		self.cal_prog_fill_ctrl.queue_redraw()
	var thresholds: Array[int] = [7, 15, 25, days_in_m]
	var base_labels: Array[String] = ["7日", "15日", "25日", "全制覇"]
	var cnt: int = mini(self.cal_milestone_lbls.size(), thresholds.size())
	for i in range(0, cnt):
		var reached: bool = clears >= int(thresholds[i])
		var base_t: String = str(base_labels[i])
		var ml: Label = self.cal_milestone_lbls[i]
		ml.text = "★ " + base_t if reached else base_t
		ml.add_theme_color_override("font_color", Color("#2E8B70") if reached else TEXT_MUTED)


func _update_calendar_streak_ui(glow: bool) -> void:
	var streak: int = self.stats.get_daily_streak()
	if self.cal_streak_lbl != null:
		self.cal_streak_lbl.text = "%d日連続!" % [streak] if glow and streak > 0 else "%d日連続" % [streak]
		self.cal_streak_lbl.add_theme_color_override("font_color", Color("#9A5512") if glow else TEXT_DARK)
	if self.cal_streak_panel != null:
		var bg_c: Color = Color("#FFF6DC") if glow else Color(1.0, 1.0, 1.0, 0.96)
		var bd_c: Color = Color("#F4B942") if glow else Color("#E8DEC9")
		var sp_sb: StyleBoxFlat = self._make_pill_style(bg_c, 999, true, bd_c, 2)
		sp_sb.content_margin_left = 10
		sp_sb.content_margin_right = 12
		sp_sb.content_margin_top = 6
		sp_sb.content_margin_bottom = 6
		self.cal_streak_panel.add_theme_stylebox_override("panel", sp_sb)


func _refresh_daily_calendar_detail() -> void:
	var dow: int = StatsManager.get_weekday(self.cal_view_year, self.cal_view_month, self.cal_selected_day)
	var dow_s: String = str(HexCalendarView.WEEKDAY_LABELS[clampi(dow, 0, 6)])
	var date_key: String = StatsManager.make_date_key(self.cal_view_year, self.cal_view_month, self.cal_selected_day)
	var rec: Dictionary = self.stats.get_daily_record(date_key)
	var is_cleared: bool = not rec.is_empty()
	var medal_notice: String = str(self.cal_celebrate_summary.get("medal_notice", "")) if self.cal_celebrate_mode else ""
	self.cal_detail_medal_lbl.text = medal_notice
	self.cal_detail_medal_lbl.visible = medal_notice != ""
	self.cal_share_feedback_seq += 1
	if self.cal_detail_share_btn != null:
		self.cal_detail_share_btn.text = "結果をコピー"
		self._style_button(self.cal_detail_share_btn, ACCENT_ORANGE, Color.WHITE, 16)
	if self.cal_celebrate_mode:
		var card_sb: StyleBoxFlat = self._make_pill_style(Color("#FFFBF0"), 22, true, Color("#FFD84D"), 3)
		card_sb.content_margin_left = 16
		card_sb.content_margin_right = 16
		card_sb.content_margin_top = 14
		card_sb.content_margin_bottom = 14
		self.cal_detail_card.add_theme_stylebox_override("panel", card_sb)
		self.cal_detail_date_lbl.text = "%d月%d日（%s）クリア！" % [self.cal_view_month, self.cal_selected_day, dow_s]
		var was_first: bool = bool(self.cal_celebrate_summary.get("was_first_clear", true))
		var is_best: bool = bool(self.cal_celebrate_summary.get("is_new_best", false))
		self.cal_detail_tag_lbl.text = "★ スタンプGET" if was_first else "★ ベスト更新！" if is_best else "★ クリア済"
		self.cal_detail_tag_lbl.add_theme_color_override("font_color", Color("#5C3A28"))
		var tag_sb: StyleBoxFlat = self._make_pill_style(Color("#FFD84D"), 999, false)
		tag_sb.content_margin_left = 10
		tag_sb.content_margin_right = 10
		tag_sb.content_margin_top = 3
		tag_sb.content_margin_bottom = 3
		self.cal_detail_tag_panel.add_theme_stylebox_override("panel", tag_sb)
		var t_val: float = float(self.cal_celebrate_summary.get("elapsed", float(rec.get("time", -1.0))))
		var mis_val: int = int(self.cal_celebrate_summary.get("mistakes", 0))
		self.cal_detail_left_lbl.text = "ミス %d回   ｜   %d日連続" % [mis_val, self.stats.get_daily_streak()]
		self.cal_detail_right_lbl.text = "タイム %s" % [StatsManager.format_time(t_val)]
		self.cal_detail_home_btn.visible = true
		self.cal_detail_home_btn.text = "ホームへもどる"
		self._style_button(self.cal_detail_home_btn, ACCENT_TEAL, Color.WHITE, 16)
		if self.cal_detail_share_btn != null:
			self.cal_detail_share_btn.visible = true
		self.cal_detail_play_btn.visible = false
	else:
		var card_sb: StyleBoxFlat = self._make_pill_style(Color(1.0, 0.992, 0.976, 0.98), 22, true, Color.WHITE, 3)
		card_sb.content_margin_left = 16
		card_sb.content_margin_right = 16
		card_sb.content_margin_top = 14
		card_sb.content_margin_bottom = 14
		self.cal_detail_card.add_theme_stylebox_override("panel", card_sb)
		self.cal_detail_date_lbl.text = "%d月%d日（%s）のデイリー" % [self.cal_view_month, self.cal_selected_day, dow_s]
		var tag_bg: Color = Color("#E3F5EB") if is_cleared else Color("#F3EAE0")
		var tag_col: Color = Color("#287D5B") if is_cleared else TEXT_MUTED
		var no_mis: bool = bool(rec.get("no_mistake", int(rec.get("mistakes", 1)) == 0)) if is_cleared else false
		self.cal_detail_tag_lbl.text = "★ クリア済" if no_mis else "✓ クリア済" if is_cleared else "未クリア"
		self.cal_detail_tag_lbl.add_theme_color_override("font_color", tag_col)
		var tag_sb: StyleBoxFlat = self._make_pill_style(tag_bg, 999, false)
		tag_sb.content_margin_left = 10
		tag_sb.content_margin_right = 10
		tag_sb.content_margin_top = 3
		tag_sb.content_margin_bottom = 3
		self.cal_detail_tag_panel.add_theme_stylebox_override("panel", tag_sb)
		self.cal_detail_left_lbl.text = "幅9（61マス・9匹）"
		if is_cleared:
			self.cal_detail_right_lbl.text = "ベスト %s" % [StatsManager.format_time(float(rec.get("time", -1.0)))]
			self.cal_detail_play_btn.text = "もういちど遊ぶ"
		else:
			self.cal_detail_right_lbl.text = "バックナンバー"
			self.cal_detail_play_btn.text = "%d/%d をプレイ" % [self.cal_view_month, self.cal_selected_day]
		self.cal_detail_home_btn.visible = true
		self.cal_detail_home_btn.text = "ホームへ"
		self._style_button(self.cal_detail_home_btn, ACCENT_SOFT, TEXT_DARK, 16)
		if self.cal_detail_share_btn != null:
			self.cal_detail_share_btn.visible = is_cleared
		self.cal_detail_play_btn.visible = true


func _build_daily_share_text() -> String:
	var date_key: String = StatsManager.make_date_key(self.cal_view_year, self.cal_view_month, self.cal_selected_day)
	var rec: Dictionary = self.stats.get_daily_record(date_key)
	var date_disp: String = "%04d/%02d/%02d" % [self.cal_view_year, self.cal_view_month, self.cal_selected_day]
	var t_val: float = -1.0
	var mis_val: int = 0
	var hints_val: int = 0
	var is_clean: bool = false
	if self.cal_celebrate_mode:
		t_val = float(self.cal_celebrate_summary.get("elapsed", float(rec.get("time", -1.0))))
		mis_val = int(self.cal_celebrate_summary.get("mistakes", 0))
		hints_val = int(self.cal_celebrate_summary.get("hints", 0))
		is_clean = mis_val == 0 and hints_val == 0
	else:
		t_val = float(rec.get("time", -1.0))
		mis_val = int(rec.get("mistakes", 0))
		hints_val = int(rec.get("hints", 0))
		is_clean = bool(rec.get("no_mistake", mis_val == 0 and hints_val == 0))
	var time_str: String = StatsManager.format_time(t_val)
	var result_detail: String = ""
	if is_clean:
		result_detail = "✨ノーミス！"
	elif hints_val > 0:
		result_detail = "ミス%d回・ヒント%d回" % [mis_val, hints_val]
	else:
		result_detail = "ミス%d回" % [mis_val]
	var days_in_m: int = StatsManager.get_days_in_month(self.cal_view_year, self.cal_view_month)
	var m_clears: int = self.stats.get_month_clear_count(self.cal_view_year, self.cal_view_month)
	var streak: int = self.stats.get_daily_streak()
	var progress_line: String = "🔥 %d日連続クリア（%d月 %d/%d日）" % [streak, self.cal_view_month, m_clears, days_in_m] if streak > 0 and (self.cal_celebrate_mode or date_key == StatsManager.get_today_key()) else "📅 %d月のスタンプ %d/%d日" % [self.cal_view_month, m_clears, days_in_m]
	return "モグドク デイリー %s 🌱\n⏱ %s｜%s\n%s\n#モグドク https://amnz.github.io/mogudoku/" % [date_disp, time_str, result_detail, progress_line]


func _copy_daily_share_text() -> void:
	var share_text: String = self._build_daily_share_text()
	DisplayServer.clipboard_set(share_text)
	if self.cal_detail_share_btn == null:
		return
	self.cal_share_feedback_seq += 1
	var seq: int = self.cal_share_feedback_seq
	self.cal_detail_share_btn.text = "コピーしました！"
	self._style_button(self.cal_detail_share_btn, ACCENT_GREEN, Color.WHITE, 16)
	await self.get_tree().create_timer(2.0).timeout
	if seq == self.cal_share_feedback_seq and self.cal_detail_share_btn != null:
		self.cal_detail_share_btn.text = "結果をコピー"
		self._style_button(self.cal_detail_share_btn, ACCENT_ORANGE, Color.WHITE, 16)


func _on_calendar_stamp_landed(_year: int, _month: int, _day: int) -> void:
	self.sfx.play("mole_pop", 0.04)
	if self.hex_board_view != null and self.hex_board_view.haptics_enabled:
		HapticsHelper.vibrate(48, 230)
	var days_in_m: int = StatsManager.get_days_in_month(self.cal_view_year, self.cal_view_month)
	var m_clears: int = self.stats.get_month_clear_count(self.cal_view_year, self.cal_view_month)
	var was_first: bool = bool(self.cal_celebrate_summary.get("was_first_clear", false))
	var start_ratio: float = self.cal_prog_ratio
	var target_ratio: float = float(m_clears) / float(maxi(1, days_in_m))
	self._update_calendar_progress_ui(m_clears, days_in_m, was_first)
	self.cal_prog_ratio = start_ratio
	var tw: Tween = self.create_tween()
	tw.tween_method(func(val: float) -> void:
		self.cal_prog_ratio = val
		if self.cal_prog_fill_ctrl != null:
			self.cal_prog_fill_ctrl.queue_redraw(), start_ratio, target_ratio, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	self._update_calendar_streak_ui(true)
	if self.cal_streak_panel != null:
		self.cal_streak_panel.pivot_offset = self.cal_streak_panel.size * 0.5
		self.cal_streak_panel.scale = Vector2(1.24, 1.24)
		var stw: Tween = self.create_tween()
		stw.tween_property(self.cal_streak_panel, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if self.cal_detail_card != null:
		self.cal_detail_card.pivot_offset = self.cal_detail_card.size * 0.5
		self.cal_detail_card.scale = Vector2(1.05, 1.05)
		var ctw: Tween = self.create_tween()
		ctw.tween_property(self.cal_detail_card, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_game_view() -> void:
	self.game_view = Control.new()
	self.game_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.game_view.visible = false
	self.add_child(self.game_view)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 26)
	self.game_view.add_child(margin)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)
	var home_btn: Button = Button.new()
	home_btn.text = ""
	home_btn.custom_minimum_size = Vector2(46, 44)
	self._style_button(home_btn, CARD_COLOR, TEXT_DARK, 22)
	home_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		if self.current_mode == GameMode.STAGE:
			self._open_stages_screen()
		elif self.current_mode == GameMode.DAILY and self.daily_launched_from_calendar:
			self._open_daily_calendar(false)
		else:
			self._go_to_title())
	header.add_child(home_btn)
	self._attach_centered_icon(home_btn, "back", func() -> Color: return TEXT_DARK, Vector2(20, 20))
	self.mode_btn = Button.new()
	self.mode_btn.text = ""
	self.mode_btn.custom_minimum_size = Vector2(102, 44)
	self._style_button(self.mode_btn, CARD_COLOR, TEXT_DARK, 22)
	self.mode_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		if self.current_mode == GameMode.FREE:
			self._show_hex_size_modal(true)
		elif self.current_mode == GameMode.STAGE:
			self._open_stages_screen()
		elif self.current_mode == GameMode.DAILY:
			self._open_daily_calendar(false))
	header.add_child(self.mode_btn)
	var mode_center: CenterContainer = CenterContainer.new()
	mode_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	mode_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.mode_btn.add_child(mode_center)
	var mode_hbox: HBoxContainer = HBoxContainer.new()
	mode_hbox.add_theme_constant_override("separation", 5)
	mode_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_center.add_child(mode_hbox)
	mode_hbox.add_child(self._make_icon_ctrl("hex_badge", ACCENT_TEAL, Vector2(16, 16)))
	self.mode_btn_lbl = Label.new()
	self.mode_btn_lbl.text = "幅7 ▼"
	self.mode_btn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	self.mode_btn_lbl.add_theme_font_size_override("font_size", 15)
	self.mode_btn_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self.mode_btn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_hbox.add_child(self.mode_btn_lbl)
	var timer_wrap: PanelContainer = PanelContainer.new()
	timer_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timer_wrap.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 22, true))
	header.add_child(timer_wrap)
	var timer_center: CenterContainer = CenterContainer.new()
	timer_wrap.add_child(timer_center)
	var timer_hbox: HBoxContainer = HBoxContainer.new()
	timer_hbox.add_theme_constant_override("separation", 6)
	timer_center.add_child(timer_hbox)
	timer_hbox.add_child(self._make_icon_ctrl("clock", TEXT_MUTED, Vector2(18, 18)))
	self.timer_label = Label.new()
	self.timer_label.text = "00:00.0"
	self.timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	self.timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	self.timer_label.add_theme_font_size_override("font_size", 21)
	self.timer_label.add_theme_color_override("font_color", TEXT_DARK)
	timer_hbox.add_child(self.timer_label)
	self.mistake_badge = PanelContainer.new()
	self.mistake_badge.custom_minimum_size = Vector2(66, 44)
	self.mistake_badge.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 22, true))
	header.add_child(self.mistake_badge)
	var mis_center: CenterContainer = CenterContainer.new()
	self.mistake_badge.add_child(mis_center)
	var mis_hbox: HBoxContainer = HBoxContainer.new()
	mis_hbox.add_theme_constant_override("separation", 5)
	mis_center.add_child(mis_hbox)
	self.mistake_icon = Control.new()
	self.mistake_icon.custom_minimum_size = Vector2(18, 18)
	self.mistake_icon.draw.connect(func() -> void:
		var col: Color = Color.WHITE if self.mistakes_this_game > 0 else TEXT_MUTED
		UiIcons.draw_icon(self.mistake_icon, "rock_mistake", col))
	mis_hbox.add_child(self.mistake_icon)
	self.mistake_label = Label.new()
	self.mistake_label.text = "0"
	self.mistake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	self.mistake_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	self.mistake_label.add_theme_font_size_override("font_size", 17)
	self.mistake_label.add_theme_color_override("font_color", TEXT_MUTED)
	mis_hbox.add_child(self.mistake_label)
	var settings_btn: Button = Button.new()
	settings_btn.text = ""
	settings_btn.custom_minimum_size = Vector2(46, 44)
	self._style_button(settings_btn, CARD_COLOR, TEXT_DARK, 22)
	settings_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._show_settings_modal())
	header.add_child(settings_btn)
	self._attach_centered_icon(settings_btn, "settings", func() -> Color: return TEXT_DARK, Vector2(21, 21))
	self.rule_hint_bar = PanelContainer.new()
	self.rule_hint_bar.add_theme_stylebox_override("panel", self._make_pill_style(ACCENT_SOFT, 14, false))
	vbox.add_child(self.rule_hint_bar)
	self.rule_hint_lbl = Label.new()
	self.rule_hint_lbl.text = "1色に1匹 ・ 3方向の直線に1匹ずつ"
	self.rule_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	self.rule_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	self.rule_hint_lbl.add_theme_font_size_override("font_size", 13)
	self.rule_hint_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	self.rule_hint_bar.add_child(self.rule_hint_lbl)
	var ind_center: CenterContainer = CenterContainer.new()
	vbox.add_child(ind_center)
	var ind_panel: PanelContainer = PanelContainer.new()
	ind_panel.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 20, true))
	ind_center.add_child(ind_panel)
	self.indicator_hbox = HBoxContainer.new()
	self.indicator_hbox.add_theme_constant_override("separation", 6)
	ind_panel.add_child(self.indicator_hbox)
	var guide_bar: CenterContainer = CenterContainer.new()
	vbox.add_child(guide_bar)
	var guide_hbox: HBoxContainer = HBoxContainer.new()
	guide_hbox.add_theme_constant_override("separation", 10)
	guide_bar.add_child(guide_hbox)
	var guide_lbl: Label = Label.new()
	guide_lbl.text = "回転"
	guide_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide_lbl.add_theme_font_size_override("font_size", 13)
	guide_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	guide_hbox.add_child(guide_lbl)
	self.hex_tilt_btns.clear()
	self.hex_tilt_icons.clear()
	var axis_order: Array[int] = [0, 2, 1]
	for ax_idx_var: int in axis_order:
		var ax_idx: int = int(ax_idx_var)
		var gbtn: Button = Button.new()
		gbtn.custom_minimum_size = Vector2(68, 38)
		gbtn.focus_mode = Control.FOCUS_NONE
		var captured_ax: int = ax_idx
		gbtn.pressed.connect(func() -> void:
			if self.hex_board_view != null:
				if captured_ax == 0:
					self.hex_board_view.rotate_board_step(-1)
				elif captured_ax == 1:
					self.hex_board_view.rotate_board_step(1)
				else:
					self.hex_board_view.reset_board_rotation())
		guide_hbox.add_child(gbtn)
		self.hex_tilt_btns.append(gbtn)
		var icon: Control = Control.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.draw.connect(func() -> void:
			var is_on: bool = captured_ax == 2 and self.hex_board_view != null and self.hex_board_view.rotation_step == 0
			HexBoardView.draw_tilt_arrow_icon(icon, captured_ax, is_on))
		gbtn.add_child(icon)
		self.hex_tilt_icons.append(icon)
	var memo_sep_wrap: CenterContainer = CenterContainer.new()
	guide_hbox.add_child(memo_sep_wrap)
	var memo_sep: ColorRect = ColorRect.new()
	memo_sep.custom_minimum_size = Vector2(2, 20)
	memo_sep.color = Color("#DDD2C5")
	memo_sep_wrap.add_child(memo_sep)
	self.memo_btn = Button.new()
	self.memo_btn.text = ""
	self.memo_btn.custom_minimum_size = Vector2(56, 38)
	self.memo_btn.focus_mode = Control.FOCUS_NONE
	self.memo_btn.pressed.connect(func() -> void:
		if self.hex_board_view != null:
			self.hex_board_view.toggle_memo_mode())
	guide_hbox.add_child(self.memo_btn)
	self.memo_icon = self._attach_centered_icon(self.memo_btn, "pencil", func() -> Color:
		var is_on: bool = self.hex_board_view != null and self.hex_board_view.memo_mode
		return Color.WHITE if is_on else TEXT_DARK, Vector2(20, 20))
	self.hint_btn = Button.new()
	self.hint_btn.text = ""
	self.hint_btn.custom_minimum_size = Vector2(54, 38)
	self.hint_btn.focus_mode = Control.FOCUS_NONE
	self.hint_btn.pressed.connect(func() -> void:
		self._on_hint_btn_pressed())
	guide_hbox.add_child(self.hint_btn)
	self.hint_icon = self._attach_centered_icon(self.hint_btn, "bulb", func() -> Color:
		var is_on: bool = self.hex_board_view != null and self.hex_board_view.hint_stage > 0
		return Color.WHITE if is_on else TEXT_DARK, Vector2(20, 20))
	var board_outer: CenterContainer = CenterContainer.new()
	board_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(board_outer)
	self.board_card = PanelContainer.new()
	self.board_card.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 20, true))
	board_outer.add_child(self.board_card)
	self.hex_board_view = HexBoardView.new()
	self.hex_board_view.custom_minimum_size = Vector2(468, 468)
	self.hex_board_view.auto_x_enabled = bool(self.stats.get_setting("auto_x", false))
	self.hex_board_view.haptics_enabled = bool(self.stats.get_setting("haptics", true))
	self.hex_board_view.state_changed.connect(self._on_board_state_changed)
	self.hex_board_view.mistake_occurred.connect(self._on_mistake_occurred)
	self.hex_board_view.correct_mole_placed.connect(self._on_correct_mole_placed)
	self.hex_board_view.puzzle_solved.connect(self._on_puzzle_solved)
	self.hex_board_view.board_rotation_changed.connect(self._on_hex_board_rotation_changed)
	self.hex_board_view.memo_mode_changed.connect(self._on_memo_mode_changed)
	self.hex_board_view.hint_state_changed.connect(self._on_hint_state_changed)
	self.hex_board_view.tutorial_step_progressed.connect(self._on_tutorial_step_progressed)
	self.hex_board_view.progress_changed.connect(self._on_board_progress_changed)
	self.hex_board_view.sfx_requested.connect(func(sfx_name: String, jitter: float) -> void:
		self.sfx.play(sfx_name, jitter))
	self.hex_board_view.sfx_pitched_requested.connect(func(sfx_name: String, pitch: float) -> void:
		self.sfx.play_pitched(sfx_name, pitch))
	self.board_card.add_child(self.hex_board_view)
	self._refresh_hex_rotation_buttons(0)
	self._on_hint_state_changed(0, "")
	self.op_hint_lbl = Label.new()
	self.op_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	self.op_hint_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(self.op_hint_lbl)
	self._refresh_memo_ui(false)
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	vbox.add_child(footer)
	self.undo_btn = Button.new()
	self.undo_btn.text = ""
	self.undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.undo_btn.custom_minimum_size = Vector2(0, 62)
	self._style_button(self.undo_btn, CARD_COLOR, TEXT_DARK, 18)
	self.undo_btn.pressed.connect(self._on_undo_pressed)
	footer.add_child(self.undo_btn)
	var undo_parts: Dictionary = self._build_footer_icon_content(self.undo_btn, "戻す", func(ctrl: Control) -> void:
		var col: Color = TEXT_MUTED.lerp(BG_COLOR, 0.45) if self.undo_btn.disabled else TEXT_DARK
		UiIcons.draw_icon(ctrl, "undo", col))
	self.undo_icon = undo_parts["icon"]
	self.undo_lbl = undo_parts["label"]
	self.clear_x_btn = Button.new()
	self.clear_x_btn.text = ""
	self.clear_x_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.clear_x_btn.custom_minimum_size = Vector2(0, 62)
	self._style_button(self.clear_x_btn, CARD_COLOR, TEXT_DARK, 18)
	self.clear_x_btn.pressed.connect(func() -> void:
		if self.hex_board_view.clear_normal_crosses():
			self._refresh_undo_button())
	footer.add_child(self.clear_x_btn)
	var clear_parts: Dictionary = self._build_footer_icon_content(self.clear_x_btn, "草もどし", func(ctrl: Control) -> void:
		var col: Color = TEXT_MUTED.lerp(BG_COLOR, 0.45) if self.clear_x_btn.disabled else ACCENT_GREEN.darkened(0.12)
		UiIcons.draw_icon(ctrl, "grass_reset", col))
	self.clear_x_icon = clear_parts["icon"]
	self.clear_x_lbl = clear_parts["label"]
	self.auto_x_btn = Button.new()
	self.auto_x_btn.text = ""
	self.auto_x_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.auto_x_btn.custom_minimum_size = Vector2(0, 62)
	self.auto_x_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._on_toggle_auto_x())
	footer.add_child(self.auto_x_btn)
	var auto_parts: Dictionary = self._build_footer_icon_content(self.auto_x_btn, "オート OFF", func(ctrl: Control) -> void:
		var col: Color = Color.WHITE if self.hex_board_view != null and self.hex_board_view.auto_x_enabled else TEXT_MUTED
		UiIcons.draw_icon(ctrl, "auto_sparkle", col))
	self.auto_x_icon = auto_parts["icon"]
	self.auto_x_lbl = auto_parts["label"]
	self._refresh_auto_x_button()
	self.new_board_btn = Button.new()
	self.new_board_btn.text = ""
	self.new_board_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self.new_board_btn.custom_minimum_size = Vector2(0, 62)
	self._style_button(self.new_board_btn, ACCENT_BROWN, Color.WHITE, 18)
	self.new_board_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._restart_current_mode())
	footer.add_child(self.new_board_btn)
	var new_parts: Dictionary = self._build_footer_icon_content(self.new_board_btn, "新規", func(ctrl: Control) -> void:
		UiIcons.draw_icon(ctrl, "refresh", Color.WHITE), Color.WHITE)
	self.new_board_icon = new_parts["icon"]
	self.new_board_lbl = new_parts["label"]


func _attach_centered_icon(btn: Button, icon_name: String, color_fn: Callable, icon_sz: Vector2) -> Control:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)
	var icon: Control = Control.new()
	icon.custom_minimum_size = icon_sz
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func() -> void:
		UiIcons.draw_icon(icon, icon_name, color_fn.call()))
	center.add_child(icon)
	return icon


func _build_footer_icon_content(btn: Button, caption: String, draw_fn: Callable, label_col: Color = TEXT_DARK) -> Dictionary:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)
	var col_box: VBoxContainer = VBoxContainer.new()
	col_box.add_theme_constant_override("separation", 3)
	col_box.alignment = BoxContainer.ALIGNMENT_CENTER
	col_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(col_box)
	var icon_wrap: CenterContainer = CenterContainer.new()
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_box.add_child(icon_wrap)
	var icon: Control = Control.new()
	icon.custom_minimum_size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func() -> void:
		draw_fn.call(icon))
	icon_wrap.add_child(icon)
	var lbl: Label = Label.new()
	lbl.text = caption
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", label_col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_box.add_child(lbl)
	return {"icon": icon, "label": lbl}


func _sync_bgm_for_screen(target: Screen.Type) -> void:
	if self.sfx == null:
		return
	if target == Screen.SPLASH:
		return
	if target == Screen.GAME:
		self.sfx.play_bgm("puzzle", 0.75)
	else:
		self.sfx.play_bgm("home", 0.75)


func _switch_screen(target: Screen.Type, animate: bool = true, sync_bgm: bool = true) -> void:
	if self.current_screen == Screen.GAME and target != Screen.GAME:
		if self.current_mode == GameMode.TUTORIAL:
			self.tutorial_step = 0
			if self.hex_board_view != null:
				self.hex_board_view.clear_tutorial_guide()
				self.hex_board_view.auto_x_enabled = bool(self.stats.get_setting("auto_x", false))
		else:
			self._autosave_current_game()
	self._close_modals()
	self.current_screen = target
	if sync_bgm:
		self._sync_bgm_for_screen(target)
	if target != Screen.GAME:
		self.timer_running = false
	var views: Array = [[Screen.SPLASH, self.splash_view], [Screen.TITLE, self.title_view], [Screen.STAGES, self.stages_view], [Screen.DAILY_CALENDAR, self.daily_calendar_view], [Screen.MEDALS, self.medals_view], [Screen.GAME, self.game_view]]
	for pair_var in views:
		var pair: Array = pair_var
		var k: Screen.Type = pair[0]
		var v: Control = pair[1]
		if v == null:
			continue
		if k == target:
			v.visible = true
			if animate:
				v.modulate.a = 0.0
				v.position.y = 14.0
				var tw: Tween = self.create_tween().set_parallel(true)
				tw.tween_property(v, "modulate:a", 1.0, 0.22).set_ease(Tween.EASE_OUT)
				tw.tween_property(v, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				v.modulate.a = 1.0
				v.position.y = 0.0
		else:
			v.visible = false


func _go_to_title() -> void:
	if self.current_screen == Screen.GAME:
		self._autosave_current_game()
	self._refresh_title_ui()
	self._switch_screen(Screen.TITLE, true)


static func _hex_short(radius: int) -> String:
	return "幅%d" % [2 * radius + 1]


static func _hex_label(radius: int) -> String:
	var d: int = 2 * radius + 1
	var cells: int = 3 * radius * radius + 3 * radius + 1
	var tier: String = (func():
		if radius == 3:
			return "初級"
		elif radius == 4:
			return "中級"
		elif radius >= 5:
			return "上級"
		else:
			return "入門"
	).call()
	return "幅%d（%s・%d匹 / %dマス）" % [d, tier, d, cells]


func _start_free_game(radius: int, allow_resume: bool = true) -> void:
	if allow_resume and self._saved_session_matches(GameMode.FREE, radius, 0, ""):
		if self._resume_saved_session():
			return
	self.current_mode = GameMode.FREE
	self.current_hex_radius = radius
	self.has_session_for_current_board = false
	self.stats.set_setting("last_hex_radius", radius)
	self.mode_btn_lbl.text = "%s ▼" % [_hex_short(radius)]
	self.new_board_lbl.text = "新規"
	self._switch_screen(Screen.GAME, true)
	self._launch_hex_generation(radius, 0)


func _start_stage_game(stage_id: int, allow_resume: bool = true) -> void:
	var clamped_id: int = clampi(stage_id, 1, StatsManager.TOTAL_STAGES)
	if allow_resume and self._saved_session_matches(GameMode.STAGE, 0, clamped_id, ""):
		if self._resume_saved_session():
			return
	self.current_mode = GameMode.STAGE
	self.current_stage_id = clamped_id
	self.has_session_for_current_board = false
	var radius: int = StatsManager.get_stage_radius(self.current_stage_id)
	var seed_val: int = StatsManager.get_stage_seed(self.current_stage_id)
	self.mode_btn_lbl.text = "Stage %d" % [self.current_stage_id]
	self.new_board_lbl.text = "やり直す"
	self._switch_screen(Screen.GAME, true)
	self._launch_hex_generation(radius, seed_val)


func _start_daily_game() -> void:
	var td: Dictionary = Time.get_date_dict_from_system()
	self._start_daily_for_date(int(td["year"]), int(td["month"]), int(td["day"]), false)


func _start_daily_for_date(year: int, month: int, day: int, from_calendar: bool = false, allow_resume: bool = true) -> void:
	var date_key: String = StatsManager.make_date_key(year, month, day)
	if allow_resume and self._saved_session_matches(GameMode.DAILY, 0, 0, date_key):
		if self._resume_saved_session(from_calendar, true):
			return
	self.current_mode = GameMode.DAILY
	self.current_daily_year = year
	self.current_daily_month = month
	self.current_daily_day = day
	self.current_daily_key = date_key
	self.daily_launched_from_calendar = from_calendar
	self.has_session_for_current_board = false
	var seed_val: int = StatsManager.get_seed_for_date(year, month, day)
	self.mode_btn_lbl.text = "%d/%d" % [month, day]
	self.new_board_lbl.text = "やり直す"
	self._switch_screen(Screen.GAME, true)
	self._launch_hex_generation(StatsManager.DAILY_RADIUS, seed_val)


func _restart_current_mode() -> void:
	if self.current_mode == GameMode.TUTORIAL:
		self._start_tutorial_game()
		return
	if self.has_session_for_current_board or self._saved_session_matches(self.current_mode, self.current_hex_radius, self.current_stage_id, self.current_daily_key):
		self.stats.clear_session()
	self.has_session_for_current_board = false
	if self.current_mode == GameMode.FREE:
		self._launch_hex_generation(self.current_hex_radius, 0)
	elif self.current_mode == GameMode.STAGE:
		self._launch_hex_generation(StatsManager.get_stage_radius(self.current_stage_id), StatsManager.get_stage_seed(self.current_stage_id))
	else:
		self._launch_hex_generation(StatsManager.DAILY_RADIUS, StatsManager.get_seed_for_date(self.current_daily_year, self.current_daily_month, self.current_daily_day))


static func _build_tutorial_puzzle() -> Dictionary:
	var r_rad: int = 2
	var coords: Array[Vector2i] = []
	var c_to_id: Dictionary = {}
	for q in range(-r_rad, (r_rad) + 1):
		for r in range(-r_rad, (r_rad) + 1):
			var s: int = -q - r
			if absi(s) <= r_rad:
				var v: Vector2i = Vector2i(q, r)
				c_to_id[v] = coords.size()
				coords.append(v)
	var reg_by_coord: Dictionary = {
		Vector2i(-2, 0): 0,
		Vector2i(-1, 2): 1,
		Vector2i(-2, 1): 1,
		Vector2i(-2, 2): 1,
		Vector2i(-1, 1): 1,
		Vector2i(0, 1): 1,
		Vector2i(0, 2): 1,
		Vector2i(0, -1): 2,
		Vector2i(-1, -1): 2,
		Vector2i(-1, 0): 2,
		Vector2i(0, 0): 2,
		Vector2i(1, 1): 3,
		Vector2i(1, 0): 3,
		Vector2i(2, 0): 3,
		Vector2i(2, -2): 4,
		Vector2i(0, -2): 4,
		Vector2i(1, -2): 4,
		Vector2i(1, -1): 4,
		Vector2i(2, -1): 4
	}
	var regions: Array[int] = []
	for v_var: Vector2i in coords:
		var v: Vector2i = v_var
		regions.append(int(reg_by_coord.get(v, 0)))
	var solution: Array[int] = [int(c_to_id[Vector2i(-2, 0)]), int(c_to_id[Vector2i(-1, 2)]), int(c_to_id[Vector2i(0, -1)]), int(c_to_id[Vector2i(1, 1)]), int(c_to_id[Vector2i(2, -2)])]
	return {
		"radius": 2,
		"size": 5,
		"coords": coords,
		"regions": regions,
		"solution": solution
	}


func _start_tutorial_game() -> void:
	if self.is_generating:
		return
	self._close_modals()
	self.current_mode = GameMode.TUTORIAL
	self.tutorial_step = 1
	self.has_session_for_current_board = false
	self.elapsed_time = 0.0
	self.mistakes_this_game = 0
	self.hints_used_this_game = 0
	self.autosave_elapsed_accum = 0.0
	self.timer_label.text = "00:00.0"
	self.mode_btn_lbl.text = "チュートリアル"
	self.new_board_lbl.text = "やり直す"
	var puzzle: Dictionary = _build_tutorial_puzzle()
	self._switch_screen(Screen.GAME, true)
	self.hex_board_view.auto_x_enabled = false
	self.hex_board_view.setup_board(puzzle)
	self._refresh_mistake_badge(false)
	self._refresh_auto_x_button()
	self._rebuild_indicators(5)
	self._refresh_memo_ui(false)
	self._refresh_undo_button()
	self._apply_tutorial_step(1)
	self.timer_running = true


func _apply_tutorial_step(step: int) -> void:
	if self.hex_board_view == null or self.current_mode != GameMode.TUTORIAL:
		return
	self.tutorial_step = step
	var is_desktop_web: bool = OS.has_feature("web") and not DisplayServer.is_touchscreen_available()
	var dig_verb: String = "長押し（または右クリック）" if is_desktop_web else "長押し"
	var pink_cid: int = int(self.hex_board_view.coord_to_id.get(Vector2i(-2, 0), -1))
	var yellow_mole_cid: int = int(self.hex_board_view.coord_to_id.get(Vector2i(1, 1), -1))
	var row0_cids: Array[int] = [int(self.hex_board_view.coord_to_id.get(Vector2i(-1, 0), -1)), int(self.hex_board_view.coord_to_id.get(Vector2i(0, 0), -1)), int(self.hex_board_view.coord_to_id.get(Vector2i(1, 0), -1)), int(self.hex_board_view.coord_to_id.get(Vector2i(2, 0), -1))]
	var yellow_area_cids: Array[int] = [int(self.hex_board_view.coord_to_id.get(Vector2i(1, 0), -1)), int(self.hex_board_view.coord_to_id.get(Vector2i(2, 0), -1)), yellow_mole_cid]
	if step == 1:
		var msg: String = "① 1色にモグラは1匹！ピンクを%sで引っこ抜こう" % [dig_verb]
		self.hex_board_view.set_tutorial_guide(true, [pink_cid], [pink_cid], "mole", msg)
	elif step == 2:
		var focus_row: Array[int] = [pink_cid]
		for rc_var: int in row0_cids:
			focus_row.append(int(rc_var))
		var msg: String = "② 同じ直線には1匹だけ！光る4マスをなぞって草をふもう"
		self.hex_board_view.set_tutorial_guide(true, focus_row, row0_cids, "cross", msg)
	elif step == 3:
		var msg: String = "③ 黄色エリアは残り1マス！%sで2匹目を引っこ抜こう" % [dig_verb]
		self.hex_board_view.set_tutorial_guide(true, yellow_area_cids, [yellow_mole_cid], "mole", msg)
	else:
		self.hex_board_view.clear_tutorial_guide()
		if self.rule_hint_bar != null and self.rule_hint_lbl != null:
			self.rule_hint_bar.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 14, false, ACCENT_TEAL, 2))
			self.rule_hint_lbl.text = "④ いい調子！あと3匹、同じように見つけてクリアしよう！"
			self.rule_hint_lbl.add_theme_color_override("font_color", TEXT_DARK)
	self._refresh_undo_button()


func _on_tutorial_step_progressed() -> void:
	if self.current_mode != GameMode.TUTORIAL or self.hex_board_view == null or self.hex_board_view.is_solved:
		return
	if self.tutorial_step == 1:
		var pink_cid: int = int(self.hex_board_view.coord_to_id.get(Vector2i(-2, 0), -1))
		if pink_cid >= 0 and self.hex_board_view.states[pink_cid] == CellState.MOLE:
			self._apply_tutorial_step(2)
	elif self.tutorial_step == 2:
		var row0_coords: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
		var all_crossed: bool = true
		for v_var: Vector2i in row0_coords:
			var cid: int = int(self.hex_board_view.coord_to_id.get(v_var, -1))
			if cid < 0 or self.hex_board_view.states[cid] != CellState.CROSS:
				all_crossed = false
				break
		if all_crossed:
			self._apply_tutorial_step(3)
	elif self.tutorial_step == 3:
		var yellow_cid: int = int(self.hex_board_view.coord_to_id.get(Vector2i(1, 1), -1))
		if yellow_cid >= 0 and self.hex_board_view.states[yellow_cid] == CellState.MOLE:
			self._apply_tutorial_step(4)


static func _mode_to_int(mode: GameMode.Type) -> int:
	match mode:
		GameMode.STAGE:
			return 1
		GameMode.DAILY:
			return 2
		_:
			return 0


static func _int_to_mode(val: int) -> GameMode.Type:
	match val:
		1:
			return GameMode.STAGE
		2:
			return GameMode.DAILY
		_:
			return GameMode.FREE


static func _format_session_meta(saved: Dictionary) -> String:
	var mode: GameMode.Type = _int_to_mode(int(saved.get("mode", 0)))
	var label: String = ""
	if mode == GameMode.FREE:
		label = _hex_short(int(saved.get("hex_radius", 3)))
	elif mode == GameMode.STAGE:
		label = "Stage %d" % [int(saved.get("stage_id", 1))]
	else:
		label = "%d/%d デイリー" % [int(saved.get("daily_month", 1)), int(saved.get("daily_day", 1))]
	var found: int = int(saved.get("found_moles", 0))
	var total: int = int(saved.get("total_moles", 7))
	var t_str: String = StatsManager.format_time_short(float(saved.get("elapsed_time", 0.0)))
	return "%s ・ %d/%d匹 ・ %s" % [label, found, total, t_str]


func _saved_session_matches(mode: GameMode.Type, radius: int, stage_id: int, daily_key: String) -> bool:
	var saved: Dictionary = self.stats.load_session()
	if saved.is_empty():
		return false
	if _int_to_mode(int(saved.get("mode", -1))) != mode:
		return false
	if mode == GameMode.FREE:
		return int(saved.get("hex_radius", 0)) == radius
	if mode == GameMode.STAGE:
		return int(saved.get("stage_id", 0)) == stage_id
	return str(saved.get("daily_key", "")) == daily_key


func _on_board_progress_changed() -> void:
	self._autosave_current_game()


func _autosave_current_game() -> void:
	if self.current_screen != Screen.GAME or self.current_mode == GameMode.TUTORIAL or self.is_generating or self.hex_board_view == null or self.hex_board_view.is_solved or self.hex_board_view.coords.is_empty():
		return
	if not self.has_session_for_current_board and not self.hex_board_view.has_player_progress() and self.mistakes_this_game == 0 and self.hints_used_this_game == 0:
		return
	var payload: Dictionary = self.hex_board_view.export_session_state()
	payload["mode"] = _mode_to_int(self.current_mode)
	payload["hex_radius"] = self.current_hex_radius
	payload["stage_id"] = self.current_stage_id
	payload["daily_year"] = self.current_daily_year
	payload["daily_month"] = self.current_daily_month
	payload["daily_day"] = self.current_daily_day
	payload["daily_key"] = self.current_daily_key
	payload["elapsed_time"] = self.elapsed_time
	payload["mistakes"] = self.mistakes_this_game
	payload["hints_used"] = self.hints_used_this_game
	self.has_session_for_current_board = true
	self.autosave_elapsed_accum = 0.0
	self.stats.save_session(payload)


func _resume_saved_session(from_calendar: bool = false, override_calendar_flag: bool = false) -> bool:
	if self.is_generating or self.hex_board_view == null:
		return false
	var saved: Dictionary = self.stats.load_session()
	if saved.is_empty():
		return false
	var mode: GameMode.Type = _int_to_mode(int(saved.get("mode", 0)))
	if not self.hex_board_view.restore_session_state(saved):
		self.stats.clear_session()
		self._refresh_title_ui()
		return false
	self._close_modals()
	self.current_mode = mode
	if mode == GameMode.FREE:
		self.current_hex_radius = clampi(int(saved.get("hex_radius", self.hex_board_view.hex_radius)), 2, 5)
		self.stats.set_setting("last_hex_radius", self.current_hex_radius)
		self.mode_btn_lbl.text = "%s ▼" % [_hex_short(self.current_hex_radius)]
		self.new_board_lbl.text = "新規"
	elif mode == GameMode.STAGE:
		self.current_stage_id = clampi(int(saved.get("stage_id", 1)), 1, StatsManager.TOTAL_STAGES)
		self.mode_btn_lbl.text = "Stage %d" % [self.current_stage_id]
		self.new_board_lbl.text = "やり直す"
	else:
		self.current_daily_year = int(saved.get("daily_year", 2026))
		self.current_daily_month = int(saved.get("daily_month", 1))
		self.current_daily_day = int(saved.get("daily_day", 1))
		self.current_daily_key = str(saved.get("daily_key", StatsManager.make_date_key(self.current_daily_year, self.current_daily_month, self.current_daily_day)))
		self.daily_launched_from_calendar = from_calendar if override_calendar_flag else false
		self.mode_btn_lbl.text = "%d/%d" % [self.current_daily_month, self.current_daily_day]
		self.new_board_lbl.text = "やり直す"
	self.elapsed_time = maxf(0.0, float(saved.get("elapsed_time", 0.0)))
	self.mistakes_this_game = maxi(0, int(saved.get("mistakes", 0)))
	self.hints_used_this_game = maxi(0, int(saved.get("hints_used", 0)))
	self.autosave_elapsed_accum = 0.0
	self.has_session_for_current_board = true
	self.timer_label.text = StatsManager.format_time(self.elapsed_time)
	self._rebuild_indicators(self.hex_board_view.num_moles)
	self._refresh_mistake_badge(false)
	self._refresh_auto_x_button()
	self._refresh_memo_ui(self.hex_board_view.memo_mode)
	self._refresh_undo_button()
	self._refresh_hex_rotation_buttons(self.hex_board_view.rotation_step)
	self._on_hint_state_changed(0, "")
	var restored_status: Array = []
	restored_status.resize(self.hex_board_view.num_moles)
	restored_status.fill(0)
	for i in range(0, self.hex_board_view.coords.size()):
		if self.hex_board_view.states[i] == CellState.MOLE:
			var rid: int = int(self.hex_board_view.regions[i])
			if self.hex_board_view.conflicts[i]:
				restored_status[rid] = 2
			elif int(restored_status[rid]) != 2:
				restored_status[rid] = 1
	self._on_board_state_changed(restored_status)
	self._switch_screen(Screen.GAME, true)
	self.timer_running = true
	return true


func _launch_hex_generation(radius: int, seed_val: int) -> void:
	if self.is_generating:
		return
	self._close_modals()
	self.timer_running = false
	self.elapsed_time = 0.0
	self.mistakes_this_game = 0
	self.hints_used_this_game = 0
	self.autosave_elapsed_accum = 0.0
	self.has_session_for_current_board = false
	self._refresh_mistake_badge(false)
	self.timer_label.text = "00:00.0"
	self.is_generating = true
	self.loading_overlay.visible = true
	self.gen_result = {}
	if OS.has_feature("web"):
		self.call_deferred("_generate_board_sync", radius, seed_val)
	else:
		self.gen_task_id = WorkerThreadPool.add_task(func() -> void:
			self.gen_result = HexBoardGenerator.generate(radius, seed_val))


func _generate_board_sync(radius: int, seed_val: int) -> void:
	await self.get_tree().process_frame
	var puzzle: Dictionary = HexBoardGenerator.generate(radius, seed_val)
	self.is_generating = false
	self.loading_overlay.visible = false
	self._on_board_generated(puzzle)


func _on_board_generated(puzzle: Dictionary) -> void:
	self.hints_used_this_game = 0
	self.hex_board_view.setup_board(puzzle)
	self._refresh_mistake_badge(false)
	self._refresh_auto_x_button()
	self._rebuild_indicators(int(puzzle["size"]))
	self._refresh_memo_ui(false)
	self._on_hint_state_changed(0, "")
	self._refresh_undo_button()
	self.timer_running = true


func _on_hint_btn_pressed() -> void:
	if self.hex_board_view == null or self.is_generating or self.hex_board_view.is_solved or self.hex_board_view.tutorial_guard_active:
		return
	var stage: int = self.hex_board_view.hint_stage
	if stage == 0:
		var hint: Dictionary = self.hex_board_view.compute_next_hint()
		if hint.is_empty():
			return
		self._request_hint_unlock(func() -> void:
			if self.current_screen != Screen.GAME or self.is_generating or self.hex_board_view == null or self.hex_board_view.is_solved:
				return
			self.hints_used_this_game += 1
			if self.current_mode == GameMode.FREE:
				self.stats.break_hex_streak(self.current_hex_radius)
			self.hex_board_view.show_hint_stage1(hint)
			self._autosave_current_game())
	elif stage == 1:
		self.hex_board_view.advance_hint_to_stage2()
	else:
		self.hex_board_view.clear_hint(true)


func _request_hint_unlock(on_unlocked: Callable) -> void:
	on_unlocked.call()


func _on_hint_state_changed(stage: int, message: String) -> void:
	if self.hint_btn != null:
		var bg: Color = Color("#E8A838") if stage == 1 else ACCENT_ORANGE if stage >= 2 else CARD_COLOR
		var border_col: Color = bg.darkened(0.15) if stage > 0 else Color("#D9CEC2")
		self._style_button(self.hint_btn, bg, Color.WHITE if stage > 0 else TEXT_DARK, 19, border_col, 2)
		if self.hint_icon != null:
			self.hint_icon.queue_redraw()
	if self.rule_hint_bar != null and self.rule_hint_lbl != null:
		if stage == 0:
			if self.current_mode == GameMode.TUTORIAL and self.tutorial_step == 4:
				self.rule_hint_bar.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 14, false, ACCENT_TEAL, 2))
				self.rule_hint_lbl.text = "④ いい調子！あと3匹、同じように見つけてクリアしよう！"
				self.rule_hint_lbl.add_theme_color_override("font_color", TEXT_DARK)
			else:
				self.rule_hint_bar.add_theme_stylebox_override("panel", self._make_pill_style(ACCENT_SOFT, 14, false))
				self.rule_hint_lbl.text = "1色に1匹 ・ 3方向の直線に1匹ずつ"
				self.rule_hint_lbl.add_theme_color_override("font_color", TEXT_MUTED)
		elif stage == 1:
			self.rule_hint_bar.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 14, false, Color("#E8A838"), 2))
			self.rule_hint_lbl.text = "%s（もう1回でくわしく）" % [message]
			self.rule_hint_lbl.add_theme_color_override("font_color", TEXT_DARK)
		else:
			self.rule_hint_bar.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 14, false, ACCENT_ORANGE, 2))
			self.rule_hint_lbl.text = message
			self.rule_hint_lbl.add_theme_color_override("font_color", TEXT_DARK)


func _on_memo_mode_changed(enabled: bool) -> void:
	self._refresh_memo_ui(enabled)
	self._refresh_undo_button()


func _refresh_memo_ui(enabled: bool) -> void:
	if self.memo_btn != null:
		var bg: Color = ACCENT_ORANGE if enabled else CARD_COLOR
		var border_col: Color = ACCENT_ORANGE.darkened(0.15) if enabled else Color("#D9CEC2")
		self._style_button(self.memo_btn, bg, Color.WHITE if enabled else TEXT_DARK, 19, border_col, 2)
		if self.memo_icon != null:
			self.memo_icon.queue_redraw()
	if self.board_card != null:
		if enabled:
			self.board_card.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 20, true, ACCENT_ORANGE, 3))
		else:
			self.board_card.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 20, true))
	if self.op_hint_lbl != null:
		var is_desktop_web: bool = OS.has_feature("web") and not OS.has_feature("web_android") and not OS.has_feature("web_ios")
		if enabled:
			self.op_hint_lbl.text = "メモ中：クリックで目印をつけ外し   ｜   もう一度鉛筆で解除" if is_desktop_web else "メモ中：タップで目印をつけ外し   ｜   もう一度鉛筆で解除"
			self.op_hint_lbl.add_theme_color_override("font_color", ACCENT_ORANGE.darkened(0.18))
		else:
			self.op_hint_lbl.text = "クリック/ドラッグ：草をふむ   ｜   長押し/右クリック：モグラ" if is_desktop_web else "タップ / なぞる：草をふむ   ｜   長押し：モグラを引っこ抜く"
			self.op_hint_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	if self.clear_x_btn != null:
		self.clear_x_btn.disabled = enabled
		var col: Color = TEXT_MUTED.lerp(BG_COLOR, 0.45) if enabled else TEXT_DARK
		if self.clear_x_lbl != null:
			self.clear_x_lbl.add_theme_color_override("font_color", col)
		if self.clear_x_icon != null:
			self.clear_x_icon.queue_redraw()


func _on_hex_board_rotation_changed(rotation_step: int) -> void:
	self._refresh_hex_rotation_buttons(rotation_step)


func _refresh_hex_rotation_buttons(rotation_step: int) -> void:
	var axis_order: Array[int] = [0, 2, 1]
	var cnt: int = mini(self.hex_tilt_btns.size(), axis_order.size())
	for i in range(0, cnt):
		var is_on: bool = int(axis_order[i]) == 2 and rotation_step == 0
		var bg: Color = ACCENT_TEAL if is_on else CARD_COLOR
		var border_col: Color = ACCENT_TEAL.darkened(0.15) if is_on else Color("#D9CEC2")
		self._style_button(self.hex_tilt_btns[i], bg, Color.WHITE if is_on else TEXT_DARK, 19, border_col, 2)
		if i < self.hex_tilt_icons.size():
			self.hex_tilt_icons[i].queue_redraw()


func _rebuild_indicators(n: int) -> void:
	for ch in self.indicator_hbox.get_children():
		ch.queue_free()
	var pal: Array[Color] = HexBoardView.PALETTE
	var icon_sz: int = 34 if n <= 7 else 28 if n <= 9 else 25
	self.indicator_hbox.add_theme_constant_override("separation", 4 if n >= 10 else 6)
	for i in range(0, n):
		var slot: Control = Control.new()
		slot.custom_minimum_size = Vector2(icon_sz, icon_sz + 4)
		var tex_rect: TextureRect = TextureRect.new()
		tex_rect.name = "Icon"
		tex_rect.texture = self.tex_mole_sil
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.custom_minimum_size = Vector2(icon_sz, icon_sz)
		tex_rect.size = Vector2(icon_sz, icon_sz)
		tex_rect.modulate = pal[i % pal.size()]
		slot.add_child(tex_rect)
		var dot: ColorRect = ColorRect.new()
		dot.name = "Dot"
		dot.color = pal[i % pal.size()]
		dot.size = Vector2(8, 8) if n >= 10 else Vector2(9, 9)
		dot.position = Vector2(icon_sz - dot.size.x, icon_sz - 7)
		dot.visible = false
		slot.add_child(dot)
		self.indicator_hbox.add_child(slot)


func _on_board_state_changed(region_status: Array) -> void:
	self._refresh_undo_button()
	var pal: Array[Color] = HexBoardView.PALETTE
	var slots: Array[Node] = self.indicator_hbox.get_children()
	var cnt: int = mini(slots.size(), region_status.size())
	for i in range(0, cnt):
		var slot_node: Node = slots[i]
		var tex_rect: TextureRect = slot_node.get_node("Icon")
		var dot: ColorRect = slot_node.get_node("Dot")
		var st: int = int(region_status[i])
		if st == 0:
			tex_rect.texture = self.tex_mole_sil
			tex_rect.modulate = pal[i % pal.size()]
			dot.visible = false
		elif st == 1:
			tex_rect.texture = self.tex_mole_happy
			tex_rect.modulate = Color.WHITE
			dot.visible = true
		else:
			tex_rect.texture = self.tex_mole_panic
			tex_rect.modulate = Color.WHITE
			dot.visible = true


func _on_mistake_occurred() -> void:
	self.mistakes_this_game += 1
	if self.current_mode == GameMode.FREE and self.mistakes_this_game == 1:
		self.stats.break_hex_streak(self.current_hex_radius)
	self._refresh_mistake_badge(true)


func _refresh_mistake_badge(animate: bool = false) -> void:
	if self.mistake_label == null or self.mistake_badge == null:
		return
	self.mistake_label.text = "%d" % [self.mistakes_this_game]
	if self.mistakes_this_game == 0:
		self.mistake_badge.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 22, true))
		self.mistake_label.add_theme_color_override("font_color", TEXT_MUTED)
	else:
		self.mistake_badge.add_theme_stylebox_override("panel", self._make_pill_style(ACCENT_RED, 22, true))
		self.mistake_label.add_theme_color_override("font_color", Color.WHITE)
	if self.mistake_icon != null:
		self.mistake_icon.queue_redraw()
	if animate:
		self.mistake_badge.pivot_offset = self.mistake_badge.size * 0.5
		self.mistake_badge.scale = Vector2(1.28, 1.28)
		var tw: Tween = self.create_tween()
		tw.tween_property(self.mistake_badge, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_correct_mole_placed(region_id: int) -> void:
	var slots: Array[Node] = self.indicator_hbox.get_children()
	if region_id >= 0 and region_id < slots.size():
		var slot: Control = slots[region_id]
		slot.pivot_offset = slot.size * 0.5
		slot.scale = Vector2(1.45, 1.45)
		var tw: Tween = self.create_tween()
		tw.tween_property(slot, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_undo_button() -> void:
	if self.undo_btn == null or self.hex_board_view == null:
		return
	self.undo_btn.disabled = self.hex_board_view.memo_mode or not self.hex_board_view.can_undo()
	var col: Color = TEXT_MUTED.lerp(BG_COLOR, 0.45) if self.undo_btn.disabled else TEXT_DARK
	if self.undo_lbl != null:
		self.undo_lbl.add_theme_color_override("font_color", col)
	if self.undo_icon != null:
		self.undo_icon.queue_redraw()


func _on_undo_pressed() -> void:
	self.hex_board_view.undo()
	self._refresh_undo_button()


func _on_toggle_auto_x() -> void:
	if self.current_mode == GameMode.TUTORIAL and self.tutorial_step > 0 and self.tutorial_step < 4:
		return
	var next_val: bool = not self.hex_board_view.auto_x_enabled
	self.hex_board_view.auto_x_enabled = next_val
	self.stats.set_setting("auto_x", next_val)
	self._refresh_auto_x_button()


func _refresh_auto_x_button() -> void:
	if self.auto_x_btn == null or self.hex_board_view == null:
		return
	if self.hex_board_view.auto_x_enabled:
		self.auto_x_lbl.text = "オート ON"
		self.auto_x_lbl.add_theme_color_override("font_color", Color.WHITE)
		self._style_button(self.auto_x_btn, ACCENT_GREEN, Color.WHITE, 18)
	else:
		self.auto_x_lbl.text = "オート OFF"
		self.auto_x_lbl.add_theme_color_override("font_color", TEXT_MUTED)
		self._style_button(self.auto_x_btn, CARD_COLOR, TEXT_MUTED, 18)
	if self.auto_x_icon != null:
		self.auto_x_icon.queue_redraw()


func _on_puzzle_solved() -> void:
	self.timer_running = false
	if self.current_mode == GameMode.TUTORIAL:
		self.tutorial_step = 0
		self.stats.set_setting("seen_howto", true)
		self.hex_board_view.auto_x_enabled = bool(self.stats.get_setting("auto_x", false))
		await self.get_tree().create_timer(0.85).timeout
		if self.current_screen != Screen.GAME or self.is_generating or not self.hex_board_view.is_solved:
			return
		self._show_tutorial_clear_modal()
		return
	self.has_session_for_current_board = false
	self.stats.clear_session()
	var previous_medal_progress: Dictionary[String, int] = self.stats.get_medal_progress()
	var summary: Dictionary = {}
	if self.current_mode == GameMode.FREE:
		summary = self.stats.record_hex_clear(self.current_hex_radius, self.elapsed_time, self.mistakes_this_game, self.hints_used_this_game)
	elif self.current_mode == GameMode.STAGE:
		summary = self.stats.record_stage_clear(self.current_stage_id, self.elapsed_time, self.mistakes_this_game, self.hints_used_this_game)
	else:
		summary = self.stats.record_daily_clear(self.current_daily_key, self.elapsed_time, self.mistakes_this_game, self.hints_used_this_game)
	var awards: Array[Dictionary] = _get_new_medals(previous_medal_progress, self.stats.get_medal_progress())
	summary["medal_notice"] = _format_medal_notice(awards)
	await self.get_tree().create_timer(0.85).timeout
	if self.current_screen != Screen.GAME or self.is_generating or not self.hex_board_view.is_solved:
		return
	if self.current_mode == GameMode.DAILY:
		self._open_daily_calendar(true, summary)
	else:
		self._show_clear_modal(summary)
	if not awards.is_empty():
		self._show_medal_award_popup(awards)


func _close_modals() -> void:
	self._close_medal_award_popup()
	for ch in self.modal_layer.get_children():
		ch.queue_free()
	self.modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if self.current_screen == Screen.GAME and self.hex_board_view != null and not self.hex_board_view.is_solved and not self.is_generating:
		self.timer_running = true


func _create_modal_shell(title_text: String, close_on_backdrop: bool = true) -> VBoxContainer:
	self._close_modals()
	self.timer_running = false
	self.modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.18, 0.12, 0.08, 0.45)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	if close_on_backdrop:
		backdrop.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev
				if mb.pressed:
					self.sfx.play("ui_click")
					self._close_modals())
	self.modal_layer.add_child(backdrop)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.modal_layer.add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(444, 0)
	var sb: StyleBoxFlat = self._make_pill_style(BG_COLOR, 26, true, ACCENT_SOFT, 2)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	card.scale = Vector2(0.88, 0.88)
	card.modulate.a = 0.0
	var tw: Tween = self.create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.16)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)
	var title: Label = Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", TEXT_DARK)
	self._apply_extrabold(title)
	vbox.add_child(title)
	return vbox


func _show_hex_size_modal(start_immediately: bool) -> void:
	var vbox: VBoxContainer = self._create_modal_shell("草原サイズをえらぶ")
	for rad_var: int in StatsManager.FREE_RADII:
		var rad: int = int(rad_var)
		var st: Dictionary = self.stats.get_hex_stats(rad)
		var best_str: String = StatsManager.format_time(float(st.get("best_time", -1.0)))
		var clears: int = int(st.get("clears", 0))
		var btn: Button = Button.new()
		btn.text = "%s\nベスト %s ／ %d勝" % [_hex_label(rad), best_str, clears]
		btn.custom_minimum_size = Vector2(0, 62)
		btn.add_theme_font_size_override("font_size", 15)
		if rad == self.current_hex_radius:
			self._style_button(btn, ACCENT_TEAL, Color.WHITE, 16)
		else:
			self._style_button(btn, CARD_COLOR, TEXT_DARK, 16)
		var chosen_rad: int = rad
		btn.pressed.connect(func() -> void:
			self.sfx.play("ui_click")
			self.current_hex_radius = chosen_rad
			self.stats.set_setting("last_hex_radius", chosen_rad)
			if start_immediately:
				self._start_free_game(chosen_rad)
			else:
				self._refresh_title_ui()
				self._close_modals())
		vbox.add_child(btn)
	var cancel: Button = Button.new()
	cancel.text = "とじる"
	cancel.custom_minimum_size = Vector2(0, 44)
	self._style_button(cancel, ACCENT_SOFT, TEXT_MUTED, 14)
	cancel.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._close_modals())
	vbox.add_child(cancel)


func _show_howto_modal() -> void:
	var vbox: VBoxContainer = self._create_modal_shell("あそびかた")
	var steps: Array = [{
		"title": "① 1色に1匹・3方向の直線に1匹ずつ",
		"desc": "それぞれの色エリアに1匹ずつ、さらに\n↘・↔・↙ のどの直線にも1匹ずつモグラがいます。",
		"step": 1
	}, {
		"title": "② タップ / なぞりで「草をふむ」",
		"desc": "モグラがいないマスは草をふんでマーク。\n盤面上の回転ボタンで傾けて列を確認できます。",
		"step": 2
	}, {
		"title": "③ 長押しでモグラを引っこ抜く！",
		"desc": "ここだ！というマスを長押しでスポン！\nいない場所を掘ると硬い岩が出てミスになります。",
		"step": 3
	}]
	for s_var in steps:
		var s_dict: Dictionary = s_var
		var card: PanelContainer = PanelContainer.new()
		var psb: StyleBoxFlat = self._make_pill_style(CARD_COLOR, 16, false)
		psb.content_margin_left = 12
		psb.content_margin_right = 12
		psb.content_margin_top = 10
		psb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", psb)
		vbox.add_child(card)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var illus: Control = Control.new()
		illus.custom_minimum_size = Vector2(76, 68)
		var step_id: int = int(s_dict["step"])
		illus.draw.connect(func() -> void:
			self._draw_howto_illustration(illus, step_id))
		row.add_child(illus)
		var tvbox: VBoxContainer = VBoxContainer.new()
		tvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvbox.alignment = BoxContainer.ALIGNMENT_CENTER
		tvbox.add_theme_constant_override("separation", 3)
		row.add_child(tvbox)
		var t_lbl: Label = Label.new()
		t_lbl.text = str(s_dict["title"])
		t_lbl.add_theme_font_size_override("font_size", 14)
		t_lbl.add_theme_color_override("font_color", TEXT_DARK)
		tvbox.add_child(t_lbl)
		var d_lbl: Label = Label.new()
		d_lbl.text = str(s_dict["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", TEXT_MUTED)
		tvbox.add_child(d_lbl)
	var try_btn: Button = Button.new()
	try_btn.text = "チュートリアルをやってみる（約30秒）"
	try_btn.custom_minimum_size = Vector2(0, 50)
	try_btn.add_theme_font_size_override("font_size", 16)
	self._style_button(try_btn, ACCENT_TEAL, Color.WHITE, 16)
	try_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._start_tutorial_game())
	vbox.add_child(try_btn)
	var close_btn: Button = Button.new()
	close_btn.text = "とじる"
	close_btn.custom_minimum_size = Vector2(0, 44)
	self._style_button(close_btn, ACCENT_SOFT, TEXT_DARK, 14)
	close_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._close_modals())
	vbox.add_child(close_btn)


func _draw_howto_illustration(c: Control, step_id: int) -> void:
	var mid: Vector2 = c.size * 0.5
	if step_id == 1:
		var r: float = 12.5
		var offs: Array[Vector2] = [Vector2.ZERO, Vector2(r * 1.732, 0.0), Vector2(-r * 1.732, 0.0), Vector2(r * 0.866, -r * 1.5), Vector2(-r * 0.866, -r * 1.5), Vector2(r * 0.866, r * 1.5), Vector2(-r * 0.866, r * 1.5)]
		var cols: Array[Color] = [Color("#F7D46B"), Color("#7DC4E8"), Color("#F5A3B7"), Color("#8FD18E"), Color("#C3A6E8"), Color("#F5A875"), Color("#6EC9BD")]
		for i in range(0, offs.size()):
			var pts: PackedVector2Array = _make_hex_pts(mid + offs[i], r - 0.6)
			c.draw_colored_polygon(pts, cols[i])
			var out: PackedVector2Array = pts.duplicate()
			out.append(pts[0])
			c.draw_polyline(out, Color("#7A5D4D"), 1.3, true)
		var line_col: Color = Color(1.0, 1.0, 1.0, 0.88)
		c.draw_line(mid - Vector2(26, 0), mid + Vector2(26, 0), line_col, 2.2, true)
		c.draw_line(mid - Vector2(13, 22), mid + Vector2(13, 22), line_col, 2.2, true)
		c.draw_line(mid - Vector2(-13, 22), mid + Vector2(-13, 22), line_col, 2.2, true)
		if self.tex_mole_happy != null:
			c.draw_texture_rect(self.tex_mole_happy, Rect2(mid - Vector2(10, 10), Vector2(20, 20)), false)
	elif step_id == 2:
		var r: float = 18.0
		var c1: Vector2 = Vector2(mid.x - 19.0, mid.y)
		var c2: Vector2 = Vector2(mid.x + 19.0, mid.y)
		var p1: PackedVector2Array = _make_hex_pts(c1, r)
		var col1: Color = Color("#8FD18E")
		c.draw_colored_polygon(p1, col1)
		c.draw_polyline(PackedVector2Array([p1[3], p1[4], p1[5], p1[0]]), col1.lightened(0.32), 2.4, true)
		var o1: PackedVector2Array = p1.duplicate()
		o1.append(p1[0])
		c.draw_polyline(o1, Color("#7A5D4D"), 1.6, true)
		var g1: Color = col1.darkened(0.26)
		c.draw_line(c1 + Vector2(-3, 5), c1 + Vector2(-6, -4), g1, 2.0, true)
		c.draw_line(c1 + Vector2(0, 5), c1 + Vector2(0, -7), g1, 2.2, true)
		c.draw_line(c1 + Vector2(3, 5), c1 + Vector2(6, -4), g1, 2.0, true)
		var p2: PackedVector2Array = _make_hex_pts(c2, r)
		var col2: Color = col1.lerp(Color("#C9BEB2"), 0.44).darkened(0.14)
		c.draw_colored_polygon(p2, col2)
		c.draw_polyline(PackedVector2Array([p2[3], p2[4], p2[5], p2[0]]), Color(0.18, 0.12, 0.08, 0.30), 2.8, true)
		var o2: PackedVector2Array = p2.duplicate()
		o2.append(p2[0])
		c.draw_polyline(o2, Color("#7A5D4D"), 1.6, true)
		var g2: Color = col1.lerp(Color("#7A685A"), 0.40)
		c.draw_line(c2 + Vector2(-9, 2), c2 + Vector2(9, 2), g2, 2.0, true)
		c.draw_line(c2 + Vector2(-7, 5), c2 + Vector2(7, 5), g2, 1.8, true)
	else:
		var r: float = 20.0
		var c1: Vector2 = Vector2(mid.x - 14.0, mid.y)
		var p1: PackedVector2Array = _make_hex_pts(c1, r)
		c.draw_colored_polygon(p1, Color("#F7D46B"))
		var o1: PackedVector2Array = p1.duplicate()
		o1.append(p1[0])
		c.draw_polyline(o1, Color("#7A5D4D"), 1.6, true)
		c.draw_arc(c1, 16.0, -PI * 0.5, PI * 1.1, 20, Color(1, 1, 1, 0.9), 2.5, true)
		if self.tex_mole_happy != null:
			c.draw_texture_rect(self.tex_mole_happy, Rect2(c1 - Vector2(13, 13), Vector2(26, 26)), false)
		var c2: Vector2 = Vector2(mid.x + 22.0, mid.y + 12.0)
		var rp: PackedVector2Array = PackedVector2Array([c2 + Vector2(-10, 4), c2 + Vector2(-8, -5), c2 + Vector2(-1, -9), c2 + Vector2(7, -6), c2 + Vector2(10, 2), c2 + Vector2(6, 7), c2 + Vector2(-6, 7)])
		c.draw_arc(c2 + Vector2(0, 1), 13.0, 0.0, TAU, 18, Color(0.88, 0.28, 0.26, 0.72), 2.0, true)
		c.draw_colored_polygon(rp, Color("#7A706A"))
		var ro: PackedVector2Array = rp.duplicate()
		ro.append(rp[0])
		c.draw_polyline(ro, Color("#4D443F"), 1.6, true)


func _show_tutorial_clear_modal() -> void:
	var vbox: VBoxContainer = self._create_modal_shell("チュートリアル クリア！", false)
	var msg_lbl: Label = Label.new()
	msg_lbl.text = "モグラの探し方はバッチリ！\nさっそくハニカム草原を冒険しよう！"
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_lbl.add_theme_font_size_override("font_size", 16)
	msg_lbl.add_theme_color_override("font_color", TEXT_DARK)
	vbox.add_child(msg_lbl)
	var tip_panel: PanelContainer = PanelContainer.new()
	tip_panel.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 16, false))
	vbox.add_child(tip_panel)
	var tip_lbl: Label = Label.new()
	tip_lbl.text = "こまったときは盤面上の\n回転ボタン・メモ・ヒントも使ってみてね！"
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.add_theme_font_size_override("font_size", 14)
	tip_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	tip_panel.add_child(tip_lbl)
	var stage_btn: Button = Button.new()
	stage_btn.text = "Stage 1 をあそぶ"
	stage_btn.custom_minimum_size = Vector2(0, 54)
	stage_btn.add_theme_font_size_override("font_size", 18)
	self._style_button(stage_btn, ACCENT_TEAL, Color.WHITE, 18)
	stage_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._start_stage_game(1))
	vbox.add_child(stage_btn)
	var home_btn: Button = Button.new()
	home_btn.text = "タイトルへもどる"
	home_btn.custom_minimum_size = Vector2(0, 46)
	self._style_button(home_btn, ACCENT_SOFT, TEXT_DARK, 16)
	home_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._go_to_title())
	vbox.add_child(home_btn)


func _show_clear_modal(summary: Dictionary) -> void:
	var heading: String = "クリア！"
	if self.current_mode == GameMode.FREE:
		heading = "草原（%s）クリア！" % [_hex_short(self.current_hex_radius)]
	elif self.current_mode == GameMode.STAGE:
		heading = "Stage %d クリア！" % [self.current_stage_id]
	elif self.current_mode == GameMode.DAILY:
		heading = "デイリー (%s) クリア！" % [StatsManager.get_today_display()]
	var vbox: VBoxContainer = self._create_modal_shell(heading, false)
	var time_lbl: Label = Label.new()
	time_lbl.text = StatsManager.format_time(self.elapsed_time)
	time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_lbl.add_theme_font_size_override("font_size", 42)
	time_lbl.add_theme_color_override("font_color", ACCENT_TEAL)
	self._apply_extrabold(time_lbl)
	vbox.add_child(time_lbl)
	var badge_lbl: Label = Label.new()
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 16)
	var prev_best: float = float(summary.get("prev_best", -1.0))
	if bool(summary.get("is_new_best", false)):
		if prev_best < 0.0:
			badge_lbl.text = "★ 初クリア記録！"
		else:
			badge_lbl.text = "★ 自己ベスト更新！（-%.1f秒）" % [absf(float(summary.get("diff", 0.0)))]
		badge_lbl.add_theme_color_override("font_color", ACCENT_GREEN)
	else:
		badge_lbl.text = "自己ベストまで +%.1f秒（ベスト %s）" % [float(summary.get("diff", 0.0)), StatsManager.format_time(prev_best)]
		badge_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	vbox.add_child(badge_lbl)
	var detail_panel: PanelContainer = PanelContainer.new()
	detail_panel.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 16, false))
	vbox.add_child(detail_panel)
	var d_lbl: Label = Label.new()
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.add_theme_font_size_override("font_size", 15)
	d_lbl.add_theme_color_override("font_color", TEXT_DARK)
	var hint_suffix: String = "\nヒント使用: %d回（ノーミス記録対象外）" % [self.hints_used_this_game] if self.hints_used_this_game > 0 else ""
	if self.current_mode == GameMode.FREE:
		d_lbl.text = "ミス回数: %d回   ｜   直近10戦平均: %s\n総クリア数: %d回   ｜   ノーミス連続: %d回%s" % [self.mistakes_this_game, StatsManager.format_time(float(summary.get("avg_recent", -1.0))), int(summary.get("clears", 0)), int(summary.get("streak", 0)), hint_suffix]
	elif self.current_mode == GameMode.STAGE:
		d_lbl.text = "ミス回数: %d回   ｜   進捗: %d / %d（★%d）%s" % [self.mistakes_this_game, int(summary.get("cleared_count", 0)), StatsManager.TOTAL_STAGES, int(summary.get("star_count", 0)), hint_suffix]
	else:
		d_lbl.text = "ミス回数: %d回   ｜   連続クリア: %d日\nデイリー累計: %d日クリア%s" % [self.mistakes_this_game, int(summary.get("daily_streak", 1)), int(summary.get("total_daily", 0)), hint_suffix]
	detail_panel.add_child(d_lbl)
	var medal_notice: String = str(summary.get("medal_notice", ""))
	if medal_notice != "":
		var medal_lbl: Label = self._make_medal_notice_label()
		medal_lbl.text = medal_notice
		vbox.add_child(medal_lbl)
	if self.current_mode == GameMode.FREE:
		var next_btn: Button = Button.new()
		next_btn.text = "もう一問あそぶ（%s）" % [_hex_short(self.current_hex_radius)]
		next_btn.custom_minimum_size = Vector2(0, 54)
		next_btn.add_theme_font_size_override("font_size", 18)
		self._style_button(next_btn, ACCENT_TEAL, Color.WHITE, 18)
		next_btn.pressed.connect(func() -> void:
			self.sfx.play("ui_click")
			self._start_free_game(self.current_hex_radius))
		vbox.add_child(next_btn)
	elif self.current_mode == GameMode.STAGE and self.current_stage_id < StatsManager.TOTAL_STAGES:
		var next_st_btn: Button = Button.new()
		next_st_btn.text = "次のステージへ (Stage %d)" % [self.current_stage_id + 1]
		next_st_btn.custom_minimum_size = Vector2(0, 54)
		next_st_btn.add_theme_font_size_override("font_size", 18)
		self._style_button(next_st_btn, ACCENT_TEAL, Color.WHITE, 18)
		next_st_btn.pressed.connect(func() -> void:
			self.sfx.play("ui_click")
			self._start_stage_game(self.current_stage_id + 1))
		vbox.add_child(next_st_btn)
	if self.current_mode == GameMode.STAGE:
		var list_btn: Button = Button.new()
		list_btn.text = "ステージ一覧へ"
		list_btn.custom_minimum_size = Vector2(0, 46)
		self._style_button(list_btn, CARD_COLOR, TEXT_DARK, 16)
		list_btn.pressed.connect(func() -> void:
			self.sfx.play("ui_click")
			self._open_stages_screen())
		vbox.add_child(list_btn)
	var home_btn: Button = Button.new()
	home_btn.text = "タイトルへもどる"
	home_btn.custom_minimum_size = Vector2(0, 46)
	self._style_button(home_btn, ACCENT_SOFT, TEXT_DARK, 16)
	home_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._go_to_title())
	vbox.add_child(home_btn)


func _show_stats_modal() -> void:
	var vbox: VBoxContainer = self._create_modal_shell("マイ記録")
	var summary_panel: PanelContainer = PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", self._make_pill_style(ACCENT_SOFT, 16, false))
	vbox.add_child(summary_panel)
	var sum_lbl: Label = Label.new()
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sum_lbl.add_theme_font_size_override("font_size", 14)
	sum_lbl.add_theme_color_override("font_color", TEXT_DARK)
	sum_lbl.text = "ステージ: %d / %d（★%d）\nデイリー累計: %d日   ｜   連続: %d日" % [self.stats.get_stages_cleared_count(), StatsManager.TOTAL_STAGES, self.stats.get_stages_star_count(), self.stats.get_daily_total_clears(), self.stats.get_daily_streak()]
	summary_panel.add_child(sum_lbl)
	var free_head: Label = Label.new()
	free_head.text = "フリープレイ（サイズ別ベスト）"
	free_head.add_theme_font_size_override("font_size", 13)
	free_head.add_theme_color_override("font_color", TEXT_MUTED)
	vbox.add_child(free_head)
	for rad_var: int in StatsManager.FREE_RADII:
		var rad: int = int(rad_var)
		var st: Dictionary = self.stats.get_hex_stats(rad)
		var avg: float = self.stats.get_hex_average_recent(rad)
		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", self._make_pill_style(CARD_COLOR, 14, false))
		vbox.add_child(row_panel)
		var lbl: Label = Label.new()
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", TEXT_DARK)
		lbl.text = "%s   最速: %s  /  平均: %s  /  %d勝" % [_hex_short(rad), StatsManager.format_time(float(st.get("best_time", -1.0))), StatsManager.format_time(avg), int(st.get("clears", 0))]
		row_panel.add_child(lbl)
	var close_btn: Button = Button.new()
	close_btn.text = "とじる"
	close_btn.custom_minimum_size = Vector2(0, 46)
	self._style_button(close_btn, ACCENT_TEAL, Color.WHITE, 16)
	close_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._close_modals())
	vbox.add_child(close_btn)


static func _get_medal_groups() -> Dictionary:
	var groups: Dictionary = {}
	for radius: int in StatsManager.FREE_RADII:
		groups[StatsManager.streak_medal_key(radius)] = {
			"title": "%sの連続ノーミス" % [_hex_short(radius)],
			"description": "同じ幅のフリープレイでの連続記録",
			"unit": "回",
			"art": "streak",
			"current_key": StatsManager.current_streak_key(radius)
		}
	groups.merge({
		"no_mistake": {
		"title": "累計ノーミス",
		"description": "ステージとデイリーは各問題のノーミスを1回ずつ集計",
		"unit": "回"
	},
		"clears": {
		"title": "累計クリア",
		"description": "ステージとデイリーは各問題の初クリアを集計",
		"unit": "回"
	},
		"all_widths": {
		"title": "全難易度の制覇",
		"description": "フリープレイの各幅をそれぞれ同じ回数クリア",
		"unit": "回"
	},
		"daily": {
		"title": "デイリー",
		"description": "クリアした日付の数",
		"unit": "日"
	},
		"stars": {
		"title": "ステージの星",
		"description": "ノーミスでクリアしたステージの数",
		"unit": "問"
	},
		"moles": {
		"title": "見つけたモグラ",
		"description": "クリアした盤面の合計。ステージとデイリーは初クリアのみ",
		"unit": "匹"
	}
	})
	for radius: int in StatsManager.FREE_RADII:
		groups[StatsManager.width_medal_key(radius)] = {
			"title": "%sのクリア" % [_hex_short(radius)],
			"description": "フリープレイでの累計クリア",
			"unit": "回"
		}
	return groups


static func _get_new_medals(before: Dictionary, after: Dictionary) -> Array[Dictionary]:
	var earned: Array[Dictionary] = []
	var __iter = _get_medal_groups()
	for key in __iter:
		var group = __iter[key]
		var previous: int = int(before[key])
		var progress: int = int(after[key])
		if progress <= previous:
			continue
		for target: int in StatsManager.get_medal_targets(key, progress):
			if previous < target and target <= progress:
				earned.append({
					"title": str(group["title"]),
					"goal": "%d%s" % [target, str(group["unit"])],
					"art": str(group.get("art", key))
				})
	return earned


static func _format_medal_notice(awards: Array) -> String:
	if awards.is_empty():
		return ""
	var names: Array = awards.map(func(award: Dictionary) -> String: return "%s %s" % [str(award["title"]), str(award["goal"])])
	return "メダル獲得！ %d枚\n%s" % [awards.size(), "・".join(names)]


func _make_medal_notice_label() -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("#8F5419"))
	self._apply_extrabold(label)
	return label


func _show_medal_award_popup(awards: Array) -> void:
	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color(0.20, 0.14, 0.08, 0.56)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	self.add_child(overlay)
	self.medal_award_popup = overlay
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(280, 0)
	var style: StyleBoxFlat = self._make_pill_style(Color("#FFF4D7"), 26, true, Color("#EABF6D"), 3)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 18
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var title: Label = self._make_medal_notice_label()
	title.text = "メダル獲得！" if awards.size() == 1 else "メダル獲得！ %d枚" % [awards.size()]
	title.add_theme_font_size_override("font_size", 27)
	content.add_child(title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = mini(3, awards.size())
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(grid)
	var art_size: float = 158.0 if awards.size() == 1 else 108.0
	for i in range(0, awards.size()):
		self._add_popping_badge(grid, awards[i], art_size, float(i) * 0.12)
	var continue_btn: Button = Button.new()
	continue_btn.text = "つづける"
	continue_btn.custom_minimum_size = Vector2(0, 46)
	self._style_button(continue_btn, ACCENT_TEAL, Color.WHITE, 16)
	continue_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._close_medal_award_popup())
	content.add_child(continue_btn)
	continue_btn.grab_focus()
	self.sfx.play("mole_pop", 0.04)


func _add_popping_badge(grid: GridContainer, award: Dictionary, art_size: float, delay: float) -> void:
	var item: VBoxContainer = VBoxContainer.new()
	item.custom_minimum_size = Vector2(maxf(art_size, 124.0), 0)
	item.add_theme_constant_override("separation", 1)
	grid.add_child(item)
	var spot: Control = Control.new()
	spot.custom_minimum_size = Vector2(0, art_size + 12.0)
	item.add_child(spot)
	spot.draw.connect(func() -> void:
		spot.draw_circle(spot.size * 0.5, art_size * 0.44, Color("#FBE2A5"), true, -1.0, true))
	var art: TextureRect = self.medal_collection.make_badge_art(str(award["art"]))
	spot.add_child(art)
	var half: float = art_size * 0.5
	art.set_anchors_preset(Control.PRESET_CENTER)
	art.offset_left = -half
	art.offset_right = half
	art.offset_top = -half
	art.offset_bottom = half
	art.pivot_offset = Vector2(half, half)
	art.scale = Vector2(0.2, 0.2)
	art.rotation_degrees = -14.0
	var goal: Label = self._make_medal_notice_label()
	goal.text = str(award["goal"])
	goal.add_theme_font_size_override("font_size", 19)
	item.add_child(goal)
	var name_lbl: Label = self._make_medal_notice_label()
	name_lbl.text = str(award["title"])
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", TEXT_DARK)
	item.add_child(name_lbl)
	item.modulate.a = 0.0
	var tween: Tween = item.create_tween().set_parallel(true)
	tween.tween_property(item, "modulate:a", 1.0, 0.14).set_delay(delay)
	tween.tween_property(art, "scale", Vector2.ONE, 0.46).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(art, "rotation_degrees", 0.0, 0.42).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close_medal_award_popup() -> void:
	if self.medal_award_popup != null:
		self.medal_award_popup.hide()
		self.medal_award_popup.queue_free()
		self.medal_award_popup = null


func _build_medals_view() -> void:
	self.medals_view = Control.new()
	self.medals_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.medals_view.visible = false
	self.add_child(self.medals_view)
	self.medal_collection = MedalCollectionView.new()
	self.medal_collection.heading_font = self.font_extrabold
	self.medal_collection.set_anchors_preset(Control.PRESET_FULL_RECT)
	self.medal_collection.offset_bottom = -82
	self.medal_collection.records_requested.connect(func() -> void:
		self.sfx.play("ui_click")
		self._show_stats_modal())
	self.medals_view.add_child(self.medal_collection)
	self.medals_view.add_child(self._build_bottom_nav_bar("medals"))


func _open_medals_screen() -> void:
	self.medal_collection.refresh(_get_medal_groups(), self.stats.get_medal_progress())
	self._switch_screen(Screen.MEDALS, true)


static func _get_app_version() -> String:
	var ver: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0")).strip_edges()
	return ver if ver != "" else "1.0.0"


func _show_settings_modal() -> void:
	var vbox: VBoxContainer = self._create_modal_shell("設定")
	var ax_btn: Button = Button.new()
	ax_btn.custom_minimum_size = Vector2(0, 50)
	var update_ax: Callable = func() -> void:
		ax_btn.text = "オート草ふみ（自動マーク）: %s" % ["ON" if self.hex_board_view.auto_x_enabled else "OFF"]
		self._style_button(ax_btn, ACCENT_GREEN if self.hex_board_view.auto_x_enabled else CARD_COLOR, Color.WHITE if self.hex_board_view.auto_x_enabled else TEXT_DARK, 16)
	update_ax.call()
	ax_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._on_toggle_auto_x()
		update_ax.call())
	vbox.add_child(ax_btn)
	var bgm_btn: Button = Button.new()
	bgm_btn.custom_minimum_size = Vector2(0, 50)
	var update_bgm: Callable = func() -> void:
		bgm_btn.text = "BGM（音楽）: %s" % ["ON" if self.sfx.bgm_enabled else "OFF"]
		self._style_button(bgm_btn, ACCENT_GREEN if self.sfx.bgm_enabled else CARD_COLOR, Color.WHITE if self.sfx.bgm_enabled else TEXT_DARK, 16)
	update_bgm.call()
	bgm_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		var next_on: bool = not self.sfx.bgm_enabled
		self.sfx.set_bgm_enabled(next_on)
		self.stats.set_setting("bgm", next_on)
		update_bgm.call())
	vbox.add_child(bgm_btn)
	var sfx_btn: Button = Button.new()
	sfx_btn.custom_minimum_size = Vector2(0, 50)
	var update_sfx: Callable = func() -> void:
		sfx_btn.text = "効果音（SE）: %s" % ["ON" if self.sfx.enabled else "OFF"]
		self._style_button(sfx_btn, ACCENT_GREEN if self.sfx.enabled else CARD_COLOR, Color.WHITE if self.sfx.enabled else TEXT_DARK, 16)
	update_sfx.call()
	sfx_btn.pressed.connect(func() -> void:
		self.sfx.enabled = not self.sfx.enabled
		self.stats.set_setting("sfx", self.sfx.enabled)
		if self.sfx.enabled:
			self.sfx.play("ui_click")
		update_sfx.call())
	vbox.add_child(sfx_btn)
	var hap_btn: Button = Button.new()
	hap_btn.custom_minimum_size = Vector2(0, 50)
	var update_hap: Callable = func() -> void:
		hap_btn.text = "バイブレーション: %s" % ["ON" if self.hex_board_view.haptics_enabled else "OFF"]
		self._style_button(hap_btn, ACCENT_GREEN if self.hex_board_view.haptics_enabled else CARD_COLOR, Color.WHITE if self.hex_board_view.haptics_enabled else TEXT_DARK, 16)
	update_hap.call()
	hap_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self.hex_board_view.haptics_enabled = not self.hex_board_view.haptics_enabled
		self.stats.set_setting("haptics", self.hex_board_view.haptics_enabled)
		if self.hex_board_view.haptics_enabled:
			HapticsHelper.vibrate(28, 180)
		update_hap.call())
	vbox.add_child(hap_btn)
	var howto_link: Button = Button.new()
	howto_link.text = "あそびかたを見る"
	howto_link.custom_minimum_size = Vector2(0, 46)
	self._style_button(howto_link, ACCENT_SOFT, TEXT_DARK, 16)
	howto_link.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._show_howto_modal())
	vbox.add_child(howto_link)
	var credits_link: Button = Button.new()
	credits_link.text = "クレジット・ライセンス"
	credits_link.custom_minimum_size = Vector2(0, 46)
	self._style_button(credits_link, ACCENT_SOFT, TEXT_DARK, 16)
	credits_link.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._show_credits_modal())
	vbox.add_child(credits_link)
	var reset_btn: Button = Button.new()
	reset_btn.text = "プレイデータを初期化"
	reset_btn.custom_minimum_size = Vector2(0, 44)
	self._style_button(reset_btn, Color("#FDECEC"), Color("#C24141"), 16, Color("#F3C4C4"), 2)
	reset_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._show_reset_confirm_modal())
	vbox.add_child(reset_btn)
	var close_btn: Button = Button.new()
	close_btn.text = "とじる"
	close_btn.custom_minimum_size = Vector2(0, 46)
	self._style_button(close_btn, ACCENT_TEAL, Color.WHITE, 16)
	close_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._close_modals())
	vbox.add_child(close_btn)
	var ver_lbl: Label = Label.new()
	ver_lbl.text = "モグドク v%s" % [_get_app_version()]
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver_lbl.add_theme_font_size_override("font_size", 12)
	ver_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	vbox.add_child(ver_lbl)


func _show_reset_confirm_modal() -> void:
	var vbox: VBoxContainer = self._create_modal_shell("データを初期化しますか？")
	var warn_lbl: Label = Label.new()
	warn_lbl.text = "すべてのクリア記録・ベストタイム・ステージ進捗・デイリー記録・メダル・中断データが消去されます。\n\n※ 音量やオート草ふみなどの設定はそのまま残ります。\n※ この操作は取り消せません。"
	warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn_lbl.add_theme_font_size_override("font_size", 14)
	warn_lbl.add_theme_color_override("font_color", TEXT_DARK)
	vbox.add_child(warn_lbl)
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)
	var cancel_btn: Button = Button.new()
	cancel_btn.text = "キャンセル"
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.custom_minimum_size = Vector2(0, 48)
	self._style_button(cancel_btn, ACCENT_SOFT, TEXT_DARK, 16)
	cancel_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._show_settings_modal())
	btn_row.add_child(cancel_btn)
	var exec_btn: Button = Button.new()
	exec_btn.text = "初期化する"
	exec_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exec_btn.custom_minimum_size = Vector2(0, 48)
	self._style_button(exec_btn, ACCENT_RED, Color.WHITE, 16)
	exec_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._perform_play_data_reset())
	btn_row.add_child(exec_btn)


func _perform_play_data_reset() -> void:
	self.has_session_for_current_board = false
	self.timer_running = false
	self.cal_celebrate_mode = false
	self.cal_celebrate_summary = {}
	self._switch_screen(Screen.TITLE, false)
	self.stats.reset_play_data()
	self.current_hex_radius = 3
	self._refresh_title_ui()
	var vbox: VBoxContainer = self._create_modal_shell("初期化しました")
	var msg_lbl: Label = Label.new()
	msg_lbl.text = "プレイデータを初期化しました。"
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_lbl.add_theme_font_size_override("font_size", 15)
	msg_lbl.add_theme_color_override("font_color", TEXT_DARK)
	vbox.add_child(msg_lbl)
	var ok_btn: Button = Button.new()
	ok_btn.text = "OK"
	ok_btn.custom_minimum_size = Vector2(0, 46)
	self._style_button(ok_btn, ACCENT_TEAL, Color.WHITE, 16)
	ok_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._close_modals())
	vbox.add_child(ok_btn)


func _show_credits_modal() -> void:
	var vbox: VBoxContainer = self._create_modal_shell("クレジット・ライセンス")
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var add_credit_card: Callable = func(heading: String, body: String, body_font_size: int = 12) -> void:
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var psb: StyleBoxFlat = self._make_pill_style(CARD_COLOR, 16, false)
		psb.content_margin_left = 14
		psb.content_margin_right = 14
		psb.content_margin_top = 11
		psb.content_margin_bottom = 11
		card.add_theme_stylebox_override("panel", psb)
		list.add_child(card)
		var cv: VBoxContainer = VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)
		var h_lbl: Label = Label.new()
		h_lbl.text = heading
		h_lbl.add_theme_font_size_override("font_size", 14)
		h_lbl.add_theme_color_override("font_color", ACCENT_BROWN)
		self._apply_extrabold(h_lbl)
		cv.add_child(h_lbl)
		var b_lbl: Label = Label.new()
		b_lbl.text = body
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_lbl.add_theme_font_size_override("font_size", body_font_size)
		b_lbl.add_theme_color_override("font_color", TEXT_DARK)
		cv.add_child(b_lbl)
	add_credit_card.call("モグドク v%s" % [_get_app_version()], "ハニカム草原のもぐらロジックパズル\n完全ローカル動作・広告なし（プレイ記録はお使いの端末内にのみ保存されます）", 12)
	var ofl_text: String = "M PLUS Rounded 1c\n" + "Copyright 2016 The Rounded M+ Project Authors.\n\n" + "This Font Software is licensed under the SIL Open Font License, Version 1.1.\n" + "This license is copied below, and is also available with a FAQ at: https://scripts.sil.org/OFL\n\n" + "SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007\n\n" + "PREAMBLE\n" + "The goals of the Open Font License (OFL) are to stimulate worldwide development of collaborative font projects, to support the font creation efforts of academic and linguistic communities, and to provide a free and open framework in which fonts may be shared and improved in partnership with others.\n\n" + "The OFL allows the licensed fonts to be used, studied, modified and redistributed freely as long as they are not sold by themselves. The fonts, including any derivative works, can be bundled, embedded, redistributed and/or sold with any software provided that any reserved names are not used by derivative works. The fonts and derivatives, however, cannot be released under any other type of license. The requirement for fonts to remain under this license does not apply to any document created using the fonts or their derivatives.\n\n" + "DEFINITIONS\n" + "\"Font Software\" refers to the set of files released by the Copyright Holder(s) under this license and clearly marked as such. This may include source files, build scripts and documentation.\n" + "\"Reserved Font Name\" refers to any names specified as such after the copyright statement(s).\n" + "\"Original Version\" refers to the collection of Font Software components as distributed by the Copyright Holder(s).\n" + "\"Modified Version\" refers to any derivative made by adding to, deleting, or substituting -- in part or in whole -- any of the components of the Original Version, by changing formats or by porting the Font Software to a new environment.\n" + "\"Author\" refers to any designer, engineer, programmer, technical writer or other person who contributed to the Font Software.\n\n" + "PERMISSION & CONDITIONS\n" + "Permission is hereby granted, free of charge, to any person obtaining a copy of the Font Software, to use, study, copy, merge, embed, modify, redistribute, and sell modified and unmodified copies of the Font Software, subject to the following conditions:\n" + "1) Neither the Font Software nor any of its individual components, in Original or Modified Versions, may be sold by itself.\n" + "2) Original or Modified Versions of the Font Software may be bundled, redistributed and/or sold with any software, provided that each copy contains the above copyright notice and this license. These can be included either as stand-alone text files, human-readable headers or in the appropriate machine-readable metadata fields within text or binary files as long as those fields can be easily viewed by the user.\n" + "3) No Modified Version of the Font Software may use the Reserved Font Name(s) unless explicit written permission is granted by the corresponding Copyright Holder. This restriction only applies to the primary font name as presented to the users.\n" + "4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font Software shall not be used to endorse or promote products derived from this Font Software without specific prior written permission.\n" + "5) The Font Software, modified or unmodified, in part or in whole, must be distributed entirely under this license, and must not be distributed under any other license. The requirement for fonts to remain under this license does not apply to any document created using the Font Software.\n\n" + "TERMINATION\n" + "This license becomes null and void if any of the above conditions are not met.\n\n" + "DISCLAIMER\n" + "THE FONT SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE FONT SOFTWARE."
	add_credit_card.call("フォント（SIL Open Font License 1.1）", ofl_text, 11)
	var godot_text: String = "Godot Engine\n" + "Copyright (c) 2014-present Godot Engine contributors.\n" + "Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.\n\n" + "Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the \"Software\"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:\n\n" + "The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.\n\n" + "THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."
	add_credit_card.call("ゲームエンジン（MIT License）", godot_text, 11)
	var back_btn: Button = Button.new()
	back_btn.text = "設定へもどる"
	back_btn.custom_minimum_size = Vector2(0, 46)
	self._style_button(back_btn, ACCENT_TEAL, Color.WHITE, 16)
	back_btn.pressed.connect(func() -> void:
		self.sfx.play("ui_click")
		self._show_settings_modal())
	vbox.add_child(back_btn)
