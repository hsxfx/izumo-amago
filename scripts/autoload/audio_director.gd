extends Node
## Temporary ADV library cues. Only files listed as uploaded in the audio plan.

const UI_CLICK := "res://assets/audio/ui/click.wav"
const UI_CONFIRM := "res://assets/audio/ui/confirm.wav"
const UI_CANCEL := "res://assets/audio/ui/cancel.wav"
const UI_CHOICE := "res://assets/audio/ui/choice.wav"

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
	var bgm := "res://assets/audio/bgm/fog_street.wav"
	var amb := ""
	if _has(key, ["OPIUM", "WHITECHAPEL", "白教堂", "烟"]):
		bgm = "res://assets/audio/bgm/fog_rain.wav"
	elif _has(key, ["221B", "STUDY", "BAKER", "贝克"]):
		bgm = "res://assets/audio/bgm/fog_study.wav"
	elif _has(key, ["CELLAR", "暗室", "地下室"]):
		bgm = "res://assets/audio/bgm/fog_cellar.wav"
	elif _has(key, ["DARTMOOR", "MOOR", "达特", "沼泽", "REICHENBACH", "瀑布"]):
		bgm = "res://assets/audio/bgm/fog_moor.wav"
	elif _has(key, ["RAIN", "雨", "ALLEY", "巷", "FOG", "雾"]):
		bgm = "res://assets/audio/bgm/fog_rain.wav"
	_loop(_bgm, bgm, true)
	_loop(_amb, amb, false)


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
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
	player.stream = stream
	player.play()
	return true
