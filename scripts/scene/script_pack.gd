class_name ScriptPack
extends RefCounted
## Pack-driven ADV script. The shell demo is a placeholder pack, not the Izumo story.

var id := ""
var title := ""
var notice := ""
var placeholder := false
var start_id := ""
var nodes: Dictionary = {}
var backgrounds: Dictionary = {}
var sprites: Dictionary = {}
var speakers: Dictionary = {}
var source_path := ""


static func load_json(path: String) -> ScriptPack:
	var pack := ScriptPack.new()
	pack.source_path = path
	if not FileAccess.file_exists(path):
		push_error("Missing script pack: %s" % path)
		return pack
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Script pack is not a JSON object: %s" % path)
		return pack
	var data: Dictionary = parsed
	pack.id = str(data.get("id", ""))
	pack.title = str(data.get("title", ""))
	pack.notice = str(data.get("notice", ""))
	pack.placeholder = bool(data.get("placeholder", false))
	pack.start_id = str(data.get("start", ""))
	pack.nodes = data.get("nodes", {})
	pack.backgrounds = data.get("backgrounds", {})
	pack.sprites = data.get("sprites", {})
	pack.speakers = data.get("speakers", {})
	return pack


func node(node_id: String) -> Dictionary:
	if node_id == "" or not nodes.has(node_id):
		return {}
	var n: Dictionary = nodes[node_id]
	n = n.duplicate(true)
	n["id"] = node_id
	return n


func speaker_name(speaker_id: String) -> String:
	if speaker_id == "":
		return ""
	return str(speakers.get(speaker_id, speaker_id))


func background_path(slot: String) -> String:
	return str(backgrounds.get(slot, ""))


func sprite_path(slot: String) -> String:
	return str(sprites.get(slot, ""))
