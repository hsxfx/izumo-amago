extends Node
## Boot state for the ADV shell. Loads the placeholder pack until a later worker
## drops in the real 出云尼子 script.

const PACK_PATH := "res://content/shell_demo.json"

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
