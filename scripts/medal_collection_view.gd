class_name MedalCollectionView
extends Control

signal records_requested

const TEXT: Color = Color("#344935")
const MUTED: Color = Color("#667353")

var heading_font: Font = null
var scroll: ScrollContainer = null
var shelves: VBoxContainer = null
var total_label: Label = null
var atlas: Texture2D = null
var earned_material: ShaderMaterial = null
var locked_material: ShaderMaterial = null


func _ready() -> void:
	self.atlas = load("res://assets/medal_badges.png")
	var shader: Shader = load("res://assets/medal_badge.gdshader")
	self.earned_material = ShaderMaterial.new()
	self.earned_material.shader = shader
	self.earned_material.set_shader_parameter("earned", true)
	self.locked_material = ShaderMaterial.new()
	self.locked_material.shader = shader
	self.locked_material.set_shader_parameter("earned", false)
	var paper: Gradient = Gradient.new()
	paper.set_color(0, Color("#FDF3DB"))
	paper.set_color(1, Color("#E1EBC9"))
	var paper_texture: GradientTexture2D = GradientTexture2D.new()
	paper_texture.gradient = paper
	paper_texture.fill_to = Vector2(0.0, 1.0)
	var background: TextureRect = TextureRect.new()
	background.texture = paper_texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.add_child(background)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 30)
	self.add_child(margin)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 11)
	margin.add_child(stack)
	var header: HBoxContainer = HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 55)
	stack.add_child(header)
	var heading: Label = self._label("メダルコレクション", 27, TEXT, true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var records: Button = Button.new()
	records.text = "マイ記録"
	records.custom_minimum_size = Vector2(90, 42)
	records.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	records.add_theme_font_size_override("font_size", 14)
	records.add_theme_color_override("font_color", TEXT)
	records.add_theme_color_override("font_hover_color", TEXT)
	records.add_theme_color_override("font_pressed_color", TEXT)
	records.add_theme_stylebox_override("normal", _paper_style(Color("#FFF9E9"), Color("#D9C99F"), 15))
	records.add_theme_stylebox_override("hover", _paper_style(Color("#FFF1CA"), Color("#D9C99F"), 15))
	records.add_theme_stylebox_override("pressed", _paper_style(Color("#F8E5AD"), Color("#CBB67D"), 15))
	records.pressed.connect(func(): self.records_requested.emit())
	header.add_child(records)
	self.scroll = ScrollContainer.new()
	self.scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	self.scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	self.scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	stack.add_child(self.scroll)
	var body: VBoxContainer = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 17)
	self.scroll.add_child(body)
	body.add_child(self._build_showcase())
	self.shelves = VBoxContainer.new()
	self.shelves.add_theme_constant_override("separation", 13)
	body.add_child(self.shelves)
	var space: Control = Control.new()
	space.custom_minimum_size = Vector2(0, 7)
	body.add_child(space)


func refresh(groups: Dictionary, progress: Dictionary) -> void:
	for child in self.shelves.get_children():
		self.shelves.remove_child(child)
		child.queue_free()
	var total: int = 0
	for key in groups:
		var group = groups[key]
		var value: int = int(progress[key])
		var targets: Array[int] = StatsManager.get_medal_targets(key, value, 5)
		var earned: int = 0
		for target: int in targets:
			if target > value:
				break
			earned += 1
		total += earned
		var current_streak_key: String = str(group.get("current_key", ""))
		var current_streak: int = int(progress.get(current_streak_key, -1))
		var art_key: String = str(group.get("art", key))
		self.shelves.add_child(self._build_shelf(art_key, group, targets, value, earned, current_streak))
	self.total_label.text = "%d 枚" % [total]
	self.scroll.scroll_vertical = 0


func _build_showcase() -> Control:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = _paper_style(Color("#F9E2A2"), Color("#E1BE70"), 23)
	style.content_margin_left = 23
	style.content_margin_right = 16
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", style)
	var row: HBoxContainer = HBoxContainer.new()
	panel.add_child(row)
	var count: VBoxContainer = VBoxContainer.new()
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.alignment = BoxContainer.ALIGNMENT_CENTER
	count.add_theme_constant_override("separation", 0)
	row.add_child(count)
	count.add_child(self._label("あつめたメダル", 18, Color("#73572D"), true))
	self.total_label = self._label("", 55, Color("#5E4227"), true)
	count.add_child(self.total_label)
	var spot: Control = Control.new()
	spot.custom_minimum_size = Vector2(191, 150)
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.draw.connect(func() -> void:
		var center: Vector2 = spot.size * 0.5
		spot.draw_circle(center, 68.0, Color("#FFF1C7"), true, -1.0, true)
		_draw_glint(spot, center + Vector2(-80, -22), 9.0)
		_draw_glint(spot, center + Vector2(82, 24), 11.0)
		_draw_glint(spot, center + Vector2(69, -32), 6.0))
	row.add_child(spot)
	var art: TextureRect = self.make_badge_art("showcase")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.offset_top = 5
	art.offset_bottom = -4
	spot.add_child(art)
	return panel


