class_name ScriptPack
extends RefCounted
## Loads either the shell pack shape or izumo-adv-normalized-1 scene files.

const BG_L01 := "res://assets/backgrounds/BG_L01_gassantoda_snowy_night_r01.jpg"

const SPRITE_FILES := {
	"SPR_C01_F04_P01_E01": "res://assets/sprites/C01_protagonist__F04__P01__E01__r02.png",
	"SPR_C01_F04_P01_E02": "res://assets/sprites/C01_protagonist__F04__P01__E02__r02.png",
	"SPR_C04_F01_P01_E01": "res://assets/sprites/C04_ohotaru__F02__P01__E01__r01.png",
	"SPR_C04_F02_P01_E01": "res://assets/sprites/C04_ohotaru__F02__P01__E01__r01.png",
	"SPR_C05_F01_P01_E01": "res://assets/sprites/C05_oho__F01__P01__E01__r01.png",
	"SPR_C06_F01_P01_E01": "res://assets/sprites/C06_tsunehisa__F01__P01__E01__r01.png",
}

const SPEAKER_ALIASES := {
	"C02_akon": "C02_okon",
	"C03_ahotaru": "C04_ohotaru",
	"C03_ohotaru": "C04_ohotaru",
	"C04_aho": "C05_oho",
	"C06_amago_tsunehisa": "C06_amago_tsunehisa",
	"C01_protagonist": "C01_protagonist",
}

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
	if str(data.get("format", "")) == "izumo-adv-normalized-1":
		pack._load_normalized(data)
	else:
		pack._load_legacy(data)
	return pack


func _load_legacy(data: Dictionary) -> void:
	id = str(data.get("id", ""))
	title = str(data.get("title", ""))
	notice = str(data.get("notice", ""))
	placeholder = bool(data.get("placeholder", false))
	start_id = str(data.get("start", ""))
	nodes = data.get("nodes", {})
	backgrounds = data.get("backgrounds", {})
	sprites = data.get("sprites", {})
	speakers = data.get("speakers", {})


func _load_normalized(data: Dictionary) -> void:
	id = str(data.get("scene_id", ""))
	title = str(data.get("title", ""))
	placeholder = false
	start_id = str(data.get("entry", ""))
	backgrounds = {
		"title": BG_L01,
		"BG_L01_T01": BG_L01,
		"stage": BG_L01,
	}
	sprites = SPRITE_FILES.duplicate()
	var raw_nodes: Array = data.get("nodes", [])
	for item in raw_nodes:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var src: Dictionary = item
		var nid := str(src.get("id", ""))
		if nid == "":
			continue
		nodes[nid] = _normalize_node(src)
		var speaker := str(src.get("speaker", ""))
		var speaker_name := str(src.get("speaker_name", ""))
		if speaker != "" and speaker_name != "":
			speakers[speaker] = speaker_name
			var canon := str(SPEAKER_ALIASES.get(speaker, speaker))
			speakers[canon] = speaker_name


func _normalize_node(src: Dictionary) -> Dictionary:
	var kind := str(src.get("type", "narration"))
	var speaker := str(src.get("speaker", ""))
	if speaker == "null":
		speaker = ""
	var presentation := "narration"
	if kind == "dialogue" or kind == "monologue":
		presentation = "spoken"
	var text := str(src.get("text", ""))
	if kind == "choice":
		text = str(src.get("prompt", text))
		presentation = "narration"
		speaker = ""
	var sprite_ids: Array = src.get("sprites", [])
	var sprite := _pick_sprite(sprite_ids, speaker)
	var choices: Array = []
	for ch in src.get("choices", []):
		if typeof(ch) != TYPE_DICTIONARY:
			continue
		choices.append({
			"text": str(ch.get("text", "")),
			"next": _text_or_empty(ch.get("next", "")),
			"effects": ch.get("effects", {}),
		})
	return {
		"id": str(src.get("id", "")),
		"type": kind,
		"presentation": presentation,
		"speaker": speaker,
		"speaker_name": str(src.get("speaker_name", "")),
		"text": text,
		"next": _text_or_empty(src.get("next", "")),
		"background": _text_or_empty(src.get("background", "BG_L01_T01")),
		"sprite": sprite,
		"sprite_ids": sprite_ids,
		"choices": choices,
		"branch": src.get("branch", {}),
	}


func _pick_sprite(sprite_ids: Array, speaker: String) -> String:
	if sprite_ids.is_empty():
		return ""
	var canon := str(SPEAKER_ALIASES.get(speaker, speaker))
	var prefix := ""
	if canon.begins_with("C01"):
		prefix = "SPR_C01"
	elif canon.begins_with("C04"):
		prefix = "SPR_C04"
	elif canon.begins_with("C05"):
		prefix = "SPR_C05"
	elif canon.begins_with("C06"):
		prefix = "SPR_C06"
	if prefix != "":
		for sid in sprite_ids:
			if str(sid).begins_with(prefix):
				return str(sid)
	# Speaker has no sheet on this beat: show the figure the line is looking at.
	return str(sprite_ids[sprite_ids.size() - 1])


func _text_or_empty(value: Variant) -> String:
	if value == null:
		return ""
	var text := str(value)
	if text == "null" or text == "<null>":
		return ""
	return text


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
	if speakers.has(speaker_id):
		return str(speakers[speaker_id])
	var canon := str(SPEAKER_ALIASES.get(speaker_id, speaker_id))
	return str(speakers.get(canon, speaker_id))


func background_path(slot: String) -> String:
	if slot == "":
		return BG_L01
	if backgrounds.has(slot):
		return str(backgrounds[slot])
	return BG_L01


func sprite_path(slot: String) -> String:
	if slot == "":
		return ""
	if sprites.has(slot):
		return str(sprites[slot])
	return str(SPRITE_FILES.get(slot, ""))
