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
signal settings_requested
signal glossary_requested(entry_id: String, anchor: Vector2)
signal layout_requested

var speaker_label: Label
var body: RichTextLabel
var choice_box: VBoxContainer
var controls: HBoxContainer
var name_plate: PanelContainer
var page_label: Label
var auto_btn: Button
var speed_btn: Button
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
var _meta_press := false
var glossary_from_hover := false

const FOOTER := 82.0
const TEXT_GAP := 20.0
const LINE_GAP := 16.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 38
	col.offset_right = -38
	col.offset_top = 26
	col.offset_bottom = -FOOTER
	col.add_theme_constant_override("separation", 12)
	col.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(col)

	name_plate = PanelContainer.new()
	var name_style := StyleBoxFlat.new()
	name_style.bg_color = Color(0.22, 0.09, 0.08, 0.98)
	name_style.border_color = Color(0.86, 0.70, 0.40, 0.95)
	name_style.border_width_left = 6
	name_style.border_width_top = 1
	name_style.border_width_right = 1
	name_style.border_width_bottom = 2
	name_style.content_margin_left = 16
	name_style.content_margin_right = 18
	name_style.content_margin_top = 6
	name_style.content_margin_bottom = 7
	name_plate.add_theme_stylebox_override("panel", name_style)
	name_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_plate.mouse_filter = Control.MOUSE_FILTER_PASS
	speaker_label = AdvTheme.label("", 24, AdvTheme.GOLD_SOFT, false, true)
	speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_plate.add_child(speaker_label)
	col.add_child(name_plate)

	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = false
	body.scroll_active = false
	body.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_STOP
	body.gui_input.connect(_on_body_gui_input)
	body.add_theme_font_override("normal_font", AdvTheme.ensure_serif())
	body.add_theme_font_override("bold_font", AdvTheme.ensure_bold())
	body.add_theme_font_size_override("normal_font_size", 24)
	body.add_theme_font_size_override("bold_font_size", 24)
	body.add_theme_color_override("default_color", AdvTheme.NARRATION)
	body.add_theme_constant_override("line_separation", int(LINE_GAP))
	body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	body.meta_clicked.connect(_on_meta)
	body.meta_hover_started.connect(_on_meta_hover)
	col.add_child(body)

	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 8)
	choice_box.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(choice_box)

	page_label = AdvTheme.label("", 16, AdvTheme.GOLD_SOFT, false, true)
	page_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	page_label.offset_left = 34
	page_label.offset_top = -58
	page_label.offset_right = 140
	page_label.offset_bottom = -22
	add_child(page_label)

	controls = HBoxContainer.new()
	controls.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 148
	controls.offset_right = -28
	controls.offset_top = -68
	controls.offset_bottom = -18
	controls.add_theme_constant_override("separation", 6)
	controls.alignment = BoxContainer.ALIGNMENT_END
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(controls)
	speed_btn = _quiet_button("语速中", _cycle_speed)
	controls.add_child(speed_btn)
	auto_btn = _quiet_button("自动", _toggle_auto)
	controls.add_child(auto_btn)
	controls.add_child(_quiet_button("跳过", func(): skip_requested.emit()))
	controls.add_child(_quiet_button("隐藏", func(): hide_requested.emit()))
	controls.add_child(_quiet_button("回看", func(): history_requested.emit()))
	controls.add_child(_quiet_button("设置", func(): settings_requested.emit()))
	controls.add_child(_quiet_button("标题", func(): title_requested.emit()))
	_refresh_speed_label()

	gui_input.connect(_on_gui_input)
	resized.connect(_reflow_text)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.48), true)
	draw_rect(r, Color(0.06, 0.05, 0.05, 0.98), true)
	draw_rect(Rect2(14, 18, size.x - 28, size.y - FOOTER - 28), Color(0.12, 0.10, 0.09, 0.78), true)
	draw_rect(Rect2(10, size.y - FOOTER + 6, size.x - 20, FOOTER - 16), Color(0.04, 0.035, 0.03, 0.94), true)
	draw_rect(r.grow(-1.0), Color(0.86, 0.70, 0.40, 0.98), false, 2.0)
	draw_rect(r.grow(-8.0), Color(0.38, 0.28, 0.18, 0.82), false, 1.0)
	draw_rect(Rect2(0, 0, size.x, 5), Color(0.62, 0.20, 0.16, 0.98), true)
	draw_line(Vector2(22, 14), Vector2(size.x - 22, 14), Color(0.86, 0.70, 0.40, 0.55), 1.0)
	draw_line(Vector2(22, size.y - FOOTER), Vector2(size.x - 22, size.y - FOOTER), Color(0.86, 0.70, 0.40, 0.55), 1.0)
	var tick := Color(0.92, 0.78, 0.48, 0.98)
	var arm := 16.0
	for corner in [
		[Vector2(10, 10), Vector2(1, 1)],
		[Vector2(size.x - 10, 10), Vector2(-1, 1)],
		[Vector2(10, size.y - 10), Vector2(1, -1)],
		[Vector2(size.x - 10, size.y - 10), Vector2(-1, -1)],
	]:
		var origin: Vector2 = corner[0]
		var dir: Vector2 = corner[1]
		draw_line(origin, origin + Vector2(dir.x * arm, 0), tick, 2.0)
		draw_line(origin, origin + Vector2(0, dir.y * arm), tick, 2.0)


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
	_paint_toggle(auto_btn, on)


