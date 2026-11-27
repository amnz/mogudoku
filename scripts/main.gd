extends Control

enum Screen { TITLE, STAGES, GAME }
enum GameMode { FREE, STAGE, DAILY }

const BG_COLOR := Color("#FAF5EE")
const CARD_COLOR := Color("#FFFFFF")
const TEXT_DARK := Color("#4A352B")
const TEXT_MUTED := Color("#8F786C")
const ACCENT_BROWN := Color("#8C5E46")
const ACCENT_GREEN := Color("#62B078")
const ACCENT_ORANGE := Color("#E5935A")
const ACCENT_RED := Color("#E55353")
const ACCENT_SOFT := Color("#F0E6DA")
const AVAILABLE_SIZES: Array[int] = [6, 7, 8, 9, 10]
const DAILY_SIZE := 8

var stats := StatsManager.new()
var sfx: SoundManager

var current_screen: int = Screen.TITLE
var current_mode: int = GameMode.FREE
var current_size: int = 8
var current_stage_id: int = 1
var current_daily_key: String = ""

var elapsed_time: float = 0.0
var timer_running: bool = false
var mistakes_this_game: int = 0
var is_generating: bool = false
var gen_task_id: int = -1
var gen_result: Dictionary = {}
var title_anim_time: float = 0.0

var tex_mole_happy: Texture2D
var tex_mole_panic: Texture2D
var tex_mole_sil: Texture2D

var title_view: Control
var stages_view: Control
var game_view: Control
var loading_overlay: ColorRect
var modal_layer: Control

var title_mole_rect: TextureRect
var title_daily_btn: Button
var title_free_btn: Button
var title_free_size_btn: Button
var title_stage_btn: Button

var stages_progress_lbl: Label
var stages_list_vbox: VBoxContainer

var board_view: BoardView
var mode_btn: Button
var timer_label: Label
var mistake_badge: PanelContainer
var mistake_label: Label
var undo_btn: Button
var clear_x_btn: Button
var auto_x_btn: Button
var new_board_btn: Button
var indicator_hbox: HBoxContainer


func _ready() -> void:
	stats.load_data()
	current_size = int(stats.get_setting("last_size", 8))
	if not AVAILABLE_SIZES.has(current_size):
		current_size = 8

	sfx = SoundManager.new()
	sfx.enabled = bool(stats.get_setting("sfx", true))
	add_child(sfx)

	tex_mole_happy = load("res://assets/mole_happy.png")
	tex_mole_panic = load("res://assets/mole_panic.png")
	tex_mole_sil = load("res://assets/mole_silhouette.png")

	_apply_cozy_theme()
	_build_root_ui()
	_refresh_title_ui()
	_switch_screen(Screen.TITLE, false)


func _process(delta: float) -> void:
	if current_screen == Screen.TITLE and title_mole_rect != null:
		title_anim_time += delta
		var bob: float = sin(title_anim_time * 3.2) * 6.0
		title_mole_rect.position.y = bob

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
		if current_screen == Screen.GAME and board_view != null and not board_view.is_solved and not is_generating and modal_layer.get_child_count() == 0:
			timer_running = true
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if modal_layer.get_child_count() > 0:
			_close_modals()
		elif current_screen == Screen.GAME:
			_go_to_title()
		elif current_screen == Screen.STAGES:
			_go_to_title()


func _apply_cozy_theme() -> void:
	var t := Theme.new()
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


