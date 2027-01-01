extends Node
## Boot the ADV shell: title, then the placeholder reading demo.

const LANDSCAPE := Vector2i(1280, 720)
const PORTRAIT := Vector2i(720, 1280)

var ui: CanvasLayer
var root_ui: Control
var title: TitleScreen
var stage: AdvStage
var _capture_dir := ""
var _capture_tag := ""


func _ready() -> void:
	RenderingServer.set_default_clear_color(AdvTheme.INK)
	AdvTheme.ensure_font()
	ui = CanvasLayer.new()
	add_child(ui)
	root_ui = Control.new()
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	AdvTheme.apply_to(root_ui)
	ui.add_child(root_ui)
	stage = AdvStage.new()
	stage.visible = false
	root_ui.add_child(stage)
	stage.bind_runner(Game.runner)
	stage.title_requested.connect(_show_title)
	title = TitleScreen.new()
	root_ui.add_child(title)
	title.start_requested.connect(_start_demo)
	title.help_requested.connect(func():
		title.visible = false
		stage.visible = true
		stage.backdrop.show_path("title", Game.pack.background_path("title"))
		stage.characters.hide_sprite()
		stage.dialogue.visible = false
		stage.open_help()
	)
	get_viewport().size_changed.connect(_apply_orientation)
	root_ui.resized.connect(_on_root_resized)
	_apply_orientation()
	_show_title()
	_parse_args()
	if _capture_dir != "":
		_run_capture.call_deferred()
	elif "--smoke-test" in OS.get_cmdline_user_args():
		_smoke.call_deferred()
	print("startup: title after %d ms" % Time.get_ticks_msec())


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.substr("--capture-dir=".length())
		elif arg.begins_with("--capture-tag="):
			_capture_tag = arg.substr("--capture-tag=".length())


func _apply_orientation() -> void:
	if get_viewport() != get_window():
		return
	var win := get_window()
	var want := PORTRAIT if win.size.y > win.size.x else LANDSCAPE
	if win.content_scale_size != want:
		win.content_scale_size = want
	_on_root_resized()


func _on_root_resized() -> void:
	var portrait := root_ui.size.y > root_ui.size.x
	if title != null:
		title.set_portrait(portrait)
	if stage != null:
		stage._layout()


func _show_title() -> void:
	if Game.runner != null:
		Game.runner.active = false
	stage.visible = false
	title.visible = true
	title.set_background(Game.pack.background_path("title") if Game.pack != null else "")
	title.set_portrait(root_ui.size.y > root_ui.size.x)


func _start_demo() -> void:
	title.visible = false
	stage.visible = true
	stage.dialogue.visible = true
	Game.start_demo()
	stage.bind_runner(Game.runner)


func _smoke() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if title == null or not title.visible:
		push_error("SMOKE FAILED: title missing")
		get_tree().quit(1)
		return
	_start_demo()
	await get_tree().process_frame
	await get_tree().process_frame
	var guard := 0
	while Game.runner.active and guard < 40:
		guard += 1
		if stage.dialogue.is_revealing():
			stage.dialogue.reveal_all()
		await get_tree().process_frame
		if not _sprite_sits_above_box():
			push_error("SMOKE FAILED: sprite cropped or tucked behind the dialogue box")
			get_tree().quit(1)
			return
		var choices: Array = Game.runner.view().get("choices", [])
		if choices.size() > 0:
			Game.runner.choose(0)
		else:
			Game.runner.advance()
		await get_tree().process_frame
	print("SMOKE OK")
	get_tree().quit(0)


func _sprite_sits_above_box() -> bool:
	if stage == null or not stage.visible:
		return true
	var rect := stage.characters.sprite_rect()
	if rect.size.x <= 1.0 or rect.size.y <= 1.0:
		return true
	if not stage.dialogue.visible:
		return true
	# Delivered canvases stay complete and sit in air above the dialogue chrome.
	return rect.position.y >= -0.5 and rect.end.y <= stage.dialogue.position.y + 0.5


func _run_capture() -> void:
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	await _wait_frames(8)
	await _save_shot("title")
	_start_demo()
	await _wait_frames(6)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-narration")
	# First sprite beat: C06 bust, full canvas above the box.
	if stage.dialogue.is_revealing():
		stage.dialogue.reveal_all()
	if Game.runner.active:
		Game.runner.advance()
	await _wait_frames(6)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-bust")
	# C04 bust, then the complete C05 canvas.
	if stage.dialogue.is_revealing():
		stage.dialogue.reveal_all()
	if Game.runner.active:
		Game.runner.advance()
	await _wait_frames(4)
	if stage.dialogue.is_revealing():
		stage.dialogue.reveal_all()
	if Game.runner.active:
		Game.runner.advance()
	await _wait_frames(6)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-hotaru")
	if stage.dialogue.is_revealing():
		stage.dialogue.reveal_all()
	if Game.runner.active and Game.runner.view().get("choices", []).is_empty():
		Game.runner.advance()
	await _wait_frames(6)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-full")
	get_tree().quit(0)


func _save_shot(name: String) -> void:
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var tag := _capture_tag if _capture_tag != "" else "%dx%d" % [img.get_width(), img.get_height()]
	var path := _capture_dir.path_join("%s-%s.png" % [tag, name])
	img.save_png(path)
	print("captured ", path)


func _wait_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame
