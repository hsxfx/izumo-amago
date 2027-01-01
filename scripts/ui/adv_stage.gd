class_name AdvStage
extends Control
## ADV reading stage: full-bleed background, complete sprite canvas, dialogue box.

signal title_requested
signal route_select_requested

var backdrop: AdvBackdrop
var characters: CharacterLayer
var dialogue: DialogueBox
var glossary_popup: GlossaryPopup
var history_panel: PanelContainer
var history_label: Label
var help_panel: PanelContainer
var settings_panel: SettingsPanel
var _ui_hidden := false
var _skip := false
var _auto_wait := 0.0
var _safe := Rect2()
var _glossary_preview := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_stage_gui_input)
	backdrop = AdvBackdrop.new()
	add_child(backdrop)
	characters = CharacterLayer.new()
	add_child(characters)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	glossary_popup = GlossaryPopup.new()
	add_child(glossary_popup)
	history_panel = _overlay_panel()
	history_label = AdvTheme.label("", 18, AdvTheme.PAPER, true)
	history_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	history_panel.add_child(history_label)
	add_child(history_panel)
	help_panel = _overlay_panel()
	var help := AdvTheme.label("点击或按空格：先显示全文，再进入下一句。\n标出的词可以点开或悬停查看。词条开在对话框上方。\n语速：在慢、中、快之间切换出字速度。\n自动：全文出现后稍候前进。\n跳过：快进到选择或结束。\n隐藏：收起对话框，再点一次恢复。\n回看：查看已经读过的句子。", 18, AdvTheme.PAPER, true)
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_panel.add_child(help)
	add_child(help_panel)
	history_panel.visible = false
	help_panel.visible = false
	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	dialogue.advance_requested.connect(_on_advance)
	dialogue.choice_requested.connect(_on_choice)
	dialogue.skip_requested.connect(func(): _skip = true)
	dialogue.hide_requested.connect(_toggle_hide)
	dialogue.history_requested.connect(_toggle_history)
	dialogue.title_requested.connect(func(): title_requested.emit())
	dialogue.settings_requested.connect(open_settings)
	dialogue.glossary_requested.connect(_open_glossary)
	dialogue.layout_requested.connect(_layout)
	resized.connect(_layout)
	set_process(true)
	set_process_unhandled_input(true)


func bind_runner(runner: SceneRunner) -> void:
	if runner == null:
		return
	if not runner.node_changed.is_connected(_on_node):
		runner.node_changed.connect(_on_node)
	if not runner.ended.is_connected(_on_ended):
		runner.ended.connect(_on_ended)
	if runner.active and not runner.node.is_empty():
		_on_node(runner.view())


func open_help() -> void:
	help_panel.visible = true
	_layout()


func open_settings() -> void:
	settings_panel.open_panel()
	_layout()


func _overlay_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", AdvTheme.panel_style())
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			p.visible = false
	)
	return p


func _on_node(view: Dictionary) -> void:
	visible = true
	_ui_hidden = false
	dialogue.visible = true
	var bg_slot := str(view.get("background", ""))
	if bg_slot == "":
		bg_slot = "stage"
	if bg_slot != "":
		var bg_path := Game.pack.background_path(bg_slot) if Game.pack != null else ""
		if bg_path == "" and Game.pack != null:
			bg_path = Game.pack.background_path("stage")
		backdrop.show_path(bg_slot, bg_path)
		if AudioDirector != null:
			var bgm_id := Game.pack.bgm_id if Game.pack != null else ""
			AudioDirector.play_scene(bg_slot, str(view.get("location", "")), bgm_id)
	var sprite_slot := str(view.get("sprite", ""))
	var sprite_path := Game.pack.sprite_path(sprite_slot) if Game.pack != null else ""
	characters.show_sprite(sprite_path)
	dialogue.present(view)
	_layout()


func _on_ended(reason: String) -> void:
	if reason == "returned" or reason == "chapter_end":
		if Game.chain_scenes and Game.needs_route_select():
			route_select_requested.emit()
			return
		if Game.chain_scenes and Game.continue_after_scene():
			bind_runner(Game.runner)
			return
		if AudioDirector != null:
			AudioDirector.stop_all()
		title_requested.emit()


func _open_glossary(entry_id: String, anchor: Vector2) -> void:
	# A hover preview must not replace a note the player opened by clicking a term.
	if glossary_popup.visible and dialogue.glossary_from_hover and not _glossary_preview:
		return
	_glossary_preview = dialogue.glossary_from_hover
	glossary_popup.open_entry(entry_id, anchor, Rect2(Vector2.ZERO, size), Rect2(dialogue.position, dialogue.size))


