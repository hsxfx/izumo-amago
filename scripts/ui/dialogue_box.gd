class_name DialogueBox
extends Control
## Reading window. Streaming and the finished line share one wrapped layout.

signal advance_requested
signal choice_requested(index: int)
signal auto_toggled(on: bool)
signal skip_requested
signal hide_requested
signal history_requested
signal title_requested
signal glossary_requested(entry_id: String, anchor: Vector2)
signal layout_requested

var speaker_label: Label
var body: RichTextLabel
var choice_box: VBoxContainer
var controls: HBoxContainer
var name_plate: PanelContainer
var page_label: Label
var auto_btn: Button
var _full_text := ""
var _presentation := "narration"
var _pages: PackedStringArray = []
var _page := 0
var _visible_chars := 0
var _reveal_accum := 0.0
var _revealing := false
var _pause := 0.0
var _auto := false
var _has_choices := false
var _portrait := false
var _laid_width := 0.0
var _choice_rows: Array = []

const CPS := 16.0
const FOOTER := 62.0
const TEXT_GAP := 18.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 34
	col.offset_right = -34
	col.offset_top = 28
	col.offset_bottom = -FOOTER
	col.add_theme_constant_override("separation", 10)
	add_child(col)

	name_plate = PanelContainer.new()
	var name_style := StyleBoxFlat.new()
	name_style.bg_color = Color(0.16, 0.08, 0.07, 0.96)
	name_style.border_color = Color(0.72, 0.28, 0.20, 0.95)
	name_style.border_width_left = 4
	name_style.border_width_top = 1
	name_style.border_width_right = 1
	name_style.border_width_bottom = 1
	name_style.content_margin_left = 14
	name_style.content_margin_right = 16
	name_style.content_margin_top = 4
	name_style.content_margin_bottom = 5
	name_plate.add_theme_stylebox_override("panel", name_style)
	name_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	speaker_label = AdvTheme.label("", 22, AdvTheme.GOLD_SOFT, false, true)
	name_plate.add_child(speaker_label)
	col.add_child(name_plate)

	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = false
	body.scroll_active = false
	body.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_STOP
	body.add_theme_font_override("normal_font", AdvTheme.ensure_serif())
	body.add_theme_font_size_override("normal_font_size", 24)
	body.add_theme_color_override("default_color", AdvTheme.NARRATION)
	body.add_theme_constant_override("line_separation", 10)
	body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	body.meta_clicked.connect(_on_meta)
	body.meta_hover_started.connect(_on_meta_hover)
	col.add_child(body)

	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 8)
	col.add_child(choice_box)

	page_label = AdvTheme.label("", 13, AdvTheme.MUTED)
	page_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	page_label.offset_left = 28
	page_label.offset_top = -46
	page_label.offset_right = 120
	page_label.offset_bottom = -16
	add_child(page_label)

	controls = HBoxContainer.new()
	controls.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 140
	controls.offset_right = -18
	controls.offset_top = -50
	controls.offset_bottom = -12
	controls.add_theme_constant_override("separation", 6)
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
	draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.42), true)
	draw_rect(r, Color(0.07, 0.06, 0.06, 0.97), true)
	draw_rect(Rect2(10, 16, size.x - 20, size.y - FOOTER - 22), Color(0.11, 0.10, 0.09, 0.72), true)
	draw_rect(Rect2(0, size.y - FOOTER, size.x, FOOTER), Color(0.05, 0.045, 0.04, 0.88), true)
	draw_rect(r.grow(-1.0), Color(0.78, 0.64, 0.38, 0.95), false, 2.0)
	draw_rect(r.grow(-7.0), Color(0.42, 0.32, 0.20, 0.75), false, 1.0)
	draw_line(Vector2(18, 12), Vector2(size.x - 18, 12), Color(0.72, 0.24, 0.16, 0.95), 2.0)
	draw_line(Vector2(18, size.y - FOOTER), Vector2(size.x - 18, size.y - FOOTER), Color(0.78, 0.64, 0.38, 0.5), 1.0)
	var tick := Color(0.86, 0.72, 0.42, 0.95)
	for p in [Vector2(12, 12), Vector2(size.x - 12, 12), Vector2(12, size.y - 12), Vector2(size.x - 12, size.y - 12)]:
		draw_line(p + Vector2(-6, 0), p + Vector2(6, 0), tick, 1.5)
		draw_line(p + Vector2(0, -6), p + Vector2(0, 6), tick, 1.5)