func _make_pill_style(bg: Color, radius: int = 18, shadow: bool = true, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if shadow:
		sb.shadow_color = Color(0.28, 0.18, 0.12, 0.11)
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
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_build_title_view()
	_build_stages_view()
	_build_game_view()

	loading_overlay = ColorRect.new()
	loading_overlay.color = Color(0.98, 0.96, 0.93, 0.85)
	loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_overlay.visible = false
	add_child(loading_overlay)

	var load_lbl := Label.new()
	load_lbl.text = "モグラの巣をほっています..."
	load_lbl.set_anchors_preset(Control.PRESET_CENTER)
	load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	load_lbl.add_theme_font_size_override("font_size", 20)
	load_lbl.add_theme_color_override("font_color", TEXT_DARK)
	loading_overlay.add_child(load_lbl)

	modal_layer = Control.new()
	modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(modal_layer)


# ==============================================================================
# SCREEN 1: TITLE (HOME)
# ==============================================================================
func _build_title_view() -> void:
	title_view = Control.new()
	title_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_view)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 42)
	title_view.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	var top_sp := Control.new()
	top_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_sp.size_flags_stretch_ratio = 0.45
	vbox.add_child(top_sp)

	var hero_center := CenterContainer.new()
	vbox.add_child(hero_center)

	var hero_box := Control.new()
	hero_box.custom_minimum_size = Vector2(150, 150)
	hero_center.add_child(hero_box)

	title_mole_rect = TextureRect.new()
	title_mole_rect.texture = tex_mole_happy
	title_mole_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_mole_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_mole_rect.custom_minimum_size = Vector2(150, 150)
	title_mole_rect.size = Vector2(150, 150)
	hero_box.add_child(title_mole_rect)

	var logo_vbox := VBoxContainer.new()
	logo_vbox.add_theme_constant_override("separation", 4)
	vbox.add_child(logo_vbox)

	var jp_title := Label.new()
	jp_title.text = "モグドク"
	jp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jp_title.add_theme_font_size_override("font_size", 44)
	jp_title.add_theme_color_override("font_color", TEXT_DARK)
	logo_vbox.add_child(jp_title)

	var en_sub := Label.new()
	en_sub.text = "MOGUDOKU  —  もぐらロジックパズル"
	en_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	en_sub.add_theme_font_size_override("font_size", 14)
	en_sub.add_theme_color_override("font_color", TEXT_MUTED)
	logo_vbox.add_child(en_sub)

	var mid_sp := Control.new()
	mid_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_sp.size_flags_stretch_ratio = 0.35
	vbox.add_child(mid_sp)

	var free_row := HBoxContainer.new()
	free_row.add_theme_constant_override("separation", 10)
	vbox.add_child(free_row)

	title_free_btn = Button.new()
	title_free_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_free_btn.custom_minimum_size = Vector2(0, 68)
	title_free_btn.add_theme_font_size_override("font_size", 20)
	_style_button(title_free_btn, ACCENT_BROWN, Color.WHITE, 22)
	title_free_btn.pressed.connect(func():
		sfx.play("ui_click")
		_start_free_game(current_size)
	)
	free_row.add_child(title_free_btn)

	title_free_size_btn = Button.new()
	title_free_size_btn.custom_minimum_size = Vector2(96, 68)
	title_free_size_btn.add_theme_font_size_override("font_size", 17)
	_style_button(title_free_size_btn, CARD_COLOR, TEXT_DARK, 22)
	title_free_size_btn.pressed.connect(func():
		sfx.play("ui_click")
		_show_size_modal(false)
	)
	free_row.add_child(title_free_size_btn)

	title_stage_btn = Button.new()
	title_stage_btn.custom_minimum_size = Vector2(0, 62)
	title_stage_btn.add_theme_font_size_override("font_size", 18)
	_style_button(title_stage_btn, CARD_COLOR, TEXT_DARK, 20)
	title_stage_btn.pressed.connect(func():
		sfx.play("ui_click")
		_open_stages_screen()
	)
	vbox.add_child(title_stage_btn)

	title_daily_btn = Button.new()
	title_daily_btn.custom_minimum_size = Vector2(0, 62)
	title_daily_btn.add_theme_font_size_override("font_size", 17)
	title_daily_btn.pressed.connect(func():
		sfx.play("ui_click")
		_start_daily_game()
	)
	vbox.add_child(title_daily_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 12)
	vbox.add_child(sub_row)

	var stats_btn := Button.new()
	stats_btn.text = "マイ記録"
	stats_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_btn.custom_minimum_size = Vector2(0, 52)
	stats_btn.add_theme_font_size_override("font_size", 16)
	_style_button(stats_btn, ACCENT_SOFT, TEXT_DARK, 18)
	stats_btn.pressed.connect(func():
		sfx.play("ui_click")
		_show_stats_modal()
	)
	sub_row.add_child(stats_btn)

	var settings_btn := Button.new()
	settings_btn.text = "設定"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.custom_minimum_size = Vector2(0, 52)
	settings_btn.add_theme_font_size_override("font_size", 16)
	_style_button(settings_btn, ACCENT_SOFT, TEXT_DARK, 18)
	settings_btn.pressed.connect(func():
		sfx.play("ui_click")
		_show_settings_modal()
	)
	sub_row.add_child(settings_btn)

	var bot_sp := Control.new()
	bot_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_sp.size_flags_stretch_ratio = 0.25
	vbox.add_child(bot_sp)