func _on_advance() -> void:
	if glossary_popup.visible:
		var preview := _glossary_preview
		glossary_popup.visible = false
		_glossary_preview = false
		# Hover may open a note. The next click still advances.
		if not preview:
			return
	if history_panel.visible:
		history_panel.visible = false
		return
	if help_panel.visible:
		help_panel.visible = false
		return
	if settings_panel.visible:
		settings_panel.hide_panel()
		return
	if _ui_hidden:
		_toggle_hide()
		return
	if dialogue.is_revealing():
		dialogue.reveal_all()
		return
	if dialogue.advance_page():
		_layout()
		return
	if Game.runner != null and not Game.runner.view().get("choices", []).is_empty():
		return
	if AudioDirector != null:
		AudioDirector.play_ui("click")
	if Game.runner != null:
		Game.runner.advance()


func _on_choice(index: int) -> void:
	if dialogue.is_revealing():
		dialogue.reveal_all()
		return
	if AudioDirector != null:
		AudioDirector.play_ui("choice")
	if Game.runner != null:
		Game.runner.choose(index)


func _toggle_hide() -> void:
	_ui_hidden = not _ui_hidden
	dialogue.visible = not _ui_hidden
	Game.ui_hidden = _ui_hidden


func _toggle_history() -> void:
	if Game.runner == null:
		return
	var lines: PackedStringArray = []
	for row in Game.runner.history:
		var name := str(row.get("speaker_name", ""))
		var text := str(row.get("text", ""))
		lines.append(("%s  %s" % [name, text]) if name != "" else text)
	history_label.text = "\n\n".join(lines)
	history_panel.visible = true
	_layout()


func _process(delta: float) -> void:
	if not visible or Game.runner == null or not Game.runner.active:
		return
	if _skip:
		if dialogue.is_revealing():
			dialogue.reveal_all()
		elif Game.runner.view().get("choices", []).is_empty():
			Game.runner.advance()
		else:
			_skip = false
		return
	if dialogue.is_auto() and not dialogue.is_revealing() and not dialogue.has_more_pages() and Game.runner.view().get("choices", []).is_empty():
		_auto_wait += delta
		if _auto_wait >= 1.15:
			_auto_wait = 0.0
			Game.runner.advance()
	else:
		_auto_wait = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept"):
		_on_advance()
		get_viewport().set_input_as_handled()


func _on_stage_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_advance()
		accept_event()


func _layout() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	_safe = _safe_rect()
	var portrait := size.y > size.x
	dialogue.set_portrait(portrait)
	var side := 16.0 if portrait else 36.0
	dialogue.size = Vector2(_safe.size.x - side * 2.0, 180.0)
	dialogue.reflow()
	var max_h := size.y * (0.72 if portrait else 0.62)
	var box_h := dialogue.preferred_height(portrait)
	var min_h := 204.0 if portrait else 148.0
	if not portrait:
		# Landscape follows the current page instead of keeping a fixed empty band.
		box_h = dialogue.fitted_height()
	box_h = clampf(box_h, min_h, max_h)
	dialogue.position = Vector2(_safe.position.x + side, _safe.position.y + _safe.size.y - box_h - 12.0)
	dialogue.size = Vector2(_safe.size.x - side * 2.0, box_h)
	dialogue.reflow()
	if not portrait:
		box_h = clampf(dialogue.fitted_height(), min_h, max_h)
		dialogue.position = Vector2(_safe.position.x + side, _safe.position.y + _safe.size.y - box_h - 12.0)
		dialogue.size = Vector2(_safe.size.x - side * 2.0, box_h)
		dialogue.reflow()
	# If wrapping still needs more room, grow the box so the last line stays above the controls.
	var guard := 0
	while not dialogue.text_fits_above_controls() and box_h < max_h and guard < 8:
		guard += 1
		box_h = minf(max_h, box_h + 18.0)
		dialogue.position = Vector2(_safe.position.x + side, _safe.position.y + _safe.size.y - box_h - 12.0)
		dialogue.size = Vector2(_safe.size.x - side * 2.0, box_h)
		dialogue.reflow()
	characters.set_safe_and_box(_safe, dialogue.position.y)
	for panel in [history_panel, help_panel]:
		panel.position = Vector2(_safe.position.x + side, _safe.position.y + 16.0)
		panel.size = Vector2(_safe.size.x - side * 2.0, dialogue.position.y - _safe.position.y - 28.0)
	if settings_panel != null:
		var panel_w := minf(420.0, _safe.size.x - side * 2.0)
		var panel_h := 220.0
		var panel_top := _safe.position.y + 24.0
		# Stay above the dialogue box so the line being read remains visible.
		var room := dialogue.position.y - panel_top - 16.0
		if room > 120.0:
			panel_h = minf(panel_h, room)
		settings_panel.position = Vector2(_safe.position.x + side, panel_top)
		settings_panel.size = Vector2(panel_w, panel_h)


func _safe_rect() -> Rect2:
	var rect := Rect2(Vector2.ZERO, size)
	if DisplayServer.has_feature(DisplayServer.FEATURE_ORIENTATION) or OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := DisplayServer.window_get_size()
		if win.x > 0 and win.y > 0 and safe.size.x > 0:
			var sx := size.x / float(win.x)
			var sy := size.y / float(win.y)
			rect = Rect2(safe.position.x * sx, safe.position.y * sy, safe.size.x * sx, safe.size.y * sy)
	return rect
