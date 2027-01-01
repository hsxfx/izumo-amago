class_name SceneRunner
extends RefCounted
## Walks a linear ADV node graph. UI reads view() and calls advance() / choose().
## Presentation stays outside this runner.

signal node_changed(view: Dictionary)
signal ended(reason: String)

var pack: ScriptPack
var node: Dictionary = {}
var node_id := ""
var active := false
var history: Array = []


func _init(p_pack: ScriptPack = null) -> void:
	pack = p_pack


func start(start_id: String = "") -> void:
	history.clear()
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
		choices.append({
			"index": i,
			"text": str(ch.get("text", "...")),
			"next": str(ch.get("next", "")),
			"enabled": true,
		})
	return {
		"id": node_id,
		"presentation": presentation,
		"speaker": speaker,
		"speaker_name": pack.speaker_name(speaker),
		"text": str(node.get("text", "")),
		"stage": str(node.get("stage", "")),
		"background": str(node.get("background", "")),
		"sprite": str(node.get("sprite", "")),
		"sprite_caption": str(node.get("sprite_caption", "")),
		"choices": choices,
		"placeholder": pack.placeholder,
	}


func advance() -> void:
	if not active or node.is_empty():
		return
	if not node.get("choices", []).is_empty():
		return
	var nxt := str(node.get("next", ""))
	if nxt == "":
		_finish("chapter_end")
		return
	_enter(nxt)


func choose(index: int) -> void:
	if not active or node.is_empty():
		return
	var raw: Array = node.get("choices", [])
	if index < 0 or index >= raw.size():
		return
	var nxt := str(raw[index].get("next", ""))
	if nxt == "":
		_finish("returned")
		return
	_enter(nxt)


func _enter(nid: String) -> void:
	if pack == null or nid == "":
		_finish("chapter_end")
		return
	var n := pack.node(nid)
	if n.is_empty():
		push_warning("Missing ADV node %s" % nid)
		_finish("missing_node")
		return
	node_id = nid
	node = n
	var v := view()
	history.append({
		"id": node_id,
		"speaker_name": v.speaker_name,
		"text": v.text,
		"stage": v.stage,
		"presentation": v.presentation,
	})
	node_changed.emit(v)


func _finish(reason: String) -> void:
	active = false
	ended.emit(reason)
