extends Node
## Temporary ADV library cues. Only files listed as uploaded in the audio plan.

const UI_CLICK := "res://assets/audio/ui/G-UI-002_点击.ogg"
const UI_CONFIRM := "res://assets/audio/ui/G-UI-007_确认.ogg"
const UI_CANCEL := "res://assets/audio/ui/G-UI-006_取消.ogg"
const UI_CHOICE := "res://assets/audio/ui/G-UI-015_选择.ogg"

var _bgm: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _ui: AudioStreamPlayer
var _bgm_path := ""
var _amb_path := ""


func _ready() -> void:
	_bgm = _player("BGM", -8.0)
	_amb = _player("AMB", -14.0)
	_sfx = _player("SFX", -6.0)
	_ui = _player("UI", -4.0)


func _player(bus_name: String, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = bus_name
	player.volume_db = volume_db
	add_child(player)
	return player


func play_ui(kind: String) -> void:
	var path := UI_CLICK
	match kind:
		"confirm":
			path = UI_CONFIRM
		"cancel":
			path = UI_CANCEL
		"choice":
			path = UI_CHOICE
	_play(_ui, path, false)


func play_scene(background: String, location: String) -> void:
	var key := ("%s %s" % [background, location]).to_upper()
	var bgm := "res://assets/audio/bgm/GB-BGM-dark-shrine.ogg"
	var amb := ""
	if _has(key, ["RAIN", "雨"]):
		amb = "res://assets/audio/amb/G-AMB-007_雨.ogg"
		bgm = "res://assets/audio/bgm/GB-BGM-mysterious-ambience.ogg"
	elif _has(key, ["SNOW", "WINTER", "雪"]):
		bgm = "res://assets/audio/bgm/GB-CG-lost.ogg"
	elif _has(key, ["PORT", "HARBOR", "SEA", "SHIP", "港", "船"]):
		bgm = "res://assets/audio/bgm/GB-BGM-pirate-tavern.ogg"
		amb = "res://assets/audio/amb/G-AMB-018_岸浪.ogg"
	elif _has(key, ["TAVERN", "SAKE", "酒"]):
		bgm = "res://assets/audio/bgm/GB-BGM-pirate-tavern.ogg"
		amb = "res://assets/audio/amb/G-AMB-026_室内底噪.ogg"
	elif _has(key, ["SIEGE", "BATTLE", "FIRE", "CASTLE"]):
		bgm = "res://assets/audio/bgm/GB-BGM-rat-sewer.ogg"
	elif _has(key, ["LEDGER", "BREWERY", "ACCOUNT", "账"]):
		bgm = "res://assets/audio/bgm/GB-BGM-investigation.ogg"
	elif _has(key, ["SHRINE", "TEMPLE", "寺", "社"]):
		bgm = "res://assets/audio/bgm/GB-BGM-church.ogg"
	_loop(_bgm, bgm, true)
	_loop(_amb, amb, false)
	if _has(key, ["GATE", "DOOR", "门"]):
		_play(_sfx, "res://assets/audio/sfx/G-SFX-013_门.ogg", false)


func stop_all() -> void:
	_bgm.stop()
	_amb.stop()
	_bgm_path = ""
	_amb_path = ""


func _has(blob: String, words: Array) -> bool:
	for word in words:
		if blob.find(str(word).to_upper()) >= 0:
			return true
	return false


func _loop(player: AudioStreamPlayer, path: String, music: bool) -> void:
	if path == "":
		player.stop()
		if music:
			_bgm_path = ""
		else:
			_amb_path = ""
		return
	var current := _bgm_path if music else _amb_path
	if current == path and player.playing:
		return
	if not _play(player, path, true):
		return
	if music:
		_bgm_path = path
	else:
		_amb_path = path


func _play(player: AudioStreamPlayer, path: String, loop: bool) -> bool:
	if path == "" or not ResourceLoader.exists(path):
		return false
	var stream := load(path)
	if stream == null:
		return false
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop
	player.stream = stream
	player.play()
	return true
