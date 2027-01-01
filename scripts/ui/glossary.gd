class_name Glossary
extends RefCounted
## Loads script glossary entries and marks terms in a dialogue line.

const PATH := "res://content/glossary.json"

static var _loaded := false
static var entries: Dictionary = {}
static var terms: Array = []


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	entries = data.get("entries", {})
	terms = data.get("terms", [])


static func entry(entry_id: String) -> Dictionary:
	ensure()
	var row: Variant = entries.get(entry_id, {})
	if typeof(row) == TYPE_DICTIONARY:
		return row
	return {}


static func mark(text: String) -> String:
	## Wrap known terms. Longer terms win, and a term is marked once per line of source.
	ensure()
	if text == "":
		return ""
	var taken: Array = []
	taken.resize(text.length())
	for i in text.length():
		taken[i] = false
	var hits: Array = []
	for row in terms:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var term := str(row.get("term", ""))
		var entry_id := str(row.get("id", ""))
		if term.length() < 2 or entry_id == "":
			continue
		var from := 0
		while true:
			var at := text.find(term, from)
			if at < 0:
				break
			var overlap := false
			for i in range(at, at + term.length()):
				if taken[i]:
					overlap = true
					break
			if not overlap:
				for i in range(at, at + term.length()):
					taken[i] = true
				hits.append({"at": at, "len": term.length(), "id": entry_id, "term": term})
			from = at + term.length()
	hits.sort_custom(func(a, b): return int(a["at"]) < int(b["at"]))
	var out := ""
	var cursor := 0
	for hit in hits:
		var at := int(hit["at"])
		out += _style_plain(text.substr(cursor, at - cursor))
		out += "[url=%s][u][color=#ffd978]%s[/color][/u][/url]" % [str(hit["id"]), _escape(str(hit["term"]))]
		cursor = at + int(hit["len"])
	out += _style_plain(text.substr(cursor))
	return out


static func _style_plain(text: String) -> String:
	var escaped := _escape(text)
	escaped = _paint_pair(escaped, "「", "」")
	escaped = _paint_pair(escaped, "『", "』")
	escaped = _paint_pair(escaped, "【", "】")
	return escaped


static func _paint_pair(text: String, open_mark: String, close_mark: String) -> String:
	var out := ""
	var cursor := 0
	while true:
		var start := text.find(open_mark, cursor)
		if start < 0:
			out += text.substr(cursor)
			break
		var end := text.find(close_mark, start + open_mark.length())
		if end < 0:
			out += text.substr(cursor)
			break
		out += text.substr(cursor, start - cursor)
		var inner := text.substr(start, end + close_mark.length() - start)
		out += "[b][color=#ffe7b0]%s[/color][/b]" % inner
		cursor = end + close_mark.length()
	return out


static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
