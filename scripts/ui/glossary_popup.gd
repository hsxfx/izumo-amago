class_name GlossaryPopup
extends PanelContainer
## Small note opened from a marked term.

var _kind: Label
var _term: Label
var _body: Label
var _voice: Label
var _anchor := Vector2.ZERO
var _bounds := Rect2()
var _width := 360.0


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	clip_contents = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.06, 0.97)
	style.border_color = Color(0.78, 0.64, 0.38, 0.9)
	style.border_width_left = 3
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 14
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 14
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	_kind = AdvTheme.label("", 13, AdvTheme.VERMILLION, false, true)
	_term = AdvTheme.label("", 22, AdvTheme.GOLD_SOFT, true, true)
	_body = AdvTheme.label("", 16, AdvTheme.PAPER, true)
	_voice = AdvTheme.label("", 15, AdvTheme.PAPER_DIM, true)
	for label in [_kind, _term, _body, _voice]:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	col.add_child(_kind)
	col.add_child(_term)
	col.add_child(_body)
	col.add_child(_voice)
	gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			visible = false
	)


func open_entry(entry_id: String, anchor: Vector2, bounds: Rect2) -> void:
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
	_width = minf(440.0, maxf(280.0, bounds.size.x - 48.0))
	var inner := _width - 40.0
	for label in [_kind, _term, _body, _voice]:
		label.custom_minimum_size = Vector2(inner, 0)
	visible = true
	_place(_estimated_height(inner))
	call_deferred("_place_fitted")


func _place_fitted() -> void:
	if not visible:
		return
	var inner := _width - 40.0
	var fitted := 26.0
	for label in [_kind, _term, _body, _voice]:
		if not label.visible:
			continue
		var measured: float = label.get_minimum_size().y
		var estimated: float = _block_height(label, inner, label.get_theme_font_size("font_size"))
		# A zero-width wrap reports a huge minimum. Keep the wrapped estimate then.
		if measured < 8.0 or measured > estimated + 36.0:
			fitted += estimated
		else:
			fitted += measured + 6.0
	_place(fitted + 8.0)


func _estimated_height(inner: float) -> float:
	var height := 34.0
	height += _block_height(_kind, inner, 13)
	height += _block_height(_term, inner, 22)
	height += _block_height(_body, inner, 16)
	if _voice.visible:
		height += _block_height(_voice, inner, 15)
	return height


func _place(height: float) -> void:
	var max_h := maxf(120.0, _bounds.size.y - 24.0)
	height = clampf(height, 96.0, max_h)
	custom_minimum_size = Vector2(_width, height)
	size = Vector2(_width, height)
	var pos := _anchor + Vector2(12, 16)
	if pos.y + height > _bounds.end.y - 12.0:
		pos.y = _anchor.y - height - 12.0
	pos.x = clampf(pos.x, _bounds.position.x + 12.0, maxf(_bounds.position.x + 12.0, _bounds.end.x - _width - 12.0))
	pos.y = clampf(pos.y, _bounds.position.y + 12.0, maxf(_bounds.position.y + 12.0, _bounds.end.y - height - 12.0))
	position = pos


func _block_height(label: Label, width: float, font_size: int) -> float:
	var font := label.get_theme_font("font")
	var wrapped := AdvTheme.wrap_cjk(label.text, font, font_size, width)
	var lines := maxi(1, wrapped.split("\n").size())
	return float(lines) * (font.get_height(font_size) + 6.0) + 4.0
