extends Node

var _ui_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer

var _s_click: AudioStream
var _s_open: AudioStream
var _s_close: AudioStream
var _s_trade: AudioStream
var _s_quest: AudioStream
var _s_item: AudioStream
var _s_flip: AudioStream

var _music_started: bool = false
var _swell_timer: float = 0.0
var _base_music_db: float = -21.0
var _swell_music_db: float = -10.5


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_s_click = load("res://assets/audio/sfx/ui_click.wav")
	_s_open = load("res://assets/audio/sfx/ui_open.wav")
	_s_close = load("res://assets/audio/sfx/ui_close.wav")
	_s_trade = load("res://assets/audio/sfx/trade_chime.wav")
	_s_quest = load("res://assets/audio/sfx/quest_complete.wav")
	_s_item = load("res://assets/audio/sfx/item_use.wav")
	_s_flip = load("res://assets/audio/sfx/journal_flip.wav")

	_ui_player = AudioStreamPlayer.new()
	_ui_player.volume_db = -5.0
	add_child(_ui_player)

	var music_stream := load("res://assets/audio/valley_music.ogg")
	if music_stream is AudioStreamOggVorbis:
		(music_stream as AudioStreamOggVorbis).loop = true
	_music_player = AudioStreamPlayer.new()
	_music_player.stream = music_stream
	_music_player.volume_db = _base_music_db
	add_child(_music_player)

	_start_music_deferred()


func _start_music_deferred() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if _music_player != null and _music_player.stream != null and not _music_player.playing:
		_music_player.play()
		_music_started = true


func _input(event: InputEvent) -> void:
	if not _music_started and (event is InputEventKey or event is InputEventMouseButton):
		if _music_player != null and _music_player.stream != null and not _music_player.playing:
			_music_player.play()
			_music_started = true


func _process(delta: float) -> void:
	if _music_player == null:
		return
	if _swell_timer > 0.0:
		_swell_timer -= delta
		_music_player.volume_db = lerpf(_music_player.volume_db, _swell_music_db, delta * 2.2)
	else:
		var target := _base_music_db if GameState.has_entered_valley else (_base_music_db + 3.0)
		_music_player.volume_db = lerpf(_music_player.volume_db, target, delta * 1.1)


func trigger_music_swell(duration: float = 9.0) -> void:
	_swell_timer = maxf(_swell_timer, duration)


func _play(stream: AudioStream, vol_db: float = -5.0, pitch: float = 1.0) -> void:
	if stream == null or _ui_player == null:
		return
	_ui_player.stream = stream
	_ui_player.volume_db = vol_db
	_ui_player.pitch_scale = pitch
	_ui_player.play()


func play_ui_click() -> void:
	_play(_s_click, -7.0, randf_range(0.96, 1.04))


func play_ui_open() -> void:
	_play(_s_open, -5.0, 1.0)


func play_ui_close() -> void:
	_play(_s_close, -6.0, 1.0)


func play_journal_flip() -> void:
	_play(_s_flip, -4.5, randf_range(0.97, 1.03))


func play_trade_chime() -> void:
	_play(_s_trade, -4.0, 1.0)


func play_quest_complete() -> void:
	_play(_s_quest, -3.5, 1.0)
	trigger_music_swell(11.0)


func play_item_use() -> void:
	_play(_s_item, -4.5, 1.0)
