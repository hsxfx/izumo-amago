extends Node
## Boot state for 出云尼子. Opens on the first delivered scene, V01_S01.

const PACK_PATH := "res://content/V01_S01.json"

var pack: ScriptPack
var runner: SceneRunner
var ui_hidden := false


func _ready() -> void:
	reload_pack()


func reload_pack() -> void:
	pack = ScriptPack.load_json(PACK_PATH)
	runner = SceneRunner.new(pack)


func start_demo() -> void:
	if runner == null:
		reload_pack()
	runner.start()
