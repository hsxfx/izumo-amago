extends Node
## Boot state for 出云尼子. A new reading starts at V01_S01 and continues through the catalog.

const CATALOG_PATH := "res://content/catalog.json"
const FIRST_SCENE := "res://content/scenes/V01_S01.json"

var pack: ScriptPack
var runner: SceneRunner
var ui_hidden := false
var catalog: Array = []
var scene_index := 0
var flags: Dictionary = {}
var played_scenes: Array = []
var chain_scenes := true
var text_speed := "中"

const SETTINGS_PATH := "user://izumo_settings.cfg"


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


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	set_text_speed(str(cfg.get_value("reading", "text_speed", "中")))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("reading", "text_speed", text_speed)
	cfg.save(SETTINGS_PATH)


func _load_catalog() -> void:
	catalog.clear()
	if not FileAccess.file_exists(CATALOG_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	catalog = parsed.get("scenes", [])


func reload_pack(path: String = "") -> void:
	var scene_path := path
	if scene_path == "":
		scene_path = FIRST_SCENE if FileAccess.file_exists(FIRST_SCENE) else "res://content/V01_S01.json"
	pack = ScriptPack.load_json(scene_path)
	runner = SceneRunner.new(pack)


func start_demo() -> void:
	flags.clear()
	played_scenes.clear()
	scene_index = 0
	_open_scene(0)


func continue_after_scene() -> bool:
	flags = runner.flags.duplicate(true) if runner != null else flags
	var next_id := pack.next_scene if pack != null else ""
	var next_index := scene_index + 1
	if next_id != "":
		for i in catalog.size():
			if str(catalog[i].get("scene_id", "")) == next_id:
				next_index = i
				break
	if next_index < 0 or next_index >= catalog.size():
		return false
	_open_scene(next_index)
	return true


func _open_scene(index: int) -> void:
	scene_index = index
	var path := FIRST_SCENE
	if index >= 0 and index < catalog.size():
		path = str(catalog[index].get("path", FIRST_SCENE))
	reload_pack(path)
	played_scenes.append(pack.id)
	runner.start("", flags)


func scene_count() -> int:
	return catalog.size()
