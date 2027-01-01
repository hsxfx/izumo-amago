class_name AdvBackdrop
extends Control
## Full-bleed scene plate with a short crossfade. Cover-crop is allowed for backgrounds
## only; character sprites never use this path.

const FADE := 0.42

var _slot := ""
var _front: TextureRect
var _back: TextureRect
var _front_fill: ColorRect
var _back_fill: ColorRect
var _tween: Tween


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_fill = _fill()
	_front_fill = _fill()
	_back = _plate()
	_front = _plate()
	add_child(_back_fill)
	add_child(_back)
	add_child(_front_fill)
	add_child(_front)


func show_path(slot: String, path: String) -> void:
	if slot == _slot:
		return
	_slot = slot
	var tex: Texture2D = null
	if path != "" and (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
		tex = load(path)
	_crossfade(tex, Color("141820") if tex == null else Color(0, 0, 0, 0))


func clear() -> void:
	_slot = ""
	_crossfade(null, Color("10141b"))


func _plate() -> TextureRect:
	var t := TextureRect.new()
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate.a = 0.0
	return t


func _fill() -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.color = Color(0, 0, 0, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _crossfade(tex: Texture2D, col: Color) -> void:
	_back.texture = _front.texture
	_back.modulate = _front.modulate
	_back_fill.color = _front_fill.color
	_front.texture = tex
	_front.modulate.a = 0.0
	_front_fill.color = Color(col, 0.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_back, "modulate:a", 0.0, FADE)
	_tween.tween_property(_back_fill, "color:a", 0.0, FADE)
	if tex != null:
		_tween.tween_property(_front, "modulate:a", 1.0, FADE)
	if col.a > 0.01:
		_tween.tween_property(_front_fill, "color:a", 1.0, FADE)
