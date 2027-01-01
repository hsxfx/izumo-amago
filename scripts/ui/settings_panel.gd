class_name SettingsPanel
extends PanelContainer
## Master, music, and effects sliders. Values persist through Game.

signal closed

var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", AdvTheme.panel_style())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(col)
	var title := AdvTheme.label("音量", 22, AdvTheme.GOLD_SOFT, false, true)
	col.add_child(title)
	_add_slider(col, "master", "总音量")
	_add_slider(col, "music", "音乐")
	_add_slider(col, "effects", "音效")
	var close := AdvTheme.button("关闭", func(): hide_panel(), true)
	close.custom_minimum_size = Vector2(120, 40)
	col.add_child(close)
	sync_from_game()


func open_panel() -> void:
	sync_from_game()
	visible = true


func hide_panel() -> void:
	visible = false
	closed.emit()


func sync_from_game() -> void:
	for key in _sliders.keys():
		var slider: HSlider = _sliders[key]
		slider.set_value_no_signal(Game.volume_of(str(key)) * 100.0)
		_refresh_label(str(key))


func _add_slider(col: VBoxContainer, key: String, caption: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	col.add_child(row)
	var label := AdvTheme.label(caption, 18, AdvTheme.PAPER, false, true)
	label.custom_minimum_size = Vector2(72, 28)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(180, 28)
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	slider.value_changed.connect(func(value: float):
		Game.set_volume(key, value / 100.0)
		_refresh_label(key)
	)
	row.add_child(slider)
	var value_label := AdvTheme.label("100", 16, AdvTheme.PAPER_DIM, false, true)
	value_label.custom_minimum_size = Vector2(40, 28)
	row.add_child(value_label)
	_sliders[key] = slider
	_value_labels[key] = value_label


func _refresh_label(key: String) -> void:
	var label: Label = _value_labels[key]
	label.text = str(int(round(Game.volume_of(key) * 100.0)))