static func _draw_glint(art: Control, center: Vector2, size: float) -> void:
	var points: PackedVector2Array = PackedVector2Array([center + Vector2(-size * 0.66, 0), center + Vector2(-size * 0.17, -size * 0.20), center + Vector2(0, -size), center + Vector2(size * 0.17, -size * 0.20), center + Vector2(size * 0.66, 0), center + Vector2(size * 0.17, size * 0.20), center + Vector2(0, size), center + Vector2(-size * 0.17, size * 0.20)])
	art.draw_colored_polygon(points, Color("#DBA24F"))


func _build_shelf(art_key: String, group: Dictionary, targets: Array, progress: int, earned: int, current_streak: int) -> Control:
	var shelf: VBoxContainer = VBoxContainer.new()
	shelf.add_theme_constant_override("separation", 4)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	header.tooltip_text = str(group["description"])
	shelf.add_child(header)
	var title: Label = self._label(str(group["title"]), 21, TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.accessibility_description = str(group["description"])
	header.add_child(title)
	var unit: String = str(group["unit"])
	if current_streak >= 0:
		header.add_child(self._label("現在 %d回" % [current_streak], 13, MUTED))
	var record: String = "最高 %d回" % [progress] if current_streak >= 0 else "%d%s" % [progress, unit]
	header.add_child(self._label(record, 16, TEXT, true))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 5)
	shelf.add_child(grid)
	var art: Texture2D = self._badge_texture(art_key)
	var columns: int = grid.columns
	var limit: int = mini(targets.size(), earned + columns - earned % columns)
	for i in range(0, limit):
		var goal: String = "%d%s" % [int(targets[i]), unit]
		grid.add_child(self._build_tile(goal, art, i < earned, i == earned))
	for i in range(limit, columns):
		var placeholder: Control = Control.new()
		placeholder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(placeholder)
	var rule: HSeparator = HSeparator.new()
	var line: StyleBoxLine = StyleBoxLine.new()
	line.color = Color("#C6CBA5")
	line.thickness = 1
	rule.add_theme_stylebox_override("separator", line)
	shelf.add_child(rule)
	return shelf


func _build_tile(goal: String, art: Texture2D, earned: bool, next: bool) -> Control:
	var tile: VBoxContainer = VBoxContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_constant_override("separation", -5)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge: TextureRect = self._badge_art(art, earned)
	badge.custom_minimum_size = Vector2(0, 82)
	tile.add_child(badge)
	var tag: PanelContainer = PanelContainer.new()
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag_fill: Color = Color("#F2F0DA")
	var tag_border: Color = Color("#CED2B4")
	var ink: Color = MUTED
	if earned:
		tag_fill = Color("#725233")
		tag_border = Color("#FFF0CC")
		ink = Color("#FFF7DA")
	elif next:
		tag_fill = Color("#FAE5AA")
		tag_border = Color("#D6AE61")
		ink = Color("#684B27")
	tag.add_theme_stylebox_override("panel", _paper_style(tag_fill, tag_border, 9))
	tile.add_child(tag)
	var label: Label = self._label(goal, 13, ink, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var state: String = "獲得済み" if earned else "次の目標" if next else "未獲得"
	label.accessibility_description = state
	tag.add_child(label)
	return tile


func _badge_texture(key: String) -> Texture2D:
	var region: Rect2 = (func():
		match key:
			"streak":
				return Rect2(23, 10, 374, 408)
			"no_mistake":
				return Rect2(422, 17, 401, 398)
			"clears":
				return Rect2(844, 27, 376, 381)
			"all_widths":
				return Rect2(21, 425, 389, 394)
			"daily":
				return Rect2(434, 428, 375, 377)
			"stars":
				return Rect2(835, 420, 398, 405)
			"moles":
				return Rect2(17, 826, 400, 408)
			"showcase":
				return Rect2(821, 826, 421, 411)
			_:
				return Rect2(442, 823, 357, 417)
	).call()
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = self.atlas
	texture.region = region
	texture.filter_clip = true
	return texture


func _badge_art(texture: Texture2D, earned: bool) -> TextureRect:
	var badge: TextureRect = TextureRect.new()
	badge.texture = texture
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.material = self.earned_material if earned else self.locked_material
	return badge


func make_badge_art(key: String) -> TextureRect:
	return self._badge_art(self._badge_texture(key), true)


func _label(text: String, size: int, color: Color, emphasis: bool = false) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if emphasis and self.heading_font != null:
		label.add_theme_font_override("font", self.heading_font)
	return label


static func _paper_style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style
