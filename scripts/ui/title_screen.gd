class_name TitleScreen
extends Control

signal start_requested
signal help_requested

var _bg: TextureRect
var _shade: ColorRect
var _title: Label
var _subtitle: Label
var _card: PanelContainer
var _column: VBoxContainer
var _spacer: Control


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
	_shade.color = Color(0.04, 0.05, 0.07, 0.42)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_column = VBoxContainer.new()
	_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	_spacer = Control.new()
	_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_spacer)

	_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.78)
	style.border_color = Color(0.72, 0.58, 0.34, 0.7)
	style.set_border_width_all(1)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 28
	style.content_margin_bottom = 26
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_column.add_child(_card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.add_child(col)
	col.add_child(AdvTheme.label("尼子", 16, AdvTheme.VERMILLION))
	_title = AdvTheme.label("出云尼子", 60, AdvTheme.PAPER)
	col.add_child(_title)
	_subtitle = AdvTheme.label("文明十八年元旦・月山雪夜", 20, AdvTheme.GOLD_SOFT)
	col.add_child(_subtitle)
	var start := AdvTheme.button("开始", func(): start_requested.emit())
	start.custom_minimum_size = Vector2(220, 52)
	col.add_child(start)
	col.add_child(AdvTheme.button("说明", func(): help_requested.emit()))
	resized.connect(_layout)


func set_background(path: String) -> void:
	if path != "" and (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
		_bg.texture = load(path)


func set_scene_title(text: String) -> void:
	if text != "":
		_subtitle.text = text


func set_portrait(portrait: bool) -> void:
	_title.add_theme_font_size_override("font_size", 46 if portrait else 60)
	_layout()


func _layout() -> void:
	if size.x <= 1.0:
		return
	var portrait := size.y > size.x
	var margin := 22.0 if portrait else 72.0
	_column.offset_left = margin
	_column.offset_right = -margin if portrait else -(size.x * 0.48)
	_column.offset_top = 24.0
	_column.offset_bottom = -32.0
	_spacer.visible = portrait
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.size_flags_vertical = Control.SIZE_SHRINK_END if portrait else Control.SIZE_SHRINK_CENTER
	_column.alignment = BoxContainer.ALIGNMENT_END if portrait else BoxContainer.ALIGNMENT_CENTER
