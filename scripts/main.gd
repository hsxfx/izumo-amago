extends Node
## Boot 雾都暗蚀: title, then the opening scene.

const LANDSCAPE := Vector2i(1280, 720)
const PORTRAIT := Vector2i(720, 1280)

var ui: CanvasLayer
var root_ui: Control
var title: TitleScreen
var stage: AdvStage
var settings_panel: SettingsPanel
var route_panel: PanelContainer
var _capture_dir := ""
var _capture_tag := ""
var _capture_review := false
var _audio_check := false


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
	stage.route_select_requested.connect(_show_routes)
	title = TitleScreen.new()
	root_ui.add_child(title)
	title.start_requested.connect(_start_demo)
	title.settings_requested.connect(_open_title_settings)
	settings_panel = SettingsPanel.new()
	root_ui.add_child(settings_panel)
	route_panel = _route_panel()
	root_ui.add_child(route_panel)
	route_panel.visible = false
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
	if _capture_dir != "" and _capture_review:
		_run_review_capture.call_deferred()
	elif _capture_dir != "":
		_run_capture.call_deferred()
	elif "--smoke-test" in OS.get_cmdline_user_args():
		_smoke.call_deferred()
	elif "--walk-scenes" in OS.get_cmdline_user_args():
		_walk_scenes.call_deferred()
	elif _audio_check:
		_run_audio_check.call_deferred()
	print("startup: title after %d ms" % Time.get_ticks_msec())


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.substr("--capture-dir=".length())
		elif arg.begins_with("--capture-tag="):
			_capture_tag = arg.substr("--capture-tag=".length())
		elif arg == "--capture-review":
			_capture_review = true
		elif arg == "--audio-check":
			_audio_check = true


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
	_layout_overlays()


func _show_title() -> void:
	if Game.runner != null:
		Game.runner.active = false
	stage.visible = false
	title.visible = true
	title.set_background(Game.pack.background_path("title") if Game.pack != null else "")
	title.set_scene_title("绯烬共犯")
	title.set_portrait(root_ui.size.y > root_ui.size.x)
	title.sync_speed()
	route_panel.visible = false
	settings_panel.visible = false
	if AudioDirector != null:
		AudioDirector.play_title()
	_layout_overlays()


func _start_demo() -> void:
	title.visible = false
	route_panel.visible = false
	settings_panel.visible = false
	stage.visible = true
	stage.dialogue.visible = true
	stage.bind_runner(Game.runner)
	Game.start_demo()
	stage.bind_runner(Game.runner)


func _open_title_settings() -> void:
	settings_panel.open_panel()
	_layout_overlays()
	if AudioDirector != null:
		AudioDirector.play_ui("click")


func _show_routes() -> void:
	stage.visible = false
	title.visible = false
	route_panel.visible = true
	_layout_overlays()


func _route_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", AdvTheme.panel_style())
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	col.add_child(AdvTheme.label("选择路线", 22, AdvTheme.GOLD_SOFT, false, true))
	for row in Game.routes:
		var scene_id := str(row.get("start_scene", ""))
		var label := "%s　%s" % [str(row.get("id", "")), str(row.get("label", ""))]
		var button := AdvTheme.button(label, _begin_route.bind(scene_id), true)
		col.add_child(button)
	return panel


func _begin_route(scene_id: String) -> void:
	route_panel.visible = false
	stage.visible = true
	Game.start_route(scene_id)
	stage.bind_runner(Game.runner)


func _layout_overlays() -> void:
	if root_ui == null:
		return
	var portrait := root_ui.size.y > root_ui.size.x
	var width := 360.0 if portrait else 400.0
	if settings_panel != null:
		# Landscape title, subtitle, and menu sit on the left. Keep the volume panel off them.
		var panel_x := 24.0 if portrait else maxf(24.0, root_ui.size.x - width - 36.0)
		settings_panel.position = Vector2(panel_x, 24.0)
		settings_panel.size = Vector2(width, 230)
	if route_panel != null:
		route_panel.position = Vector2(24, 80)
		route_panel.size = Vector2(width, 360)


