class_name AdvTheme
extends RefCounted
## Visual tokens for the 雾都暗蚀 ADV. Ink, gaslight, and warm paper.

const INK := Color("10141b")
const LACQUER := Color("171c24")
const LACQUER_DEEP := Color("12161d")
const PAPER := Color("f3ead8")
const PAPER_DIM := Color("cfc3ae")
const MUTED := Color("9aa3ad")
const VERMILLION := Color("c4452d")
const GOLD := Color("c6a15b")
const GOLD_SOFT := Color("e0c48a")
const LINE := Color("3a3328")
const CHOICE := Color("1d2430")
const CHOICE_HOVER := Color("2a3344")
const NARRATION := Color("e7dcc6")
const DIALOGUE := Color("f6efe2")
const EMPHASIS := Color("f0d7a2")

static var font: Font
static var font_bold: Font
static var font_serif: Font


static func ensure_font() -> Font:
	if font != null:
		return font
	font = _load_font("res://fonts/HolmesSans-Regular.ttf")
	return font


static func ensure_bold() -> Font:
	if font_bold != null:
		return font_bold
	font_bold = _load_font("res://fonts/HolmesSans-Bold.ttf")
	return font_bold


static func ensure_serif() -> Font:
	if font_serif != null:
		return font_serif
	font_serif = _load_font("res://fonts/HolmesSerif-Regular.ttf")
	return font_serif


static func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path) or FileAccess.file_exists(path):
		var loaded := load(path)
		if loaded is Font:
			return loaded
	return ThemeDB.fallback_font


static func apply_to(control: Control) -> void:
	var theme := Theme.new()
	var f := ensure_font()
	theme.default_font = f
	theme.default_font_size = 22
	control.theme = theme
	ThemeDB.fallback_font = f


static func label(text: String, size: int, color: Color, wrap := false, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", ensure_bold() if bold else ensure_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.language = "zh"
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func wrap_cjk(text: String, font: Font, font_size: int, width: float) -> String:
	## Break Chinese lines without starting on punctuation or leaving a one-character last line.
	if text == "" or font == null or width <= 8.0:
		return text
	var no_start := "。，、；：？！）》」』】…—,.!?;:"
	var lines: PackedStringArray = []
	for paragraph in text.split("\n"):
		var line := ""
		for i in paragraph.length():
			var ch := paragraph.substr(i, 1)
			var trial := line + ch
			var too_wide := font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width
			if too_wide and line != "" and no_start.find(ch) < 0:
				var break_at := _prefer_break(line)
				if break_at > 0 and break_at < line.length():
					lines.append(line.substr(0, break_at))
					line = line.substr(break_at) + ch
				else:
					lines.append(line)
					line = ch
			else:
				line = trial
		lines.append(line)
	if lines.size() >= 2:
		var last := lines[lines.size() - 1]
		var prev := lines[lines.size() - 2]
		while last.length() < 4 and prev.length() > 4:
			last = prev.substr(prev.length() - 1, 1) + last
			prev = prev.substr(0, prev.length() - 1)
		lines[lines.size() - 2] = prev
		lines[lines.size() - 1] = last
	return "\n".join(lines)


static func _prefer_break(line: String) -> int:
	var marks := "。！？；，、 "
	var min_keep := maxi(4, int(line.length() * 0.45))
	for i in range(line.length() - 1, min_keep - 1, -1):
		if marks.find(line.substr(i, 1)) >= 0:
			return i + 1
	return -1


static func button(text: String, cb: Callable, compact := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40 if compact else 48)
	b.add_theme_font_override("font", ensure_font())
	b.add_theme_font_size_override("font_size", 18 if compact else 20)
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_color_override("font_hover_color", GOLD_SOFT)
	b.add_theme_color_override("font_pressed_color", GOLD)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.09, 0.09, 0.0)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := normal.duplicate()
	hover.bg_color = Color(0.77, 0.63, 0.36, 0.12)
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.77, 0.27, 0.18, 0.18)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", normal)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.07, 0.07, 0.96)
	s.border_color = Color(0.77, 0.63, 0.36, 0.7)
	s.set_border_width_all(1)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 16
	s.content_margin_bottom = 12
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 12
	return s