func _refresh_title_ui() -> void:
	title_free_btn.text = "フリープレイ (%d×%d)" % [current_size, current_size]
	title_free_size_btn.text = "%d×%d ▾" % [current_size, current_size]

	var cleared_cnt: int = stats.get_stages_cleared_count()
	title_stage_btn.text = "ステージモード   （%d / %d クリア）" % [cleared_cnt, StatsManager.TOTAL_STAGES]

	var today_disp: String = StatsManager.get_today_display()
	if stats.is_today_daily_cleared():
		var rec: Dictionary = stats.get_daily_record(StatsManager.get_today_key())
		title_daily_btn.text = "★ デイリー (%s) クリア済  %s" % [today_disp, StatsManager.format_time(float(rec.get("time", -1.0)))]
		_style_button(title_daily_btn, ACCENT_GREEN, Color.WHITE, 20)
	else:
		title_daily_btn.text = "今日のデイリー (%s)  ・  8×8" % today_disp
		_style_button(title_daily_btn, ACCENT_ORANGE, Color.WHITE, 20)


# ==============================================================================
# SCREEN 2: STAGE SELECT
# ==============================================================================
func _build_stages_view() -> void:
	stages_view = Control.new()
	stages_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	stages_view.visible = false
	add_child(stages_view)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 44)
	margin.add_theme_constant_override("margin_bottom", 24)
	stages_view.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var back_btn := Button.new()
	back_btn.text = "← もどる"
	back_btn.custom_minimum_size = Vector2(104, 44)
	back_btn.add_theme_font_size_override("font_size", 15)
	_style_button(back_btn, CARD_COLOR, TEXT_DARK, 22)
	back_btn.pressed.connect(func():
		sfx.play("ui_click")
		_go_to_title()
	)
	header.add_child(back_btn)

	stages_progress_lbl = Label.new()
	stages_progress_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stages_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stages_progress_lbl.add_theme_font_size_override("font_size", 20)
	stages_progress_lbl.add_theme_color_override("font_color", TEXT_DARK)
	header.add_child(stages_progress_lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(104, 44)
	header.add_child(spacer)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	stages_list_vbox = VBoxContainer.new()
	stages_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stages_list_vbox.add_theme_constant_override("separation", 18)
	scroll.add_child(stages_list_vbox)


func _open_stages_screen() -> void:
	_rebuild_stages_grid()
	_switch_screen(Screen.STAGES, true)


func _rebuild_stages_grid() -> void:
	for ch in stages_list_vbox.get_children():
		ch.queue_free()

	var cleared_cnt: int = stats.get_stages_cleared_count()
	stages_progress_lbl.text = "ステージ選択 (%d / %d)" % [cleared_cnt, StatsManager.TOTAL_STAGES]

	var sections: Array = [
		{"title": "にゅうもん  6×6", "start": 1, "end": 6, "color": Color("#A7D7A2")},
		{"title": "しょきゅう  7×7", "start": 7, "end": 12, "color": Color("#8ECAE6")},
		{"title": "ちゅうきゅう  8×8", "start": 13, "end": 18, "color": Color("#F6D67E")},
		{"title": "じょうきゅう  9×9", "start": 19, "end": 24, "color": Color("#F8BA8B")},
		{"title": "たつじん  10×10", "start": 25, "end": 30, "color": Color("#F6B6C0")},
	]

	for sec_var in sections:
		var sec: Dictionary = sec_var
		var sec_box := VBoxContainer.new()
		sec_box.add_theme_constant_override("separation", 10)
		stages_list_vbox.add_child(sec_box)

		var sec_lbl := Label.new()
		sec_lbl.text = str(sec["title"])
		sec_lbl.add_theme_font_size_override("font_size", 16)
		sec_lbl.add_theme_color_override("font_color", TEXT_MUTED)
		sec_box.add_child(sec_lbl)

		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		sec_box.add_child(grid)

		var start_id: int = int(sec["start"])
		var end_id: int = int(sec["end"])
		var badge_col: Color = sec["color"]

		for sid in range(start_id, end_id + 1):
			var rec: Dictionary = stats.get_stage_record(sid)
			var is_cleared: bool = not rec.is_empty()
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 74)
			btn.add_theme_font_size_override("font_size", 15)

			if is_cleared:
				var star: String = "★ " if bool(rec.get("no_mistake", false)) else "✓ "
				var t_str: String = StatsManager.format_time(float(rec.get("best_time", -1.0)))
				btn.text = "%sStage %d\n%s" % [star, sid, t_str]
				_style_button(btn, badge_col.lightened(0.45), TEXT_DARK, 16, badge_col.darkened(0.1), 2)
			else:
				btn.text = "Stage %d\n未クリア" % sid
				_style_button(btn, CARD_COLOR, TEXT_MUTED, 16)

			var stage_num: int = sid
			btn.pressed.connect(func():
				sfx.play("ui_click")
				_start_stage_game(stage_num)
			)
			grid.add_child(btn)


