class_name DialogueBox
extends Control
## ADV dialogue chrome: name plate, stage line, body, choices, control row.
## Drawn as layered lacquer panels, not a flat purple CRPG box.

signal advance_requested
signal choice_requested(index: int)
signal auto_toggled(on: bool)
signal skip_requested
signal hide_requested
signal history_requested
signal title_requested

var speaker_label: Label
var stage_label: Label
var body_label: Label
var hint_label: Label
var choice_box: VBoxContainer
var controls: HBoxContainer
var name_plate: PanelContainer
var frame: PanelContainer
var auto_btn: Button
var _full_text := ""
var _visible_chars := 0
var _reveal_accum := 0.0
var _revealing := false
var _auto := false
var _has_choices := false
const CPS := 42.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	frame = PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", AdvTheme.panel_style())
	add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	frame.add_child(col)

	name_plate = PanelContainer.new()
	var name_style := StyleBoxFlat.new()
	name_style.bg_color = Color(0.12, 0.10, 0.09, 0.96)
	name_style.border_color = AdvTheme.VERMILLION
	name_style.border_width_left = 3
	name_style.border_width_bottom = 1
	name_style.content_margin_left = 12
	name_style.content_margin_right = 14
	name_style.content_margin_top = 4
	name_style.content_margin_bottom = 4
	name_plate.add_theme_stylebox_override("panel", name_style)
	name_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	speaker_label = AdvTheme.label("", 22, AdvTheme.GOLD_SOFT)
	name_plate.add_child(speaker_label)
	col.add_child(name_plate)

	stage_label = AdvTheme.label("", 16, AdvTheme.MUTED, true)
	stage_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(stage_label)

	body_label = AdvTheme.label("", 24, AdvTheme.PAPER, true)
	body_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body_label)

	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 8)
	col.add_child(choice_box)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(0.77, 0.63, 0.36, 0.35)
	col.add_child(rule)

	controls = HBoxContainer.new()
	controls.add_theme_constant_override("separation", 4)
	controls.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(controls)
	auto_btn = AdvTheme.button("自动", _toggle_auto, true)
	controls.add_child(auto_btn)
	controls.add_child(AdvTheme.button("跳过", func(): skip_requested.emit(), true))
	controls.add_child(AdvTheme.button("隐藏", func(): hide_requested.emit(), true))
	controls.add_child(AdvTheme.button("回看", func(): history_requested.emit(), true))
	controls.add_child(AdvTheme.button("标题", func(): title_requested.emit(), true))

	hint_label = AdvTheme.label("点击继续", 14, AdvTheme.GOLD)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(hint_label)

	gui_input.connect(_on_gui_input)
	resized.connect(_reflow_text)


func present(view: Dictionary) -> void:
	var presentation := str(view.get("presentation", "narration"))
	var speaker := str(view.get("speaker_name", ""))
	name_plate.visible = presentation == "spoken" and speaker != ""
	speaker_label.text = speaker
	var stage := str(view.get("stage", ""))
	stage_label.visible = stage != ""
	stage_label.text = stage
	_full_text = str(view.get("text", ""))
	_visible_chars = 0
	_reveal_accum = 0.0
	_revealing = _full_text != ""
	body_label.text = ""
	_reflow_text()
	_rebuild_choices(view.get("choices", []))
	hint_label.text = "选择一项" if _has_choices else "点击继续"
	set_process(true)


func reveal_all() -> void:
	_visible_chars = _full_text.length()
	_revealing = false
	_reflow_text()


func is_revealing() -> bool:
	return _revealing


func set_auto(on: bool) -> void:
	_auto = on
	auto_btn.text = "自动中" if on else "自动"


func is_auto() -> bool:
	return _auto


func set_portrait(portrait: bool) -> void:
	body_label.add_theme_font_size_override("font_size", 22 if portrait else 24)
	stage_label.add_theme_font_size_override("font_size", 15 if portrait else 16)
	speaker_label.add_theme_font_size_override("font_size", 20 if portrait else 22)
	for child in controls.get_children():
		if child is Button:
			(child as Button).custom_minimum_size.y = 44 if portrait else 40


func _process(delta: float) -> void:
	if not _revealing:
		return
	_reveal_accum += delta * CPS
	var n := mini(_full_text.length(), int(_reveal_accum))
	if n != _visible_chars:
		_visible_chars = n
		_reflow_text()
	if _visible_chars >= _full_text.length():
		_revealing = false


func _rebuild_choices(choices: Array) -> void:
	for child in choice_box.get_children():
		child.queue_free()
	_has_choices = choices.size() > 0
	choice_box.visible = _has_choices
	for ch in choices:
		var idx := int(ch.get("index", 0))
		var b := Button.new()
		b.text = str(ch.get("text", "..."))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_override("font", AdvTheme.ensure_font())
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_color_override("font_color", AdvTheme.PAPER)
		var st := StyleBoxFlat.new()
		st.bg_color = AdvTheme.CHOICE
		st.border_color = Color(0.77, 0.63, 0.36, 0.45)
		st.set_border_width_all(1)
		st.content_margin_left = 14
		st.content_margin_right = 14
		st.content_margin_top = 8
		st.content_margin_bottom = 8
		var hv := st.duplicate()
		hv.bg_color = AdvTheme.CHOICE_HOVER
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", hv)
		b.add_theme_stylebox_override("pressed", hv)
		b.pressed.connect(func(): choice_requested.emit(idx))
		choice_box.add_child(b)


func _reflow_text() -> void:
	var shown := _full_text.substr(0, _visible_chars) if _revealing else _full_text
	if _visible_chars <= 0 and _revealing:
		shown = ""
	_apply_wrap(body_label, shown)
	_apply_wrap(stage_label, stage_label.text.replace("\n", ""))


func _apply_wrap(label: Label, raw: String) -> void:
	if label == null:
		return
	var width := label.size.x
	if width <= 8.0:
		label.text = raw
		return
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	label.text = AdvTheme.wrap_cjk(raw, font, font_size, width)


func _toggle_auto() -> void:
	set_auto(not _auto)
	auto_toggled.emit(_auto)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _has_choices and not _revealing:
			return
		advance_requested.emit()
		accept_event()
