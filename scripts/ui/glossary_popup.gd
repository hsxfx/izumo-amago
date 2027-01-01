class_name GlossaryPopup
extends PanelContainer
## Note opened from a marked term. It stays in the open area above the dialogue.

var _kind: Label
var _term: Label
var _body: Label
var _voice: Label
var _anchor := Vector2.ZERO
var _bounds := Rect2()
var _dialogue := Rect2()
var _width := 360.0


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	clip_contents = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.05, 0.98)
	style.border_color = Color(0.86, 0.70, 0.40, 0.95)
	style.border_width_left = 4
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 16
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(col)
	_kind = AdvTheme.label("", 14, AdvTheme.VERMILLION, false, true)
	_term = AdvTheme.label("", 26, AdvTheme.GOLD_SOFT, true, true)
	_body = AdvTheme.label("", 20, AdvTheme.PAPER, true)
	_voice = AdvTheme.label("", 18, AdvTheme.PAPER_DIM, true)
	_body.add_theme_constant_override("line_spacing", 8)
	_voice.add_theme_constant_override("line_spacing", 7)
	for label in [_kind, _term, _body, _voice]:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_kind)
	col.add_child(_term)
	col.add_child(_body)
	col.add_child(_voice)
	gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			visible = false
	)


func open_entry(entry_id: String, anchor: Vector2, bounds: Rect2, dialogue_box: Rect2 = Rect2()) -> void:
	var row := Glossary.entry(entry_id)
	if row.is_empty():
		visible = false
		return
	_kind.text = str(row.get("kind", "词条"))
	_term.text = str(row.get("term", ""))
	_body.text = str(row.get("body", ""))
	var voice := str(row.get("voice", ""))
	_voice.visible = voice != ""
	_voice.text = voice
	_anchor = anchor
	_bounds = bounds
	_dialogue = dialogue_box
	_width = minf(480.0, maxf(280.0, bounds.size.x - 48.0))
	var inner := _width - 44.0
	for label in [_kind, _term, _body, _voice]:
		label.custom_minimum_size = Vector2(inner, 0)
	visible = true
	_place(_estimated_height(inner))
	call_deferred("_place_fitted")


func _place_fitted() -> void:
	if not visible:
		return
	var inner := _width - 44.0
	var fitted := 30.0
	for label in [_kind, _term, _body, _voice]:
		if not label.visible:
			continue
		var measured: float = label.get_minimum_size().y
		var estimated: float = _block_height(label, inner, label.get_theme_font_size("font_size"))
		# A zero-width wrap reports a huge minimum. Keep the wrapped estimate then.
		if measured < 8.0 or measured > estimated + 36.0:
			fitted += estimated
		else:
			fitted += measured + 8.0
	_place(fitted + 10.0)


func _estimated_height(inner: float) -> float:
	var height := 40.0
	height += _block_height(_kind, inner, 14)
	height += _block_height(_term, inner, 26)
	height += _block_height(_body, inner, 20)
	if _voice.visible:
		height += _block_height(_voice, inner, 18)
	return height


func _open_area() -> Rect2:
	var top := _bounds.position.y + 16.0
	var left := _bounds.position.x + 16.0
	var right := _bounds.end.x - 16.0
	var bottom := _bounds.end.y - 16.0
	if _dialogue.size.y > 8.0:
		bottom = minf(bottom, _dialogue.position.y - 14.0)
	return Rect2(left, top, maxf(80.0, right - left), maxf(80.0, bottom - top))


func _place(height: float) -> void:
	var area := _open_area()
	height = clampf(height, 96.0, area.size.y)
	custom_minimum_size = Vector2(_width, height)
	size = Vector2(_width, height)
	var pos := Vector2.ZERO
	pos.x = area.position.x + (area.size.x - _width) * 0.5
	# Sit in the open backdrop, and never cross into the dialogue being read.
	pos.y = area.position.y + minf(36.0, maxf(0.0, area.size.y - height))
	if pos.y + height > area.end.y:
		pos.y = area.end.y - height
	pos.x = clampf(pos.x, area.position.x, maxf(area.position.x, area.end.x - _width))
	pos.y = clampf(pos.y, area.position.y, maxf(area.position.y, area.end.y - height))
	position = pos


func _block_height(label: Label, width: float, font_size: int) -> float:
	var font := label.get_theme_font("font")
	var wrapped := AdvTheme.wrap_cjk(label.text, font, font_size, width)
	var lines := maxi(1, wrapped.split("\n").size())
	var gap := 8.0 if font_size >= 18 else 6.0
	return float(lines) * (font.get_height(font_size) + gap) + 6.0
