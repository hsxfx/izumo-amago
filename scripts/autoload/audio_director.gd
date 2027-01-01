extends Node
## Drive library cues for 绯烬共犯. Music and effects sit on separate buses.

const UI_CLICK := "res://assets/audio/ui/G-UI-002_点击.ogg"
const UI_CONFIRM := "res://assets/audio/ui/G-UI-007_确认.ogg"
const UI_CANCEL := "res://assets/audio/ui/G-UI-006_取消.ogg"
const UI_CHOICE := "res://assets/audio/ui/G-UI-015_选择.ogg"

const TITLE_BGM := "res://assets/audio/bgm/GB-BGM-mysterious-ambience.ogg"
const BGM_INVESTIGATION := "res://assets/audio/bgm/GB-BGM-investigation.ogg"
const BGM_CHURCH := "res://assets/audio/bgm/GB-BGM-church.ogg"
const BGM_SHRINE := "res://assets/audio/bgm/GB-BGM-dark-shrine.ogg"
const BGM_SEWER := "res://assets/audio/bgm/GB-BGM-rat-sewer.ogg"
const BGM_TAVERN := "res://assets/audio/bgm/GB-BGM-pirate-tavern.ogg"
const BGM_NIGHT := "res://assets/audio/bgm/GC-BGM-009.ogg"
const BGM_RAIN := "res://assets/audio/bgm/GC-BGM-028.ogg"

const AMB_RAIN := "res://assets/audio/amb/G-AMB-007_雨.ogg"
const AMB_DRIP := "res://assets/audio/amb/G-AMB-012_滴水.ogg"
const AMB_STREET := "res://assets/audio/amb/G-AMB-021_远街.ogg"
const AMB_ROOM := "res://assets/audio/amb/G-AMB-026_室内底噪.ogg"

const SFX_DOOR := "res://assets/audio/sfx/G-SFX-013_门.ogg"
const SFX_PAGE := "res://assets/audio/sfx/G-SFX-018_纸页.ogg"
const SFX_STEP := "res://assets/audio/sfx/G-SFX-028_石板脚步.ogg"
const SFX_BOTTLE := "res://assets/audio/sfx/G-SFX-054_药瓶.ogg"

var _bgm: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _ui: AudioStreamPlayer
var _bgm_path := ""
var _amb_path := ""
var last_ui_path := ""
var last_bgm_path := ""


func _ready() -> void:
	_ensure_buses()
	_bgm = _player("BGM", "Music", -6.0)
	_amb = _player("AMB", "Music", -12.0)
	_sfx = _player("SFX", "Effects", -4.0)
	_ui = _player("UI", "Effects", -2.0)
	apply_volumes()


func _ensure_buses() -> void:
	_ensure_bus("Music")
	_ensure_bus("Effects")


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")


func apply_volumes() -> void:
	_set_bus("Master", Game.master_volume)
	_set_bus("Music", Game.music_volume)
	_set_bus("Effects", Game.effects_volume)


func _set_bus(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var clamped := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(index, clamped <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(clamped, 0.001)))


func _player(node_name: String, bus_name: String, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = bus_name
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
	last_ui_path = path
	_play(_ui, path, false)


func play_title() -> void:
	_loop(_bgm, TITLE_BGM, true)
	_loop(_amb, "", false)
	last_bgm_path = TITLE_BGM


func play_scene(background: String, location: String, bgm_id: String = "") -> void:
	var key := ("%s %s %s" % [background, location, bgm_id]).to_upper()
	var bgm := BGM_INVESTIGATION
	var amb := AMB_ROOM
	var cue := SFX_PAGE
	if _has(key, ["CELLAR", "暗室", "地下室", "SEWER", "下水道"]):
		bgm = BGM_SEWER
		amb = AMB_DRIP
		cue = SFX_DOOR
	elif _has(key, ["CHURCH", "教堂", "SHRINE", "祠"]):
		bgm = BGM_CHURCH
		amb = AMB_ROOM
	elif _has(key, ["TAVERN", "酒馆", "PUB"]):
		bgm = BGM_TAVERN
	elif _has(key, ["RAIN", "雨", "FOG", "雾", "ALLEY", "巷", "STREET", "街"]):
		bgm = BGM_RAIN if ResourceLoader.exists(BGM_RAIN) else TITLE_BGM
		amb = AMB_RAIN
		cue = SFX_STEP
	elif _has(key, ["WHITECHAPEL", "白教堂", "APOTHECARY", "药房"]):
		bgm = BGM_NIGHT if ResourceLoader.exists(BGM_NIGHT) else BGM_INVESTIGATION
		amb = AMB_STREET
		cue = SFX_BOTTLE
	elif _has(key, ["221B", "STUDY", "BAKER", "贝克", "SALON", "沙龙"]):
		bgm = BGM_SHRINE
		amb = AMB_ROOM
	_loop(_bgm, bgm, true)
	_loop(_amb, amb, true)
	last_bgm_path = bgm
	_play(_sfx, cue, false)


func music_playing() -> bool:
	return _bgm != null and _bgm.playing and _bgm.stream != null


func ui_playing() -> bool:
	return _ui != null and _ui.playing and _ui.stream != null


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
	if path == "" or not ResourceLoader.exists(path):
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
	return player.playing
