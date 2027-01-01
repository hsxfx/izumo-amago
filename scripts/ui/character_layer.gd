class_name CharacterLayer
extends Control
## Draws delivered sprite canvases complete. The Izumo sheets are already busts:
## show the whole PNG, keep aspect, sit the canvas above the dialogue box.
## No oval, no extra crop, no tuck behind the box. Fringe gets an outer stroke.

const STROKE_SHADER := preload("res://shaders/sprite_stroke.gdshader")

var _sprite: TextureRect
var _caption: Label
var _path := ""
var _box_top := 0.0
var _safe := Rect2()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite = TextureRect.new()
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	_caption = AdvTheme.label("", 14, AdvTheme.GOLD_SOFT)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	resized.connect(_layout)


func set_safe_and_box(safe: Rect2, box_top: float) -> void:
	_safe = safe
	_box_top = box_top
	_layout()


func show_sprite(path: String, caption: String = "") -> void:
	_caption.text = caption
	if path == _path and _sprite.texture != null:
		_layout()
		return
	_path = path
	if path == "":
		_sprite.texture = null
		_sprite.material = null
		_layout()
		return
	var img := SpritePrep.load_rgba(path)
	if img == null:
		_sprite.texture = null
		_layout()
		return
	_sprite.texture = ImageTexture.create_from_image(img)
	var mat := ShaderMaterial.new()
	mat.shader = STROKE_SHADER
	# Outer stroke contains leftover fringe. The figure itself is never cut.
	mat.set_shader_parameter("stroke_enabled", true)
	mat.set_shader_parameter("stroke_width", 1.8)
	_sprite.material = mat
	_layout()


func hide_sprite() -> void:
	show_sprite("")


func sprite_rect() -> Rect2:
	if _sprite == null or not _sprite.visible or _sprite.texture == null:
		return Rect2()
	return Rect2(_sprite.position, _sprite.size)


func _layout() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var safe := _safe if _safe.size.x > 1.0 else Rect2(Vector2.ZERO, size)
	var top := safe.position.y + 8.0
	var bottom := _box_top - 10.0
	if bottom <= top + 40.0:
		bottom = size.y * 0.62
	var avail := Rect2(safe.position.x + 12.0, top, safe.size.x - 24.0, bottom - top)
	if _sprite.texture == null:
		_sprite.visible = false
		_caption.visible = false
		return
	_sprite.visible = true
	var tex_size := _sprite.texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var scale := minf(avail.size.x / tex_size.x, avail.size.y / tex_size.y)
	# Keep a readable bust on portrait phones without clipping the canvas.
	scale = minf(scale, 1.35)
	var drawn := tex_size * scale
	var x := avail.position.x + (avail.size.x - drawn.x) * 0.5
	var y := avail.position.y + avail.size.y - drawn.y
	_sprite.position = Vector2(x, y)
	_sprite.size = drawn
	_caption.visible = _caption.text != ""
	_caption.position = Vector2(avail.position.x, maxf(avail.position.y, y - 22.0))
	_caption.size = Vector2(avail.size.x, 20.0)