func _smoke() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if title == null or not title.visible:
		push_error("SMOKE FAILED: title missing")
		get_tree().quit(1)
		return
	Game.chain_scenes = false
	_start_demo()
	await get_tree().process_frame
	await get_tree().process_frame
	var guard := 0
	while Game.runner.active and guard < 240:
		guard += 1
		if stage.dialogue.is_revealing():
			stage.dialogue.reveal_all()
		await get_tree().process_frame
		if not _sprite_seated_on_box():
			push_error("SMOKE FAILED: sprite cropped, floating, or tucked behind the dialogue box")
			get_tree().quit(1)
			return
		if stage.dialogue.visible and not stage.dialogue.text_fits_above_controls():
			push_error("SMOKE FAILED: dialogue line clipped behind the control row")
			get_tree().quit(1)
			return
		var choices: Array = Game.runner.view().get("choices", [])
		if choices.size() > 0:
			Game.runner.choose(0)
		else:
			Game.runner.advance()
		await get_tree().process_frame
	if Game.runner.active:
		push_error("SMOKE FAILED: scene did not finish")
		get_tree().quit(1)
		return
	print("SMOKE OK")
	get_tree().quit(0)


func _walk_scenes() -> void:
	await get_tree().process_frame
	Game.chain_scenes = false
	var played := 0
	var failed: PackedStringArray = []
	var total := Game.scene_count()
	for i in total:
		var row: Dictionary = Game.catalog[i]
		var path := str(row.get("path", ""))
		Game.reload_pack(path)
		Game.runner.start()
		var guard := 0
		var saw_text := false
		while Game.runner.active and guard < 2500:
			guard += 1
			var view := Game.runner.view()
			if str(view.get("text", "")) != "":
				saw_text = true
			var choices: Array = view.get("choices", [])
			if choices.size() > 0:
				Game.runner.choose(int(choices[0].get("index", 0)))
			else:
				Game.runner.advance()
		if Game.runner.active or not saw_text or guard >= 2500:
			failed.append(str(row.get("scene_id", path)))
		else:
			played += 1
	print("WALK %d/%d" % [played, total])
	if failed.size() > 0:
		print("WALK FAILED ", ",".join(failed))
		get_tree().quit(1)
		return
	get_tree().quit(0)


func _sprite_seated_on_box() -> bool:
	if stage == null or not stage.visible:
		return true
	var rect := stage.characters.sprite_rect()
	if rect.size.x <= 1.0 or rect.size.y <= 1.0:
		return true
	if not stage.dialogue.visible:
		return true
	var box_top := stage.dialogue.position.y
	var whole := rect.position.y >= -1.0 and rect.position.x >= -1.0
	if stage.characters.is_full_body():
		# Full figures keep the canvas intact; visible feet stand on the box.
		return whole and rect.end.y >= box_top - 2.0 and rect.end.y <= box_top + rect.size.y * 0.08
	var seated := absf(rect.end.y - box_top) <= 2.5
	return whole and seated


func _run_capture() -> void:
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	await _wait_frames(8)
	await _save_shot("title")
	_start_demo()
	await _wait_frames(6)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-narration")
	var guard := 0
	while Game.runner.active and guard < 80:
		guard += 1
		var sprite := str(Game.runner.view().get("sprite", ""))
		if sprite.begins_with("PORTRAIT_"):
			break
		if stage.dialogue.is_revealing():
			stage.dialogue.reveal_all()
		var choices: Array = Game.runner.view().get("choices", [])
		if choices.size() > 0:
			Game.runner.choose(0)
		else:
			Game.runner.advance()
		await _wait_frames(2)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-bust")
	guard = 0
	while Game.runner.active and guard < 120:
		guard += 1
		if str(Game.runner.view().get("speaker_name", "")) != "":
			break
		if stage.dialogue.is_revealing():
			stage.dialogue.reveal_all()
		if stage.dialogue.has_more_pages():
			stage.dialogue.advance_page()
		elif Game.runner.view().get("choices", []).is_empty():
			Game.runner.advance()
		else:
			break
		await _wait_frames(2)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-spoken")
	get_tree().quit(0)