func is_auto() -> bool:
	return _auto


func set_portrait(portrait: bool) -> void:
	_portrait = portrait
	_apply_type_style()
	for child in controls.get_children():
		if child is Button:
			var btn := child as Button
			btn.custom_minimum_size = Vector2(72 if portrait else 68, 44 if portrait else 40)
			btn.add_theme_font_size_override("font_size", 15 if portrait else 16)
	speaker_label.add_theme_font_size_override("font_size", 22 if portrait else 24)
	page_label.add_theme_font_size_override("font_size", 15 if portrait else 16)
	_refresh_speed_label()


func preferred_height(portrait: bool) -> float:
	var lines := maxi(1, _page_plain().split("\n").size())
	var font := _body_font()
	var font_size := _body_size()
	var line_h := font.get_height(font_size) + LINE_GAP
	var h := 28.0 + 12.0 + float(lines) * line_h + FOOTER + TEXT_GAP
	if name_plate.visible:
		h += 48.0
	if choice_box.visible:
		var choice_h := 10.0
		for child in choice_box.get_children():
			if child is Button:
				choice_h += maxf(56.0, (child as Button).custom_minimum_size.y) + 8.0
		h += choice_h
	return h


func text_fits_above_controls() -> bool:
	if body == null or controls == null or not visible:
		return true
	if body.get_parsed_text().strip_edges() == "":
		return _choices_fit_above_controls()
	# Page line boxes stay the finished height while the line is still streaming.
	var text_h := page_text_height()
	if not _portrait:
		if body.size.y > 1.0 and body.size.y + 1.0 < text_h:
			return false
		var text_bottom := body.global_position.y + text_h
		var rule_y := global_position.y + size.y - FOOTER
		if text_bottom > rule_y - 4.0:
			return false
		return _choices_fit_above_controls()
	var text_bottom := body.global_position.y + body.get_content_height()
	if text_bottom > controls.global_position.y - 6.0:
		return false
	return _choices_fit_above_controls()


func page_text_height() -> float:
	## Height of the current page's lines, without the unused separation under the last line.
	if body != null and body.size.x > 8.0 and body.get_line_count() > 0:
		var last := body.get_line_count() - 1
		return maxf(1.0, body.get_line_offset(last) + float(body.get_line_height(last)) - LINE_GAP)
	var lines := maxi(1, _page_plain().split("\n").size())
	var font := _body_font()
	var font_size := _body_size()
	return float(lines) * font.get_height(font_size) + float(maxi(0, lines - 1)) * LINE_GAP


