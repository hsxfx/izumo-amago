class_name TitleScreen
extends Control

signal start_requested
signal help_requested
signal settings_requested

var _bg: TextureRect
var _shade: ColorRect
var _title: Label
var _subtitle: Label
var _kicker: Label
var _rule: ColorRect
var _menu: VBoxContainer
var _start: Button
var _help: Button
var _settings: Button
var _speed_row: HBoxContainer
var _speed_label: Label
var _speed_btns: Dictionary = {}


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = TextureRect.new()
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.03, 0.03, 0.04, 0.28)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_kicker = AdvTheme.label("一八八一年　伦敦", 16, AdvTheme.VERMILLION, false, true)
	add_child(_kicker)
	_title = AdvTheme.label("雾都暗蚀", 68, AdvTheme.PAPER, false, true)
	_title.add_theme_font_override("font", AdvTheme.ensure_serif())
	add_child(_title)
	_rule = ColorRect.new()
	_rule.color = Color(0.72, 0.28, 0.18, 0.95)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rule)
	_subtitle = AdvTheme.label("绯烬共犯", 22, AdvTheme.GOLD_SOFT)
	add_child(_subtitle)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_menu)
	_start = _menu_button("开始", func(): start_requested.emit())
	_help = _menu_button("说明", func(): help_requested.emit())
	_settings = _menu_button("设置", func(): settings_requested.emit())
	_menu.add_child(_start)
	_menu.add_child(_help)
	_menu.add_child(_settings)
	_speed_row = HBoxContainer.new()
	_speed_row.add_theme_constant_override("separation", 8)
	_speed_row.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_speed_row)
	_speed_label = AdvTheme.label("文字速度", 16, AdvTheme.PAPER_DIM, false, true)
	_speed_row.add_child(_speed_label)
	for speed in ["慢", "中", "快"]:
		var btn := _speed_button(speed)
		_speed_btns[speed] = btn
		_speed_row.add_child(btn)
	sync_speed()
	resized.connect(_layout)


func set_background(path: String) -> void:
	if path != "" and (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
		_bg.texture = load(path)


func set_scene_title(text: String) -> void:
	if text != "":
		_subtitle.text = text


func set_portrait(portrait: bool) -> void:
	_title.add_theme_font_size_override("font_size", 52 if portrait else 72)
	sync_speed()
	_layout()


func sync_speed() -> void:
	for speed in _speed_btns.keys():
		var btn: Button = _speed_btns[speed]
		var on := str(speed) == Game.text_speed
		btn.add_theme_color_override("font_color", AdvTheme.GOLD_SOFT if on else AdvTheme.PAPER)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.28, 0.14, 0.10, 0.94) if on else Color(0.08, 0.06, 0.06, 0.82)
		style.border_color = AdvTheme.GOLD_SOFT if on else Color(0.78, 0.64, 0.38, 0.7)
		style.set_border_width_all(1)
		style.border_width_bottom = 2 if on else 1
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		var hover := style.duplicate()
		hover.bg_color = Color(0.22, 0.13, 0.10, 0.96)
		hover.border_color = AdvTheme.GOLD_SOFT
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)


func _menu_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(220, 52)
	b.add_theme_font_override("font", AdvTheme.ensure_bold())
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", AdvTheme.PAPER)
	b.add_theme_color_override("font_hover_color", AdvTheme.GOLD_SOFT)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.06, 0.06, 0.82)
	normal.border_color = Color(0.78, 0.64, 0.38, 0.8)
	normal.set_border_width_all(1)
	normal.border_width_left = 3
	normal.content_margin_left = 22
	normal.content_margin_right = 22
	var hover := normal.duplicate()
	hover.bg_color = Color(0.20, 0.12, 0.10, 0.92)
	hover.border_color = AdvTheme.GOLD_SOFT
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(cb)
	return b


func _speed_button(speed: String) -> Button:
	var b := Button.new()
	b.text = speed
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(52, 36)
	b.add_theme_font_override("font", AdvTheme.ensure_bold())
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func():
		Game.set_text_speed(speed)
		sync_speed()
	)
	return b


func _layout() -> void:
	if size.x <= 1.0:
		return
	var portrait := size.y > size.x
	if portrait:
		_kicker.position = Vector2(28, size.y - 430)
		_title.position = Vector2(26, size.y - 400)
		_rule.position = Vector2(30, size.y - 326)
		_rule.size = Vector2(72, 3)
		_subtitle.position = Vector2(28, size.y - 312)
		_menu.position = Vector2(28, size.y - 292)
		_speed_row.position = Vector2(28, size.y - 88)
	else:
		_kicker.position = Vector2(84, size.y * 0.26)
		_title.position = Vector2(80, size.y * 0.30)
		_rule.position = Vector2(86, size.y * 0.30 + 92)
		_rule.size = Vector2(88, 3)
		_subtitle.position = Vector2(84, size.y * 0.30 + 108)
		_menu.position = Vector2(84, size.y * 0.30 + 168)
		_speed_row.position = Vector2(84, size.y * 0.30 + 312)
	_menu.size = Vector2(240, 190)
	_speed_row.size = Vector2(280, 40)
	_title.size = Vector2(size.x * 0.7, 90)
	_subtitle.size = Vector2(size.x * 0.7, 36)
	_kicker.size = Vector2(size.x * 0.6, 28)