func _run_review_capture() -> void:
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	Game.set_text_speed("中")
	title.sync_speed()
	stage.dialogue._refresh_speed_label()
	await _wait_frames(8)
	await _save_shot("title")
	_open_title_settings()
	await _wait_frames(4)
	await _save_shot("title-settings")
	settings_panel.hide_panel()
	_start_demo()
	await _wait_frames(4)
	# Advance to the first line that names a glossary term, then catch it mid-reveal.
	var guard := 0
	while Game.runner.active and guard < 40:
		guard += 1
		var line := str(Game.runner.view().get("text", ""))
		if line.find("白教堂") >= 0 or line.find("贝克街") >= 0 or line.find("哈罗德") >= 0:
			break
		if stage.dialogue.is_revealing():
			stage.dialogue.reveal_all()
		if stage.dialogue.has_more_pages():
			stage.dialogue.advance_page()
		else:
			Game.runner.advance()
		await _wait_frames(2)
	await get_tree().create_timer(1.15).timeout
	await _save_shot("play-streaming")
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-finished")
	stage.open_settings()
	await _wait_frames(4)
	await _save_shot("play-settings-line")
	stage.settings_panel.hide_panel()
	stage.dialogue.open_first_term()
	await _wait_frames(6)
	await _save_shot("play-glossary")
	stage.glossary_popup.visible = false
	# Spoken line with a delivered bust, then a paginated line, then the choice.
	var guard2 := 0
	while Game.runner.active and guard2 < 40:
		guard2 += 1
		var view := Game.runner.view()
		if str(view.get("speaker_name", "")) != "" and str(view.get("sprite", "")) != "":
			break
		if stage.dialogue.is_revealing():
			stage.dialogue.reveal_all()
		if stage.dialogue.has_more_pages():
			stage.dialogue.advance_page()
		elif Game.runner.view().get("choices", []).is_empty():
			Game.runner.advance()
		else:
			break
		await _wait_frames(2)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-spoken")
	var guard3 := 0
	while Game.runner.active and guard3 < 24:
		guard3 += 1
		if str(Game.runner.view().get("text", "")).length() > 70:
			break
		if stage.dialogue.is_revealing():
			stage.dialogue.reveal_all()
		if stage.dialogue.has_more_pages():
			stage.dialogue.advance_page()
		elif Game.runner.view().get("choices", []).is_empty():
			Game.runner.advance()
		else:
			break
		await _wait_frames(2)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-page")
	var guard4 := 0
	while Game.runner.active and guard4 < 40:
		guard4 += 1
		if not Game.runner.view().get("choices", []).is_empty() and not stage.dialogue.has_more_pages():
			break
		if stage.dialogue.is_revealing():
			stage.dialogue.reveal_all()
		if stage.dialogue.has_more_pages():
			stage.dialogue.advance_page()
		elif Game.runner.view().get("choices", []).is_empty():
			Game.runner.advance()
		else:
			break
		await _wait_frames(2)
	stage.dialogue.reveal_all()
	await _wait_frames(4)
	await _save_shot("play-choice")
	stage.open_settings()
	await _wait_frames(4)
	await _save_shot("play-settings")
	get_tree().quit(0)


func _run_audio_check() -> void:
	await _wait_frames(8)
	var title_music := AudioDirector.music_playing()
	var title_path := AudioDirector.last_bgm_path
	AudioDirector.play_ui("click")
	await _wait_frames(2)
	var click_playing := AudioDirector.ui_playing()
	var click_path := AudioDirector.last_ui_path
	_start_demo()
	await _wait_frames(6)
	var scene_music := AudioDirector.music_playing()
	var scene_path := AudioDirector.last_bgm_path
	print("AUDIO title_music=%s path=%s" % [title_music, title_path])
	print("AUDIO click=%s path=%s" % [click_playing, click_path])
	print("AUDIO scene_music=%s path=%s" % [scene_music, scene_path])
	print("AUDIO volumes master=%.2f music=%.2f effects=%.2f" % [Game.master_volume, Game.music_volume, Game.effects_volume])
	if not title_music or not click_playing or not scene_music:
		push_error("AUDIO FAILED")
		get_tree().quit(1)
		return
	print("AUDIO OK")
	get_tree().quit(0)


func _show_sample_beat(speaker: String, text: String, sprite_path: String) -> void:
	stage.characters.show_sprite(sprite_path)
	stage.dialogue.present({
		"presentation": "spoken",
		"speaker_name": speaker,
		"text": text,
		"choices": [],
	})
	stage._layout()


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