# ==============================================================================
# SCREEN 3: GAMEPLAY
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
	margin.add_theme_constant_override("margin_top", 44)
	margin.add_theme_constant_override("margin_bottom", 30)
	game_view.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 13)
	margin.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	var home_btn := Button.new()
	home_btn.text = "←"
	home_btn.custom_minimum_size = Vector2(48, 44)
	home_btn.add_theme_font_size_override("font_size", 20)
	_style_button(home_btn, CARD_COLOR, TEXT_DARK, 22)
	home_btn.pressed.connect(func():
		sfx.play("ui_click")
		if current_mode == GameMode.STAGE:
			_open_stages_screen()
		else:
			_go_to_title()
	)
	header.add_child(home_btn)

	mode_btn = Button.new()
	mode_btn.text = "8×8 ▾"
	mode_btn.custom_minimum_size = Vector2(96, 44)
	mode_btn.add_theme_font_size_override("font_size", 15)
	_style_button(mode_btn, CARD_COLOR, TEXT_DARK, 22)
	mode_btn.pressed.connect(func():
		sfx.play("ui_click")
		if current_mode == GameMode.FREE:
			_show_size_modal(true)
		elif current_mode == GameMode.STAGE:
			_open_stages_screen()
	)
	header.add_child(mode_btn)

	var timer_wrap := PanelContainer.new()
	timer_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timer_wrap.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 22, true))
	header.add_child(timer_wrap)

	timer_label = Label.new()
	timer_label.text = "00:00.0"
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_size_override("font_size", 22)
	timer_label.add_theme_color_override("font_color", TEXT_DARK)
	timer_wrap.add_child(timer_label)

	mistake_badge = PanelContainer.new()
	mistake_badge.custom_minimum_size = Vector2(68, 44)
	mistake_badge.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 22, true))
	header.add_child(mistake_badge)

	mistake_label = Label.new()
	mistake_label.text = "✕ 0"
	mistake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mistake_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mistake_label.add_theme_font_size_override("font_size", 17)
	mistake_label.add_theme_color_override("font_color", TEXT_MUTED)
	mistake_badge.add_child(mistake_label)

	var settings_btn := Button.new()
	settings_btn.text = "⚙"
	settings_btn.custom_minimum_size = Vector2(48, 44)
	settings_btn.add_theme_font_size_override("font_size", 20)
	_style_button(settings_btn, CARD_COLOR, TEXT_DARK, 22)
	settings_btn.pressed.connect(func():
		sfx.play("ui_click")
		_show_settings_modal()
	)
	header.add_child(settings_btn)

	# Rule Sub-bar
	var hint_bar := PanelContainer.new()
	hint_bar.add_theme_stylebox_override("panel", _make_pill_style(ACCENT_SOFT, 14, false))
	vbox.add_child(hint_bar)

	var hint_lbl := Label.new()
	hint_lbl.text = "1色に1匹 ・ 行と列に1匹ずつ ・ 隣り合わせ不可（斜めも×）"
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

	# Board Card
	var board_outer := CenterContainer.new()
	board_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(board_outer)

	var board_card := PanelContainer.new()
	board_card.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 20, true))
	board_outer.add_child(board_card)

	board_view = BoardView.new()
	board_view.custom_minimum_size = Vector2(468, 468)
	board_view.auto_x_enabled = bool(stats.get_setting("auto_x", false))
	board_view.haptics_enabled = bool(stats.get_setting("haptics", true))
	board_view.state_changed.connect(_on_board_state_changed)
	board_view.mistake_occurred.connect(_on_mistake_occurred)
	board_view.correct_mole_placed.connect(_on_correct_mole_placed)
	board_view.puzzle_solved.connect(_on_puzzle_solved)
	board_view.sfx_requested.connect(func(sname: String, jitter: float): sfx.play(sname, jitter))
	board_card.add_child(board_view)

	# Operation Hint
	var op_hint := Label.new()
	op_hint.text = "タップ / なぞる：×印   ｜   長押し：モグラを引っこ抜く"
	op_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	op_hint.add_theme_font_size_override("font_size", 13)
	op_hint.add_theme_color_override("font_color", TEXT_MUTED)
	vbox.add_child(op_hint)

	# Footer (4 compact action buttons)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	vbox.add_child(footer)

	undo_btn = Button.new()
	undo_btn.text = "↩ 戻す"
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.custom_minimum_size = Vector2(0, 54)
	undo_btn.add_theme_font_size_override("font_size", 14)
	_style_button(undo_btn, CARD_COLOR, TEXT_DARK, 16)
	undo_btn.pressed.connect(_on_undo_pressed)
	footer.add_child(undo_btn)

	clear_x_btn = Button.new()
	clear_x_btn.text = "×クリア"
	clear_x_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_x_btn.custom_minimum_size = Vector2(0, 54)
	clear_x_btn.add_theme_font_size_override("font_size", 14)
	_style_button(clear_x_btn, CARD_COLOR, TEXT_DARK, 16)
	clear_x_btn.pressed.connect(func():
		if board_view.clear_normal_crosses():
			undo_btn.disabled = not board_view.can_undo()
	)
	footer.add_child(clear_x_btn)

	auto_x_btn = Button.new()
	auto_x_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_x_btn.custom_minimum_size = Vector2(0, 54)
	auto_x_btn.add_theme_font_size_override("font_size", 14)
	auto_x_btn.pressed.connect(func():
		sfx.play("ui_click")
		_on_toggle_auto_x()
	)
	footer.add_child(auto_x_btn)
	_refresh_auto_x_button()

	new_board_btn = Button.new()
	new_board_btn.text = "新規"
	new_board_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_board_btn.custom_minimum_size = Vector2(0, 54)
	new_board_btn.add_theme_font_size_override("font_size", 14)
	_style_button(new_board_btn, ACCENT_BROWN, Color.WHITE, 16)
	new_board_btn.pressed.connect(func():
		sfx.play("ui_click")
		_restart_current_mode()
	)
	footer.add_child(new_board_btn)


