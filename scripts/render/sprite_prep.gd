class_name SpritePrep
extends RefCounted
## File-first RGBA8 load for standing art. Never crops. GLES-safe upload:
## transparent pixels keep zero RGB, width and height pad to multiples of 4.

static func load_rgba(path: String) -> Image:
	if path == "":
		return null
	var img: Image = null
	if ResourceLoader.exists(path):
		var tex := load(path)
		if tex is Texture2D:
			img = (tex as Texture2D).get_image()
	if img == null:
		var raw := Image.new()
		if raw.load(path) == OK:
			img = raw
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	# Runtime presentation only. Source files stay unmodified.
	# Leftover key-screen pixels become transparent; the canvas is not cropped.
	_key_leftover_screen(img)
	_clean_key_spill(img)
	_zero_transparent_rgb(img)
	_pad_multiple_of_four(img)
	return img


static func texture_from_path(path: String) -> Texture2D:
	var img := load_rgba(path)
	if img == null:
		return null
	return ImageTexture.create_from_image(img)


static func has_fringe(img: Image) -> bool:
	if img == null:
		return false
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, mini(w, h) / 180)
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			if c.a > 0.04 and c.a < 0.92:
				var luma := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
				if luma > 0.72:
					return true
	return false


static func has_chroma_spill(img: Image) -> bool:
	## Green or magenta key spill on visible pixels. Stroke, do not cut.
	if img == null:
		return false
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, mini(w, h) / 200)
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			if c.a < 0.08:
				continue
			if c.g > 0.55 and c.g > c.r + 0.18 and c.g > c.b + 0.18:
				return true
			if c.r > 0.55 and c.b > 0.55 and c.g < 0.35:
				return true
	return false


static func is_key_screen(c: Color) -> bool:
	## Opaque leftover chroma key. Muted clothing greens stay below this.
	var lime := c.g > 0.62 and c.g > c.r + 0.22 and c.g > c.b + 0.22
	var magenta := c.r > 0.62 and c.b > 0.62 and c.g < 0.42 and minf(c.r, c.b) > c.g + 0.18
	return lime or magenta


static func _key_leftover_screen(img: Image) -> void:
	## Drop opaque key-screen holes. Canvas size and figure crop stay unchanged.
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a < 0.08:
				continue
			if is_key_screen(c):
				img.set_pixel(x, y, Color(0, 0, 0, 0))


static func _clean_key_spill(img: Image) -> void:
	## Pull remaining key tint out of edge pixels. Alpha and canvas stay intact.
	## A faint green or magenta halo is dropped; the figure itself stays.
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a < 0.04:
				continue
			var lime := c.g > 0.28 and c.g > c.r + 0.10 and c.g > c.b + 0.10
			var magenta := c.r > 0.50 and c.b > 0.50 and c.g < 0.45 and minf(c.r, c.b) > c.g + 0.12
			if lime and c.a < 0.42:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif lime:
				c.g = maxf(c.r, c.b)
				img.set_pixel(x, y, c)
			elif magenta:
				var keep := maxf(c.g, minf(c.r, c.b) * 0.55)
				c.r = minf(c.r, keep + 0.08)
				c.b = minf(c.b, keep + 0.08)
				img.set_pixel(x, y, c)


static func _zero_transparent_rgb(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a <= 0.001:
				img.set_pixel(x, y, Color(0, 0, 0, 0))


static func _pad_multiple_of_four(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var nw := (w + 3) & ~3
	var nh := (h + 3) & ~3
	if nw == w and nh == h:
		return
	var padded := Image.create(nw, nh, false, Image.FORMAT_RGBA8)
	padded.fill(Color(0, 0, 0, 0))
	padded.blit_rect(img, Rect2i(0, 0, w, h), Vector2i.ZERO)
	img.copy_from(padded)
