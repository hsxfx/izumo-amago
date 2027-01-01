class_name SceneRunner
extends RefCounted
## Walks a linear ADV node graph, including choices and flag branches.

signal node_changed(view: Dictionary)
signal ended(reason: String)

var pack: ScriptPack
var node: Dictionary = {}
var node_id := ""
var active := false
var history: Array = []
var flags: Dictionary = {}
var _held_sprite := ""


func _init(p_pack: ScriptPack = null) -> void:
	pack = p_pack


func start(start_id: String = "", kept_flags: Dictionary = {}) -> void:
	history.clear()
	flags = kept_flags.duplicate(true)
	_held_sprite = ""
	active = true
	var nid := start_id if start_id != "" else (pack.start_id if pack != null else "")
	_enter(nid)


func view() -> Dictionary:
	if pack == null or node.is_empty():
		return {}
	var speaker := str(node.get("speaker", ""))
	var presentation := str(node.get("presentation", "spoken" if speaker != "" else "narration"))
	if presentation != "spoken" and presentation != "narration":
		presentation = "spoken" if speaker != "" else "narration"
	if presentation == "narration":
		speaker = ""
	var choices: Array = []
	var raw: Array = node.get("choices", [])
	for i in raw.size():
		var ch: Dictionary = raw[i]
		if not _conditions_met(ch.get("conditions", null)):
			continue
		choices.append({
			"index": i,
			"text": str(ch.get("text", "...")),
			"next": str(ch.get("next", "")),
			"enabled": true,
		})
	var sprite := str(node.get("sprite", ""))
	if sprite == "":
		sprite = _held_sprite
	var speaker_name := str(node.get("speaker_name", ""))
	if speaker_name == "" or speaker_name == "null":
		speaker_name = pack.speaker_name(speaker)
	return {
		"id": node_id,
		"presentation": presentation,
		"speaker": speaker,
		"speaker_name": speaker_name if presentation == "spoken" else "",
		"text": str(node.get("text", "")),
		"stage": str(node.get("stage", "")),
		"background": str(node.get("background", "")),
		"location": str(node.get("location", "")),
		"sprite": sprite,
		"choices": choices,
		"placeholder": pack.placeholder,
	}


func advance() -> void:
	if not active or node.is_empty():
		return
	if not node.get("choices", []).is_empty():
		return
	var nxt := str(node.get("next", ""))
	if nxt == "" or nxt == "null" or nxt == "END":
		_finish("chapter_end")
		return
	_enter(nxt)


func choose(index: int) -> void:
	if not active or node.is_empty():
		return
	var raw: Array = node.get("choices", [])
	if index < 0 or index >= raw.size():
		return
	var chosen: Dictionary = raw[index]
	_apply_effects(chosen.get("effects", {}))
	var nxt := str(chosen.get("next", ""))
	if nxt == "" or nxt == "null" or nxt == "END":
		_finish("chapter_end")
		return
	_enter(nxt)


func _enter(nid: String) -> void:
	if pack == null or nid == "" or nid == "null" or nid == "END":
		_finish("chapter_end")
		return
	var n := pack.node(nid)
	if n.is_empty():
		push_warning("Missing ADV node %s" % nid)
		_finish("missing_node")
		return
	if str(n.get("type", "")) == "branch":
		_enter(_resolve_branch(n))
		return
	node_id = nid
	node = n
	var sprite := str(n.get("sprite", ""))
	if sprite != "":
		_held_sprite = sprite
	# Sound-only beats with no line advance without an empty dialogue page.
	if str(n.get("text", "")).strip_edges() == "" and n.get("choices", []).is_empty():
		var silent_next := str(n.get("next", ""))
		if silent_next == "" or silent_next == "null" or silent_next == "END":
			_finish("chapter_end")
		else:
			_enter(silent_next)
		return
	var v := view()
	history.append({
		"id": node_id,
		"speaker_name": v.speaker_name,
		"text": v.text,
		"stage": v.stage,
		"presentation": v.presentation,
	})
	node_changed.emit(v)


func _resolve_branch(n: Dictionary) -> String:
	var branch: Dictionary = n.get("branch", {})
	var flag := str(branch.get("flag", ""))
	var cases: Dictionary = branch.get("cases", {})
	var raw: Variant = flags.get(flag, "")
	var value := str(raw).to_lower() if typeof(raw) == TYPE_BOOL else str(raw)
	if cases.has(value):
		return str(cases[value])
	if cases.has(str(raw)):
		return str(cases[str(raw)])
	return str(branch.get("default", ""))


func _apply_effects(effects: Variant) -> void:
	if typeof(effects) == TYPE_ARRAY:
		for item in effects:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var row: Dictionary = item
			var var_id := str(row.get("var_id", row.get("flag", "")))
			if var_id == "":
				continue
			var op := str(row.get("op", "set"))
			var value: Variant = row.get("value", true)
			if op == "add":
				flags[var_id] = float(flags.get(var_id, 0)) + float(value)
			else:
				flags[var_id] = value
		return
	if typeof(effects) != TYPE_DICTIONARY:
		return
	var data: Dictionary = effects
	var set_flags: Variant = data.get("set_flags", {})
	if typeof(set_flags) == TYPE_DICTIONARY:
		for key in set_flags.keys():
			flags[str(key)] = set_flags[key]
	for key in data.keys():
		if str(key) == "set_flags":
			continue
		flags[str(key)] = data[key]


func _conditions_met(conditions: Variant) -> bool:
	if conditions == null or typeof(conditions) != TYPE_DICTIONARY:
		return true
	var data: Dictionary = conditions
	if data.is_empty():
		return true
	var needed: Variant = data.get("flags", data.get("requires", data))
	if typeof(needed) != TYPE_DICTIONARY:
		return true
	for key in needed.keys():
		if str(flags.get(str(key), "")) != str(needed[key]):
			return false
	return true


func _finish(reason: String) -> void:
	active = false
	ended.emit(reason)