func present(view: Dictionary) -> void:
	_presentation = str(view.get("presentation", "narration"))
	var speaker := str(view.get("speaker_name", ""))
	name_plate.visible = _presentation == "spoken" and speaker != ""
	speaker_label.text = speaker
	_full_text = str(view.get("text", ""))
	_page = 0
	_visible_chars = 0
	_reveal_accum = 0.0
	_pause = 0.0
	_laid_width = 0.0
	_apply_type_style()
	_rebuild_pages()
	_show_page(true)
	_rebuild_choices(view.get("choices", []))
	set_process(true)
	queue_redraw()


func reveal_all() -> void:
	_visible_chars = _page_total()
	_revealing = false
	_apply_visible()
	_refresh_choices()


func is_revealing() -> bool:
	return _revealing


func has_more_pages() -> bool:
	return _page + 1 < _pages.size()


func advance_page() -> bool:
	if not has_more_pages():
		return false
	_page += 1
	_show_page(true)
	_refresh_choices()
	return true


func open_first_term() -> bool:
	var plain := _page_plain()
	Glossary.ensure()
	for row in Glossary.terms:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var term := str(row.get("term", ""))
		if term != "" and plain.find(term) >= 0:
			glossary_requested.emit(str(row.get("id", "")), body.global_position + Vector2(24, 24))
			return true
	return false


func set_auto(on: bool) -> void:
	_auto = on
	auto_btn.text = "自动中" if on else "自动"


func is_auto() -> bool:
	return _auto


func set_portrait(portrait: bool) -> void:
	_portrait = portrait
	_apply_type_style()
	for child in controls.get_children():
		if child is Button:
			(child as Button).custom_minimum_size.y = 34 if portrait else 32
			(child as Button).add_theme_font_size_override("font_size", 15 if portrait else 16)
	speaker_label.add_theme_font_size_override("font_size", 20 if portrait else 22)


func preferred_height(portrait: bool) -> float:
	var lines := maxi(1, _page_plain().split("\n").size())
	var font := _body_font()
	var font_size := _body_size()
	var line_h := font.get_height(font_size) + 11.0
	var h := 28.0 + 10.0 + float(lines) * line_h + FOOTER + TEXT_GAP
	if name_plate.visible:
		h += 42.0
	if choice_box.visible:
		h += float(choice_box.get_child_count()) * 54.0 + 8.0
	return h


func text_fits_above_controls() -> bool:
	if body == null or controls == null or not visible:
		return true
	if body.get_parsed_text().strip_edges() == "":
		return true
	var text_bottom := body.global_position.y + body.get_content_height()
	return text_bottom <= controls.global_position.y - 6.0


func reflow() -> void:
	_reflow_text()


func _body_font() -> Font:
	return AdvTheme.ensure_serif() if _presentation != "spoken" else AdvTheme.ensure_font()


func _body_size() -> int:
	if _presentation == "spoken":
		return 22 if _portrait else 24
	return 21 if _portrait else 23


func _apply_type_style() -> void:
	if body == null:
		return
	body.add_theme_font_override("normal_font", _body_font())
	body.add_theme_font_size_override("normal_font_size", _body_size())
	body.add_theme_color_override("default_color", AdvTheme.DIALOGUE if _presentation == "spoken" else AdvTheme.NARRATION)
	body.add_theme_constant_override("line_separation", 11 if _presentation != "spoken" else 9)


func _page_plain() -> String:
	if _pages.is_empty():
		return ""
	return _pages[clampi(_page, 0, _pages.size() - 1)]


func _page_total() -> int:
	if body == null:
		return 0
	var counted := body.get_total_character_count()
	if counted > 0:
		return counted
	return body.get_parsed_text().length()


func _rebuild_pages() -> void:
	var width := body.size.x if body != null else 0.0
	if width <= 8.0:
		width = maxf(80.0, size.x - 68.0)
	_laid_width = width
	var wrapped := AdvTheme.wrap_cjk(_full_text, _body_font(), _body_size(), width)
	var lines := wrapped.split("\n")
	var limit := 6 if _portrait else 5
	_pages = PackedStringArray()
	var bucket: PackedStringArray = []
	for line in lines:
		bucket.append(line)
		if bucket.size() >= limit:
			_pages.append("\n".join(bucket))
			bucket = PackedStringArray()
	if bucket.size() > 0 or _pages.is_empty():
		_pages.append("\n".join(bucket))
	_page = clampi(_page, 0, _pages.size() - 1)


