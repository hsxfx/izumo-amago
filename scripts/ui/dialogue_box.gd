class_name DialogueBox
extends Control
## Finished ADV text window: lacquer frame, speaker plate, body, quiet controls.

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
var choice_box: VBoxContainer
var controls: HBoxContainer
var name_plate: PanelContainer
var auto_btn: Button
var _full_text := ""
var _visible_chars := 0
var _reveal_accum := 0.0
var _revealing := false
var _auto := false
var _has_choices := false
var _portrait := false
const CPS := 42.0


const FOOTER := 64.0
const TEXT_GAP := 16.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 30
	col.offset_right = -30
	col.offset_top = 20
	col.offset_bottom = -FOOTER
	col.add_theme_constant_override("separation", 8)
	add_child(col)

	name_plate = PanelContainer.new()
	var name_style := StyleBoxFlat.new()
	name_style.bg_color = Color(0.20, 0.12, 0.10, 0.92)
	name_style.border_color = Color(0.77, 0.32, 0.22, 0.95)
	name_style.border_width_left = 3
	name_style.border_width_top = 1
	name_style.border_width_right = 1
	name_style.border_width_bottom = 1
	name_style.content_margin_left = 12
	name_style.content_margin_right = 14
	name_style.content_margin_top = 3
	name_style.content_margin_bottom = 4
	name_plate.add_theme_stylebox_override("panel", name_style)
	name_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	speaker_label = AdvTheme.label("", 22, AdvTheme.GOLD_SOFT)
	name_plate.add_child(speaker_label)
	col.add_child(name_plate)

	stage_label = AdvTheme.label("", 15, AdvTheme.MUTED, true)
	stage_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	stage_label.visible = false
	col.add_child(stage_label)

	body_label = AdvTheme.label("", 24, AdvTheme.PAPER, true)
	body_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.add_theme_constant_override("line_spacing", 7)
	col.add_child(body_label)

	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 8)
	col.add_child(choice_box)

	# Pin the control row so a tall paragraph cannot clip it out of the frame.
	controls = HBoxContainer.new()
	controls.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 22
	controls.offset_right = -18
	controls.offset_top = -50
	controls.offset_bottom = -10
	controls.add_theme_constant_override("separation", 4)
	controls.alignment = BoxContainer.ALIGNMENT_END
	controls.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(controls)
	auto_btn = _quiet_button("自动", _toggle_auto)
	controls.add_child(auto_btn)
	controls.add_child(_quiet_button("跳过", func(): skip_requested.emit()))
	controls.add_child(_quiet_button("隐藏", func(): hide_requested.emit()))
	controls.add_child(_quiet_button("回看", func(): history_requested.emit()))
	controls.add_child(_quiet_button("标题", func(): title_requested.emit()))

	gui_input.connect(_on_gui_input)
	resized.connect(_reflow_text)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.34), true)
	draw_rect(r, Color(0.09, 0.08, 0.09, 0.96), true)
	draw_rect(Rect2(8, 14, size.x - 16, size.y - FOOTER - 18), Color(0.12, 0.11, 0.12, 0.55), true)
	draw_rect(Rect2(0, size.y - FOOTER, size.x, FOOTER), Color(0.06, 0.05, 0.06, 0.55), true)
	draw_rect(r.grow(-1.0), Color(0.78, 0.64, 0.38, 0.95), false, 2.0)
	draw_rect(r.grow(-6.0), Color(0.46, 0.36, 0.22, 0.7), false, 1.0)
	draw_line(Vector2(16, 11), Vector2(size.x - 16, 11), Color(0.78, 0.28, 0.18, 0.92), 2.0)
	draw_line(Vector2(18, size.y - FOOTER), Vector2(size.x - 18, size.y - FOOTER), Color(0.78, 0.64, 0.38, 0.42), 1.0)
	var tick := Color(0.86, 0.72, 0.42, 0.9)
	for p in [Vector2(10, 10), Vector2(size.x - 10, 10), Vector2(10, size.y - 10), Vector2(size.x - 10, size.y - 10)]:
		draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), tick, 1.5)
		draw_line(p + Vector2(0, -5), p + Vector2(0, 5), tick, 1.5)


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
	set_process(true)
	queue_redraw()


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
	_portrait = portrait
	body_label.add_theme_font_size_override("font_size", 22 if portrait else 24)
	speaker_label.add_theme_font_size_override("font_size", 20 if portrait else 22)
	for child in controls.get_children():
		if child is Button:
			(child as Button).custom_minimum_size.y = 34 if portrait else 32
			(child as Button).add_theme_font_size_override("font_size", 15 if portrait else 16)


func preferred_height(portrait: bool) -> float:
	var font_size := 22 if portrait else 24
	var font := AdvTheme.ensure_font()
	var width := body_label.size.x if body_label != null else 0.0
	if width <= 8.0:
		width = maxf(80.0, size.x - 60.0)
	var wrapped := AdvTheme.wrap_cjk(_full_text, font, font_size, width)
	var lines := maxi(2, wrapped.split("\n").size())
	# Font height already includes the face metrics. line_spacing is added on top,
	# so a short estimate lets the last line paint into the control row.
	var line_h := font.get_height(font_size) + float(body_label.get_theme_constant("line_spacing")) + 2.0
	var h := 20.0 + 8.0 + float(lines) * line_h + FOOTER + TEXT_GAP
	if name_plate.visible:
		h += 40.0
	if stage_label.visible:
		h += 24.0
	if choice_box.visible:
		h += float(choice_box.get_child_count()) * 52.0 + 8.0
	return h


func text_fits_above_controls() -> bool:
	if body_label == null or controls == null or not visible:
		return true
	if body_label.text.strip_edges() == "":
		return true
	var font := body_label.get_theme_font("font")
	var font_size := body_label.get_theme_font_size("font_size")
	var lines := maxi(1, body_label.text.split("\n").size())
	var line_h := font.get_height(font_size) + float(body_label.get_theme_constant("line_spacing"))
	var text_bottom := body_label.global_position.y + float(lines) * line_h
	return text_bottom <= controls.global_position.y - 6.0


func reflow() -> void:
	_reflow_text()


func _quiet_button(text: String, cb: Callable) -> Button:
	var b := AdvTheme.button(text, cb, true)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(0.90, 0.84, 0.72, 1.0))
	b.add_theme_color_override("font_hover_color", AdvTheme.GOLD_SOFT)
	b.custom_minimum_size = Vector2(0, 32)
	return b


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
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", AdvTheme.PAPER)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.12, 0.13, 0.16, 0.92)
		st.border_color = Color(0.72, 0.58, 0.34, 0.4)
		st.set_border_width_all(1)
		st.content_margin_left = 14
		st.content_margin_right = 14
		st.content_margin_top = 8
		st.content_margin_bottom = 8
		var hv := st.duplicate()
		hv.bg_color = Color(0.20, 0.16, 0.12, 0.95)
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
