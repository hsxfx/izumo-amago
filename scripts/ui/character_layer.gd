class_name CharacterLayer
extends Control
## Draws each delivered canvas complete. Cropped sheets sit on the dialogue box
## so the existing cut reads as a bust. Full figures scale up and stand on the stage.

const STROKE_SHADER := preload("res://shaders/sprite_stroke.gdshader")

var _sprite: TextureRect
var _path := ""
var _box_top := 0.0
var _safe := Rect2()
var _full_body := false
var _foot_gap := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite = TextureRect.new()
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	resized.connect(_layout)


func set_safe_and_box(safe: Rect2, box_top: float) -> void:
	_safe = safe
	_box_top = box_top
	_layout()


func show_sprite(path: String, _caption: String = "") -> void:
	if path == _path and _sprite.texture != null:
		_layout()
		return
	_path = path
	if path == "":
		_sprite.texture = null
		_sprite.material = null
		_full_body = false
		_layout()
		return
	var img := SpritePrep.load_rgba(path)
	if img == null:
		_sprite.texture = null
		_layout()
		return
	_measure_feet(img)
	_sprite.texture = ImageTexture.create_from_image(img)
	var mat := ShaderMaterial.new()
	mat.shader = STROKE_SHADER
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


func is_full_body() -> bool:
	return _full_body


func _measure_feet(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var bottom_hits := 0
	for x in w:
		if img.get_pixel(x, h - 1).a > 0.08:
			bottom_hits += 1
	_full_body = bottom_hits < 8
	_foot_gap = 0.0
	if not _full_body:
		return
	for y in range(h - 1, -1, -1):
		for x in w:
			if img.get_pixel(x, y).a > 0.08:
				_foot_gap = float(h - 1 - y)
				return


func _layout() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var safe := _safe if _safe.size.x > 1.0 else Rect2(Vector2.ZERO, size)
	var top := safe.position.y + 2.0
	var seat := _box_top
	if seat <= top + 40.0:
		seat = size.y * 0.72
	if _sprite.texture == null:
		_sprite.visible = false
		return
	_sprite.visible = true
	var tex_size := _sprite.texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var avail_w := maxf(40.0, safe.size.x - 8.0)
	var avail_h := maxf(40.0, seat - top)
	# Fit the entire canvas. Never crop, and never leave a bust floating above a gap.
	var scale := minf(avail_w / tex_size.x, avail_h / tex_size.y)
	var drawn := tex_size * scale
	var x := safe.position.x + (safe.size.x - drawn.x) * 0.5
	var y := seat - drawn.y
	if _full_body:
		# Drop the transparent foot padding onto the box so the sandals stand on the stage.
		# The whole canvas stays visible; only the empty margin crosses the frame.
		y += _foot_gap * scale + 1.0
	if y < top:
		y = top
	_sprite.position = Vector2(x, y)
	_sprite.size = drawn
