class_name ScriptPack
extends RefCounted
## Loads fog-holmes-normalized-1 scene files and the import lookup tables.

const BG_L01 := "res://assets/backgrounds/bg_whitechapel_apothecary_v1.jpg"
const RESOLVE_PATH := "res://content/resolve.json"

var id := ""
var title := ""
var notice := ""
var placeholder := false
var start_id := ""
var next_scene := ""
var volume_id := ""
var bgm_id := ""
var location := ""
var nodes: Dictionary = {}
var backgrounds: Dictionary = {}
var sprites: Dictionary = {}
var speakers: Dictionary = {}
var speaker_aliases: Dictionary = {}
var source_path := ""

static var _resolve: Dictionary = {}
static var _resolve_loaded := false


static func load_json(path: String) -> ScriptPack:
	var pack := ScriptPack.new()
	pack.source_path = path
	pack._ensure_resolve()
	if not FileAccess.file_exists(path):
		push_error("Missing script pack: %s" % path)
		return pack
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Script pack is not a JSON object: %s" % path)
		return pack
	var data: Dictionary = parsed
	if str(data.get("format", "")) in ["fog-holmes-normalized-1"]:
		pack._load_normalized(data)
	else:
		pack._load_legacy(data)
	return pack


func _ensure_resolve() -> void:
	if _resolve_loaded:
		speaker_aliases = _resolve.get("speaker_aliases", {})
		return
	_resolve_loaded = true
	if FileAccess.file_exists(RESOLVE_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RESOLVE_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_resolve = parsed
	speaker_aliases = _resolve.get("speaker_aliases", {})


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
	volume_id = str(data.get("volume_id", ""))
	placeholder = false
	start_id = str(data.get("entry", ""))
	next_scene = _text_or_empty(data.get("next_scene", ""))
	bgm_id = _text_or_empty(data.get("bgm_id", ""))
	location = _text_or_empty(data.get("location", ""))
	var default_bg := _text_or_empty(data.get("default_background", ""))
	if default_bg == "":
		default_bg = BG_L01
	backgrounds = {"title": default_bg, "stage": default_bg}
	var bg_table: Dictionary = _resolve.get("backgrounds", {})
	for key in bg_table.keys():
		backgrounds[str(key)] = str(bg_table[key])
	var sprite_table: Dictionary = _resolve.get("sprites", {})
	for key in sprite_table.keys():
		var row: Variant = sprite_table[key]
		if typeof(row) == TYPE_DICTIONARY:
			sprites[str(key)] = str(row.get("path", ""))
		else:
			sprites[str(key)] = str(row)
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
		if speaker != "" and speaker != "null" and speaker_name != "" and speaker_name != "null":
			speakers[speaker] = speaker_name
			var canon := str(speaker_aliases.get(speaker, speaker))
			if canon != "" and canon != "null":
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
			"conditions": ch.get("conditions", null),
		})
	var bg := _text_or_empty(src.get("background", ""))
	var bg_path := _text_or_empty(src.get("background_path", ""))
	if bg != "" and bg_path != "":
		backgrounds[bg] = bg_path
	return {
		"id": str(src.get("id", "")),
		"type": kind,
		"presentation": presentation,
		"speaker": speaker,
		"speaker_name": _text_or_empty(src.get("speaker_name", "")),
		"text": text,
		"next": _text_or_empty(src.get("next", "")),
		"background": bg,
		"location": _text_or_empty(src.get("location", "")),
		"sprite": sprite,
		"sprite_ids": sprite_ids,
		"choices": choices,
		"branch": src.get("branch", {}),
	}


func _pick_sprite(sprite_ids: Array, speaker: String) -> String:
	var canon := str(speaker_aliases.get(speaker, speaker))
	if canon == "null":
		canon = ""
	var speaker_code := _character_code(canon if canon != "" else speaker)
	if speaker_code != "":
		for sid in sprite_ids:
			if _sprite_code(str(sid)) == speaker_code and sprite_path(str(sid)) != "":
				return str(sid)
	for sid in sprite_ids:
		if sprite_path(str(sid)) != "":
			return str(sid)
	# Holmes portraits are looked up by the delivered portrait id itself.
	for sid in sprite_ids:
		if str(sid) != "":
			return str(sid)
	return ""


func _character_code(character_id: String) -> String:
	var regex := RegEx.new()
	regex.compile("C(\\d{2})")
	var found := regex.search(character_id)
	if found == null:
		return ""
	# Portrait ids are matched by the delivered file name, not by a character code.
	if speaker_aliases.has(character_id):
		var mapped: Variant = speaker_aliases[character_id]
		if mapped == null or str(mapped) in ["", "null", "<null>"]:
			return ""
	return found.get_string(1)


func _sprite_code(sprite_id: String) -> String:
	var regex := RegEx.new()
	regex.compile("SPR_C(\\d{2})")
	var found := regex.search(sprite_id)
	if found == null:
		return ""
	return found.get_string(1)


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
	var canon := str(speaker_aliases.get(speaker_id, speaker_id))
	return str(speakers.get(canon, speaker_id))


func background_path(slot: String) -> String:
	if slot == "":
		return ""
	if backgrounds.has(slot):
		return str(backgrounds[slot])
	var table: Dictionary = _resolve.get("backgrounds", {})
	if table.has(slot):
		return str(table[slot])
	return ""


func sprite_path(slot: String) -> String:
	if slot == "":
		return ""
	if sprites.has(slot):
		return str(sprites[slot])
	return ""