# ==============================================================================
# NAVIGATION & GAME LAUNCH
# ==============================================================================
func _switch_screen(target: int, animate: bool = true) -> void:
	_close_modals()
	current_screen = target
	if target != Screen.GAME:
		timer_running = false

	var views: Dictionary = {
		Screen.TITLE: title_view,
		Screen.STAGES: stages_view,
		Screen.GAME: game_view,
	}
	for k: int in views.keys():
		var v: Control = views[k]
		if k == target:
			v.visible = true
			if animate:
				v.modulate.a = 0.0
				v.position.y = 14.0
				var tw := create_tween().set_parallel(true)
				tw.tween_property(v, "modulate:a", 1.0, 0.20).set_ease(Tween.EASE_OUT)
				tw.tween_property(v, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				v.modulate.a = 1.0
				v.position.y = 0.0
		else:
			v.visible = false


func _go_to_title() -> void:
	_refresh_title_ui()
	_switch_screen(Screen.TITLE, true)


func _start_free_game(n: int) -> void:
	current_mode = GameMode.FREE
	current_size = n
	stats.set_setting("last_size", n)
	mode_btn.text = "%d×%d ▾" % [n, n]
	new_board_btn.text = "新規"
	_switch_screen(Screen.GAME, true)
	_launch_generation(n, 0)


func _start_stage_game(stage_id: int) -> void:
	current_mode = GameMode.STAGE
	current_stage_id = clampi(stage_id, 1, StatsManager.TOTAL_STAGES)
	var n: int = StatsManager.get_stage_size(current_stage_id)
	var seed_val: int = StatsManager.get_stage_seed(current_stage_id)
	mode_btn.text = "Stage %d" % current_stage_id
	new_board_btn.text = "やり直す"
	_switch_screen(Screen.GAME, true)
	_launch_generation(n, seed_val)


func _start_daily_game() -> void:
	current_mode = GameMode.DAILY
	current_daily_key = StatsManager.get_today_key()
	var seed_val: int = StatsManager.get_today_seed()
	mode_btn.text = "デイリー"
	new_board_btn.text = "やり直す"
	_switch_screen(Screen.GAME, true)
	_launch_generation(DAILY_SIZE, seed_val)


func _restart_current_mode() -> void:
	if current_mode == GameMode.FREE:
		_launch_generation(current_size, 0)
	elif current_mode == GameMode.STAGE:
		_launch_generation(StatsManager.get_stage_size(current_stage_id), StatsManager.get_stage_seed(current_stage_id))
	else:
		_launch_generation(DAILY_SIZE, StatsManager.get_today_seed())


func _launch_generation(n: int, seed_val: int) -> void:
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
	gen_task_id = WorkerThreadPool.add_task(func():
		gen_result = BoardGenerator.generate(n, seed_val)
	)


func _on_board_generated(puzzle: Dictionary) -> void:
	board_view.setup_board(puzzle)
	_rebuild_indicators(int(puzzle["size"]))
	undo_btn.disabled = true
	timer_running = true


func _rebuild_indicators(n: int) -> void:
	for ch in indicator_hbox.get_children():
		ch.queue_free()

	var icon_sz: int = 34 if n <= 8 else 28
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
		tex_rect.modulate = BoardView.PALETTE[i % BoardView.PALETTE.size()]
		slot.add_child(tex_rect)

		var dot := ColorRect.new()
		dot.name = "Dot"
		dot.color = BoardView.PALETTE[i % BoardView.PALETTE.size()]
		dot.size = Vector2(9, 9)
		dot.position = Vector2(icon_sz - 9, icon_sz - 7)
		dot.visible = false
		slot.add_child(dot)

		indicator_hbox.add_child(slot)


func _on_board_state_changed(region_status: Array) -> void:
	undo_btn.disabled = not board_view.can_undo()
	var slots: Array[Node] = indicator_hbox.get_children()
	for i in range(mini(slots.size(), region_status.size())):
		var tex_rect := slots[i].get_node("Icon") as TextureRect
		var dot := slots[i].get_node("Dot") as ColorRect
		var st: int = int(region_status[i])
		if st == 0:
			tex_rect.texture = tex_mole_sil
			tex_rect.modulate = BoardView.PALETTE[i % BoardView.PALETTE.size()]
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
	mistake_label.text = "✕ %d" % mistakes_this_game
	if mistakes_this_game == 0:
		mistake_badge.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 22, true))
		mistake_label.add_theme_color_override("font_color", TEXT_MUTED)
	else:
		mistake_badge.add_theme_stylebox_override("panel", _make_pill_style(ACCENT_RED, 22, true))
		mistake_label.add_theme_color_override("font_color", Color.WHITE)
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