func fitted_height() -> float:
	## Landscape height for the current page. Streaming uses the finished page, not the revealed prefix.
	var h := 26.0
	if name_plate.visible:
		var name_h := name_plate.get_combined_minimum_size().y
		if name_plate.size.y > 1.0:
			name_h = maxf(name_h, name_plate.size.y)
		h += maxf(34.0, name_h) + 12.0
	h += page_text_height()
	# Leave the last line above the footer rule, without reserving another blank line.
	h += 8.0
	if choice_box.visible and choice_box.get_child_count() > 0:
		h += 12.0
		var choice_h := choice_box.get_combined_minimum_size().y
		if choice_box.size.y > choice_h:
			choice_h = choice_box.size.y
		if choice_h < 8.0:
			for child in choice_box.get_children():
				if child is Button:
					choice_h += maxf(52.0, (child as Button).custom_minimum_size.y) + 8.0
			if choice_h > 0.0:
				choice_h -= 8.0
		h += choice_h
	h += FOOTER
	return ceilf(h)


func _choices_fit_above_controls() -> bool:
	if choice_box == null or not choice_box.visible or choice_box.get_child_count() == 0:
		return true
	var choice_bottom := choice_box.global_position.y + choice_box.size.y
	return choice_bottom <= controls.global_position.y - 6.0


func reflow() -> void:
	_reflow_text()


func _body_font() -> Font:
	return AdvTheme.ensure_serif() if _presentation != "spoken" else AdvTheme.ensure_font()


func _body_size() -> int:
	if _presentation == "spoken":
		return 23 if _portrait else 25
	return 21 if _portrait else 23


func _apply_type_style() -> void:
	if body == null:
		return
	body.add_theme_font_override("normal_font", _body_font())
	body.add_theme_font_override("bold_font", AdvTheme.ensure_bold())
	body.add_theme_font_size_override("normal_font_size", _body_size())
	body.add_theme_font_size_override("bold_font_size", _body_size())
	body.add_theme_color_override("default_color", AdvTheme.DIALOGUE if _presentation == "spoken" else AdvTheme.NARRATION)
	body.add_theme_constant_override("line_separation", int(LINE_GAP))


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
		width = maxf(80.0, size.x - 76.0)
	_laid_width = width
	var wrap_width := maxf(80.0, width - 10.0)
	var font := _body_font()
	var font_size := _body_size()
	_pages = PackedStringArray()
	var group := ""
	for sentence in _split_sentences(_full_text):
		var trial := group + sentence
		var trial_lines := AdvTheme.wrap_cjk(trial, font, font_size, wrap_width).split("\n").size()
		if group != "" and trial_lines > 3:
			_pages.append(AdvTheme.wrap_cjk(group, font, font_size, wrap_width))
			group = sentence
		else:
			group = trial
	if group != "" or _pages.is_empty():
		_pages.append(AdvTheme.wrap_cjk(group, font, font_size, wrap_width))
	_page = clampi(_page, 0, _pages.size() - 1)


func _split_sentences(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var buf := ""
	var i := 0
	while i < text.length():
		var ch := text.substr(i, 1)
		buf += ch
		i += 1
		if ch in ["。", "！", "？", "；"]:
			while i < text.length() and text.substr(i, 1) in ["」", "』", "】", "”", "’"]:
				buf += text.substr(i, 1)
				i += 1
			out.append(buf)
			buf = ""
	if buf.strip_edges() != "":
		out.append(buf)
	if out.is_empty():
		out.append(text)
	return out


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
		page_label.visible = true
	else:
		page_label.text = ""
		page_label.visible = false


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
	b.add_theme_color_override("font_color", Color(0.93, 0.88, 0.76, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.78, 1.0))
	b.add_theme_color_override("font_pressed_color", AdvTheme.GOLD_SOFT)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.custom_minimum_size = Vector2(58, 40)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.11, 0.09, 0.96)
	normal.border_color = Color(0.70, 0.56, 0.32, 0.78)
	normal.set_border_width_all(1)
	normal.border_width_bottom = 2
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	var hover := normal.duplicate()
	hover.bg_color = Color(0.28, 0.18, 0.12, 0.98)
	hover.border_color = AdvTheme.GOLD_SOFT
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.36, 0.14, 0.11, 0.98)
	pressed.border_color = AdvTheme.VERMILLION
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", normal)
	b.set_meta("style_normal", normal)
	b.set_meta("style_hover", hover)
	return b


