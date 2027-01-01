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
	# A delivered scene can gate every choice on a flag the script never sets.
	# Keep the written options available so the scene can still be finished.
	if choices.is_empty() and not raw.is_empty():
		for i in raw.size():
			var ch: Dictionary = raw[i]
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
		# Some scenes point at the next scene's opening node. That ends this scene.
		_finish("chapter_end")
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
			if typeof(item) == TYPE_STRING:
				_apply_effect_text(str(item))
				continue
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var row: Dictionary = item
			var var_id := str(row.get("var_id", row.get("flag_id", row.get("flag", ""))))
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
	elif typeof(set_flags) == TYPE_ARRAY:
		for item in set_flags:
			flags[str(item)] = true
	for key in data.keys():
		if str(key) == "set_flags":
			continue
		flags[str(key)] = data[key]


func _apply_effect_text(text: String) -> void:
	var raw := text.strip_edges()
	if raw == "":
		return
	if raw.begins_with("flag:"):
		var body := raw.substr(5)
		var split := body.split("=", true, 1)
		flags[split[0]] = split[1] if split.size() > 1 else true
		return
	if raw.contains(":"):
		var parts := raw.split(":", true, 1)
		flags[parts[1]] = true
		return
	flags[raw] = true


func _conditions_met(conditions: Variant) -> bool:
	if conditions == null:
		return true
	if typeof(conditions) == TYPE_ARRAY:
		for item in conditions:
			if not _conditions_met(item):
				return false
		return true
	if typeof(conditions) == TYPE_STRING:
		return _flag_truthy(str(conditions))
	if typeof(conditions) != TYPE_DICTIONARY:
		return true
	var data: Dictionary = conditions
	if data.is_empty():
		return true
	if data.has("flag_id"):
		var flag_id := str(data.get("flag_id", ""))
		var expected: Variant = data.get("value", true)
		return str(flags.get(flag_id, false)) == str(expected) or flags.get(flag_id, false) == expected
	if data.has("all") or data.has("fallback_visible"):
		var all_rows: Variant = data.get("all", [])
		if typeof(all_rows) == TYPE_ARRAY and (all_rows as Array).is_empty():
			return bool(data.get("fallback_visible", true))
		return _conditions_met(all_rows)
	var needed: Variant = data.get("flags", data.get("requires", data))
	if typeof(needed) != TYPE_DICTIONARY:
		return true
	for key in needed.keys():
		if not _condition_pair(str(key), needed[key]):
			return false
	return true


func _condition_pair(key: String, expected: Variant) -> bool:
	if key in ["has_item", "has_clue", "flag", "location"]:
		return _flag_truthy(str(expected)) or str(flags.get(key, "")) == str(expected)
	if typeof(expected) == TYPE_STRING and _is_compare(str(expected)):
		return _compare_number(float(flags.get(key, 0)), str(expected))
	if typeof(expected) == TYPE_BOOL:
		return _flag_truthy(key) == bool(expected)
	if not flags.has(key):
		return false
	var actual: Variant = flags[key]
	if typeof(actual) == typeof(expected):
		return actual == expected
	return str(actual) == str(expected)


func _flag_truthy(key: String) -> bool:
	if key == "":
		return false
	if not flags.has(key):
		return false
	var value: Variant = flags[key]
	if typeof(value) == TYPE_BOOL:
		return bool(value)
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return float(value) != 0.0
	var text := str(value)
	return text != "" and text != "false" and text != "0"


func _is_compare(text: String) -> bool:
	var trimmed := text.strip_edges()
	return trimmed.begins_with(">=") or trimmed.begins_with("<=") or trimmed.begins_with(">") or trimmed.begins_with("<") or trimmed.begins_with("==") or trimmed.begins_with("!=")


func _compare_number(actual: float, expression: String) -> bool:
	var trimmed := expression.strip_edges()
	var op := ""
	var rest := trimmed
	for candidate in [">=", "<=", "==", "!=", ">", "<"]:
		if trimmed.begins_with(candidate):
			op = candidate
			rest = trimmed.substr(candidate.length()).strip_edges()
			break
	if op == "" or not rest.is_valid_float():
		return false
	var target := float(rest)
	match op:
		">=":
			return actual >= target
		"<=":
			return actual <= target
		">":
			return actual > target
		"<":
			return actual < target
		"!=":
			return actual != target
		_:
			return actual == target


func _finish(reason: String) -> void:
	active = false
	ended.emit(reason)