func _on_undo_pressed() -> void:
	board_view.undo()
	undo_btn.disabled = not board_view.can_undo()


func _on_toggle_auto_x() -> void:
	var next_val: bool = not board_view.auto_x_enabled
	board_view.auto_x_enabled = next_val
	stats.set_setting("auto_x", next_val)
	_refresh_auto_x_button()


func _refresh_auto_x_button() -> void:
	if board_view.auto_x_enabled:
		auto_x_btn.text = "オート×: ON"
		_style_button(auto_x_btn, ACCENT_GREEN, Color.WHITE, 16)
	else:
		auto_x_btn.text = "オート×: OFF"
		_style_button(auto_x_btn, CARD_COLOR, TEXT_MUTED, 16)


func _on_puzzle_solved() -> void:
	timer_running = false
	var summary: Dictionary = {}
	if current_mode == GameMode.FREE:
		summary = stats.record_free_clear(current_size, elapsed_time, mistakes_this_game)
	elif current_mode == GameMode.STAGE:
		summary = stats.record_stage_clear(current_stage_id, elapsed_time, mistakes_this_game)
	else:
		summary = stats.record_daily_clear(current_daily_key, elapsed_time, mistakes_this_game)

	await get_tree().create_timer(0.85).timeout
	_show_clear_modal(summary)


