class_name TitleScreen
extends Control

signal start_requested
signal help_requested

var _bg: TextureRect
var _shade: ColorRect
var _title: Label
var _subtitle: Label
var _kicker: Label
var _rule: ColorRect
var _menu: VBoxContainer
var _start: Button
var _help: Button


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

	_kicker = AdvTheme.label("文明十八年　元旦", 16, AdvTheme.VERMILLION, false, true)
	add_child(_kicker)
	_title = AdvTheme.label("出云尼子", 72, AdvTheme.PAPER, false, true)
	_title.add_theme_font_override("font", AdvTheme.ensure_serif())
	add_child(_title)
	_rule = ColorRect.new()
	_rule.color = Color(0.72, 0.28, 0.18, 0.95)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rule)
	_subtitle = AdvTheme.label("月山雪夜", 22, AdvTheme.GOLD_SOFT)
	add_child(_subtitle)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_menu)
	_start = _menu_button("开始", func(): start_requested.emit())
	_help = _menu_button("说明", func(): help_requested.emit())
	_menu.add_child(_start)
	_menu.add_child(_help)
	resized.connect(_layout)


func set_background(path: String) -> void:
	if path != "" and (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
		_bg.texture = load(path)


func set_scene_title(text: String) -> void:
	if text != "":
		_subtitle.text = text


func set_portrait(portrait: bool) -> void:
	_title.add_theme_font_size_override("font_size", 52 if portrait else 72)
	_layout()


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


func _layout() -> void:
	if size.x <= 1.0:
		return
	var portrait := size.y > size.x
	if portrait:
		_kicker.position = Vector2(28, size.y - 340)
		_title.position = Vector2(26, size.y - 310)
		_rule.position = Vector2(30, size.y - 236)
		_rule.size = Vector2(72, 3)
		_subtitle.position = Vector2(28, size.y - 222)
		_menu.position = Vector2(28, size.y - 176)
	else:
		_kicker.position = Vector2(84, size.y * 0.28)
		_title.position = Vector2(80, size.y * 0.32)
		_rule.position = Vector2(86, size.y * 0.32 + 92)
		_rule.size = Vector2(88, 3)
		_subtitle.position = Vector2(84, size.y * 0.32 + 108)
		_menu.position = Vector2(84, size.y * 0.32 + 168)
	_menu.size = Vector2(240, 130)
	_title.size = Vector2(size.x * 0.7, 90)
	_subtitle.size = Vector2(size.x * 0.7, 36)
	_kicker.size = Vector2(size.x * 0.6, 28)