func _paint_toggle(button: Button, on: bool) -> void:
	if button == null or not button.has_meta("style_normal"):
		return
	var normal: StyleBoxFlat = button.get_meta("style_normal")
	if on:
		var active := normal.duplicate()
		active.bg_color = Color(0.34, 0.16, 0.10, 0.98)
		active.border_color = AdvTheme.GOLD_SOFT
		button.add_theme_stylebox_override("normal", active)
	else:
		button.add_theme_stylebox_override("normal", normal)


func _process(delta: float) -> void:
	if not _revealing:
		return
	if _pause > 0.0:
		_pause -= delta
		return
	_reveal_accum += delta * Game.text_cps()
	var total := _page_total()
	var n := mini(total, int(_reveal_accum))
	if n != _visible_chars:
		_visible_chars = n
		_apply_visible()
		var shown := body.get_parsed_text() if body != null else ""
		if _visible_chars > 0 and _visible_chars <= shown.length():
			var ch := shown.substr(_visible_chars - 1, 1)
			if ch in ["。", "！", "？", "；"]:
				_pause = 0.34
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
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		b.clip_text = false
		b.add_theme_font_override("font", AdvTheme.ensure_font())
		b.add_theme_font_size_override("font_size", 18)
		var choice_width := maxf(160.0, size.x - 72.0)
		var wrapped := AdvTheme.wrap_cjk(b.text, AdvTheme.ensure_font(), 18, choice_width)
		var choice_lines := maxi(1, wrapped.split("\n").size())
		var line_h := AdvTheme.ensure_font().get_height(18) + 4.0
		b.custom_minimum_size = Vector2(0, maxf(56.0 if _portrait else 52.0, 20.0 + float(choice_lines) * line_h))
		b.add_theme_color_override("font_color", AdvTheme.PAPER)
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.78, 1.0))
		b.add_theme_color_override("font_pressed_color", AdvTheme.GOLD_SOFT)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.13, 0.10, 0.09, 0.96)
		st.border_color = Color(0.78, 0.62, 0.36, 0.82)
		st.border_width_left = 5
		st.border_width_top = 1
		st.border_width_right = 1
		st.border_width_bottom = 2
		st.content_margin_left = 18
		st.content_margin_right = 16
		st.content_margin_top = 10
		st.content_margin_bottom = 10
		var hv := st.duplicate()
		hv.bg_color = Color(0.28, 0.18, 0.12, 0.98)
		hv.border_color = AdvTheme.GOLD_SOFT
		var pr := st.duplicate()
		pr.bg_color = Color(0.34, 0.13, 0.11, 0.98)
		pr.border_color = AdvTheme.VERMILLION
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", hv)
		b.add_theme_stylebox_override("pressed", pr)
		b.add_theme_stylebox_override("focus", st)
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
	if _has_choices:
		_rebuild_choices(_choice_rows)


func _toggle_auto() -> void:
	set_auto(not _auto)
	auto_toggled.emit(_auto)


func _cycle_speed() -> void:
	Game.cycle_text_speed()
	_refresh_speed_label()


func _refresh_speed_label() -> void:
	if speed_btn == null:
		return
	speed_btn.text = "语速%s" % Game.text_speed
	speed_btn.tooltip_text = "文字速度：%s" % Game.text_speed


func _on_meta(meta: Variant) -> void:
	_meta_press = true
	glossary_from_hover = false
	glossary_requested.emit(str(meta), get_global_mouse_position())


func _on_meta_hover(meta: Variant) -> void:
	glossary_from_hover = true
	glossary_requested.emit(str(meta), get_global_mouse_position())


func _on_body_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_meta_press = false
		else:
			# meta_clicked is emitted from RichTextLabel.gui_input on release.
			# The gui_input signal runs first; accepting the event here would skip
			# that handler, so a term click would advance instead of opening the note.
			call_deferred("_finish_body_press")


func _finish_body_press() -> void:
	if _meta_press:
		_meta_press = false
		return
	_request_advance()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_request_advance()
		accept_event()


func _request_advance() -> void:
	if _has_choices and not _revealing and not has_more_pages():
		return
	advance_requested.emit()