func _show_page(restart: bool) -> void:
	var plain := _page_plain()
	body.text = Glossary.mark(plain)
	if restart:
		_visible_chars = 0
		_reveal_accum = 0.0
		_revealing = plain != ""
	_apply_visible()
	if _pages.size() > 1:
		page_label.text = "%d / %d" % [_page + 1, _pages.size()]
	else:
		page_label.text = ""


func _apply_visible() -> void:
	if body == null:
		return
	if _revealing:
		body.visible_characters = _visible_chars
	else:
		body.visible_characters = -1


func _quiet_button(text: String, cb: Callable) -> Button:
	var b := AdvTheme.button(text, cb, true)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_font_override("font", AdvTheme.ensure_font())
	b.add_theme_color_override("font_color", Color(0.90, 0.84, 0.72, 1.0))
	b.add_theme_color_override("font_hover_color", AdvTheme.GOLD_SOFT)
	b.custom_minimum_size = Vector2(64, 32)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.10, 0.09, 0.9)
	normal.border_color = Color(0.62, 0.50, 0.30, 0.55)
	normal.set_border_width_all(1)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	var hover := normal.duplicate()
	hover.bg_color = Color(0.22, 0.16, 0.12, 0.95)
	hover.border_color = AdvTheme.GOLD
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	return b


func _process(delta: float) -> void:
	if not _revealing:
		return
	if _pause > 0.0:
		_pause -= delta
		return
	_reveal_accum += delta * CPS
	var total := _page_total()
	var n := mini(total, int(_reveal_accum))
	if n != _visible_chars:
		_visible_chars = n
		_apply_visible()
		var shown := body.get_parsed_text() if body != null else ""
		if _visible_chars > 0 and _visible_chars <= shown.length():
			var ch := shown.substr(_visible_chars - 1, 1)
			if ch in ["。", "！", "？", "；"]:
				_pause = 0.28
	if _visible_chars >= total and total > 0:
		_revealing = false
		_apply_visible()
		_refresh_choices()


func _refresh_choices() -> void:
	_rebuild_choices(_choice_rows)


func _rebuild_choices(choices: Array) -> void:
	_choice_rows = choices
	for child in choice_box.get_children():
		child.queue_free()
	_has_choices = choices.size() > 0
	var show_choices := _has_choices and not has_more_pages() and not _revealing
	var changed := choice_box.visible != show_choices
	choice_box.visible = show_choices
	if not choice_box.visible:
		if changed:
			layout_requested.emit()
		return
	for ch in choices:
		var idx := int(ch.get("index", 0))
		var b := Button.new()
		b.text = str(ch.get("text", "..."))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_override("font", AdvTheme.ensure_font())
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", AdvTheme.PAPER)
		b.add_theme_color_override("font_hover_color", AdvTheme.GOLD_SOFT)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.12, 0.10, 0.09, 0.94)
		st.border_color = Color(0.72, 0.58, 0.34, 0.55)
		st.border_width_left = 3
		st.border_width_top = 1
		st.border_width_right = 1
		st.border_width_bottom = 1
		st.content_margin_left = 16
		st.content_margin_right = 14
		st.content_margin_top = 8
		st.content_margin_bottom = 8
		var hv := st.duplicate()
		hv.bg_color = Color(0.22, 0.15, 0.11, 0.96)
		hv.border_color = AdvTheme.GOLD
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", hv)
		b.add_theme_stylebox_override("pressed", hv)
		b.pressed.connect(func(): choice_requested.emit(idx))
		choice_box.add_child(b)
	if changed:
		layout_requested.emit()


func _reflow_text() -> void:
	if body == null:
		return
	var width := body.size.x
	if width <= 8.0 or absf(width - _laid_width) < 1.0:
		return
	var keep_page := _page
	var was_revealing := _revealing
	var shown := _visible_chars
	_rebuild_pages()
	_page = clampi(keep_page, 0, maxi(0, _pages.size() - 1))
	_show_page(false)
	_revealing = was_revealing
	_visible_chars = shown
	_apply_visible()


func _toggle_auto() -> void:
	set_auto(not _auto)
	auto_toggled.emit(_auto)


func _on_meta(meta: Variant) -> void:
	glossary_requested.emit(str(meta), get_global_mouse_position())


func _on_meta_hover(meta: Variant) -> void:
	glossary_requested.emit(str(meta), get_global_mouse_position())


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _has_choices and not _revealing and not has_more_pages():
			return
		advance_requested.emit()
		accept_event()
