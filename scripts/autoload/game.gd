extends Node
## Boot state for 雾都暗蚀：绯烬共犯. A new reading starts at the prologue.

const CATALOG_PATH := "res://content/catalog.json"
const FIRST_SCENE := "res://content/scenes/V01_S01.json"
const SETTINGS_PATH := "user://fog_holmes_settings.cfg"

var pack: ScriptPack
var runner: SceneRunner
var ui_hidden := false
var catalog: Array = []
var routes: Array = []
var scene_index := 0
var flags: Dictionary = {}
var played_scenes: Array = []
var chain_scenes := true
var text_speed := "中"
var master_volume := 0.8
var music_volume := 0.7
var effects_volume := 0.8


func _ready() -> void:
	_load_settings()
	_load_catalog()
	reload_pack()


func text_cps() -> float:
	match text_speed:
		"慢":
			return 6.0
		"快":
			return 12.0
		_:
			return 8.0


func cycle_text_speed() -> void:
	match text_speed:
		"慢":
			set_text_speed("中")
		"中":
			set_text_speed("快")
		_:
			set_text_speed("慢")


func set_text_speed(speed: String) -> void:
	if speed != "慢" and speed != "中" and speed != "快":
		speed = "中"
	text_speed = speed
	_save_settings()


func volume_of(kind: String) -> float:
	match kind:
		"music":
			return music_volume
		"effects":
			return effects_volume
		_:
			return master_volume


func set_volume(kind: String, value: float) -> void:
	var clamped := clampf(value, 0.0, 1.0)
	match kind:
		"music":
			music_volume = clamped
		"effects":
			effects_volume = clamped
		_:
			master_volume = clamped
	_save_settings()
	if AudioDirector != null:
		AudioDirector.apply_volumes()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	text_speed = str(cfg.get_value("reading", "text_speed", "中"))
	if text_speed != "慢" and text_speed != "中" and text_speed != "快":
		text_speed = "中"
	master_volume = float(cfg.get_value("audio", "master", 0.8))
	music_volume = float(cfg.get_value("audio", "music", 0.7))
	effects_volume = float(cfg.get_value("audio", "effects", 0.8))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("reading", "text_speed", text_speed)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "effects", effects_volume)
	cfg.save(SETTINGS_PATH)


func _load_catalog() -> void:
	catalog.clear()
	routes.clear()
	if not FileAccess.file_exists(CATALOG_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	catalog = parsed.get("scenes", [])
	routes = parsed.get("routes", [])


func reload_pack(path: String = "") -> void:
	var scene_path := path
	if scene_path == "":
		scene_path = FIRST_SCENE
	pack = ScriptPack.load_json(scene_path)
	runner = SceneRunner.new(pack)


func start_demo() -> void:
	flags.clear()
	played_scenes.clear()
	scene_index = 0
	_open_scene_id("V01_S01")


func start_route(scene_id: String) -> void:
	_open_scene_id(scene_id)


func continue_after_scene() -> bool:
	flags = runner.flags.duplicate(true) if runner != null else flags
	var next_id := pack.next_scene if pack != null else ""
	if next_id == "" or next_id == "ROUTE_SELECT":
		return false
	_open_scene_id(next_id)
	return true


func needs_route_select() -> bool:
	return pack != null and pack.next_scene == "ROUTE_SELECT"


func _open_scene_id(scene_id: String) -> void:
	var path := FIRST_SCENE
	for i in catalog.size():
		if str(catalog[i].get("scene_id", "")) == scene_id:
			scene_index = i
			path = str(catalog[i].get("path", FIRST_SCENE))
			break
	reload_pack(path)
	played_scenes.append(pack.id)
	runner.start("", flags)


func scene_count() -> int:
	return catalog.size()