# ==============================================================================
# MODALS
# ==============================================================================
func _close_modals() -> void:
	for ch in modal_layer.get_children():
		ch.queue_free()
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if current_screen == Screen.GAME and board_view != null and not board_view.is_solved and not is_generating:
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
	card.custom_minimum_size = Vector2(436, 0)
	var sb: StyleBoxFlat = _make_pill_style(BG_COLOR, 26, true, ACCENT_SOFT, 2)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	card.scale = Vector2(0.88, 0.88)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.16)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 13)
	card.add_child(vbox)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", TEXT_DARK)
	vbox.add_child(title)

	return vbox


func _show_size_modal(start_immediately: bool) -> void:
	var vbox: VBoxContainer = _create_modal_shell("盤面サイズをえらぶ")
	for sz: int in AVAILABLE_SIZES:
		var st: Dictionary = stats.get_size_stats(sz)
		var best_str: String = StatsManager.format_time(float(st.get("best_time", -1.0)))
		var clears: int = int(st.get("clears", 0))
		var btn := Button.new()
		btn.text = "%d × %d   （ベスト %s ／ %d勝）" % [sz, sz, best_str, clears]
		btn.custom_minimum_size = Vector2(0, 52)
		btn.add_theme_font_size_override("font_size", 16)
		if sz == current_size:
			_style_button(btn, ACCENT_BROWN, Color.WHITE, 16)
		else:
			_style_button(btn, CARD_COLOR, TEXT_DARK, 16)
		var chosen_sz: int = sz
		btn.pressed.connect(func():
			sfx.play("ui_click")
			current_size = chosen_sz
			stats.set_setting("last_size", chosen_sz)
			if start_immediately:
				_start_free_game(chosen_sz)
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


func _show_clear_modal(summary: Dictionary) -> void:
	var heading: String = "クリア！"
	if current_mode == GameMode.STAGE:
		heading = "Stage %d クリア！" % current_stage_id
	elif current_mode == GameMode.DAILY:
		heading = "デイリー (%s) クリア！" % StatsManager.get_today_display()

	var vbox: VBoxContainer = _create_modal_shell(heading, false)

	var time_lbl := Label.new()
	time_lbl.text = StatsManager.format_time(elapsed_time)
	time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_lbl.add_theme_font_size_override("font_size", 42)
	time_lbl.add_theme_color_override("font_color", ACCENT_BROWN)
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
		d_lbl.text = "ミス回数: %d回   ｜   ステージ進捗: %d / %d" % [
			mistakes_this_game,
			int(summary.get("cleared_count", 0)),
			StatsManager.TOTAL_STAGES
		]
	else:
		d_lbl.text = "ミス回数: %d回   ｜   デイリー累計: %d日クリア" % [
			mistakes_this_game,
			int(summary.get("total_daily", 0))
		]
	detail_panel.add_child(d_lbl)

	if current_mode == GameMode.FREE:
		var next_btn := Button.new()
		next_btn.text = "もう一問あそぶ (%d×%d)" % [current_size, current_size]
		next_btn.custom_minimum_size = Vector2(0, 54)
		next_btn.add_theme_font_size_override("font_size", 18)
		_style_button(next_btn, ACCENT_BROWN, Color.WHITE, 18)
		next_btn.pressed.connect(func():
			sfx.play("ui_click")
			_start_free_game(current_size)
		)
		vbox.add_child(next_btn)
	elif current_mode == GameMode.STAGE and current_stage_id < StatsManager.TOTAL_STAGES:
		var next_st_btn := Button.new()
		next_st_btn.text = "次のステージへ (Stage %d)" % (current_stage_id + 1)
		next_st_btn.custom_minimum_size = Vector2(0, 54)
		next_st_btn.add_theme_font_size_override("font_size", 18)
		_style_button(next_st_btn, ACCENT_BROWN, Color.WHITE, 18)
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
	var vbox: VBoxContainer = _create_modal_shell("マイ記録（ローカル保存）")

	var summary_panel := PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", _make_pill_style(ACCENT_SOFT, 14, false))
	vbox.add_child(summary_panel)

	var sum_lbl := Label.new()
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sum_lbl.add_theme_font_size_override("font_size", 14)
	sum_lbl.add_theme_color_override("font_color", TEXT_DARK)
	sum_lbl.text = "ステージ: %d / %d クリア   ｜   デイリー累計: %d日" % [
		stats.get_stages_cleared_count(),
		StatsManager.TOTAL_STAGES,
		stats.get_daily_total_clears()
	]
	summary_panel.add_child(sum_lbl)

	for sz: int in AVAILABLE_SIZES:
		var st: Dictionary = stats.get_size_stats(sz)
		var avg: float = stats.get_average_recent(sz)
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_pill_style(CARD_COLOR, 14, false))
		vbox.add_child(row_panel)

		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", TEXT_DARK)
		lbl.text = "%d×%d   最速: %s  /  平均: %s  /  %d勝" % [
			sz, sz,
			StatsManager.format_time(float(st.get("best_time", -1.0))),
			StatsManager.format_time(avg),
			int(st.get("clears", 0))
		]
		row_panel.add_child(lbl)

	var close_btn := Button.new()
	close_btn.text = "とじる"
	close_btn.custom_minimum_size = Vector2(0, 46)
	_style_button(close_btn, ACCENT_BROWN, Color.WHITE, 16)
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
		ax_btn.text = "オート×（自動マーキング）: %s" % ("ON" if board_view.auto_x_enabled else "OFF")
		_style_button(ax_btn, ACCENT_GREEN if board_view.auto_x_enabled else CARD_COLOR, Color.WHITE if board_view.auto_x_enabled else TEXT_DARK, 16)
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
		hap_btn.text = "バイブレーション: %s" % ("ON" if board_view.haptics_enabled else "OFF")
		_style_button(hap_btn, ACCENT_GREEN if board_view.haptics_enabled else CARD_COLOR, Color.WHITE if board_view.haptics_enabled else TEXT_DARK, 16)
	update_hap.call()
	hap_btn.pressed.connect(func():
		sfx.play("ui_click")
		board_view.haptics_enabled = not board_view.haptics_enabled
		stats.set_setting("haptics", board_view.haptics_enabled)
		update_hap.call()
	)
	vbox.add_child(hap_btn)

	var guide := Label.new()
	guide.text = "【操作方法】\n・タップ / スワイプ：×印のON/OFF\n・長押し：モグラを引っこ抜く / 穴にしまう\n・×クリア：通常の白×だけを一括消去（戻す対応）"
	guide.add_theme_font_size_override("font_size", 13)
	guide.add_theme_color_override("font_color", TEXT_MUTED)
	vbox.add_child(guide)

	var close_btn := Button.new()
	close_btn.text = "とじる"
	close_btn.custom_minimum_size = Vector2(0, 46)
	_style_button(close_btn, ACCENT_BROWN, Color.WHITE, 16)
	close_btn.pressed.connect(func():
		sfx.play("ui_click")
		_close_modals()
	)
	vbox.add_child(close_btn)
