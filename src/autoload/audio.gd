extends Node

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const THEME_MUSIC := "res://assets/audio/music/ice_waltz.wav"
const THEME_LAYERS := [
	"res://assets/audio/music/ice_waltz_drive.wav",
	"res://assets/audio/music/ice_waltz_lead.wav",
]
const POOL_SIZE := 12
const MUSIC_VOLUME_DB := -8.0
const DUCK_DB := -7.0
const SILENT_DB := -60.0
const AMBIENCE_DUCK_DB := -5.0
const LISTENER_REACH := 90.0

var _streams := {}
var _fetching := {}
var _pool: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music: AudioStreamPlayer
var _music_old: AudioStreamPlayer
var _music_tween: Tween
var _theme: AudioStreamSynchronized
var _layer_db: Array[float] = []
var _layer_tweens := {}
var _ambience: AudioStreamPlayer
var _ambience_tween: Tween
var _ambience_db := SILENT_DB
var _web := OS.has_feature("web")
var _theme_base: AudioStream
var _layer_players: Array[AudioStreamPlayer] = []
var _theme_player: AudioStreamPlayer
var _music_started_usec := 0
var _music_from := 0.0
var _web_position_live := false
var _voice: AudioStreamPlayer
var _voice_meter: AudioEffectSpectrumAnalyzerInstance
var _duck := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in POOL_SIZE:
		_pool.append(_player(&"SFX"))
	_music = _player(&"Music", MUSIC_VOLUME_DB)
	_music_old = _player(&"Music", SILENT_DB)
	_ambience = _player(&"SFX", SILENT_DB)
	_voice = _player(&"Voice")
	_prefetch_sfx()


func _process(delta: float) -> void:
	var target := 1.0 if _voice.playing else 0.0
	_duck = move_toward(_duck, target, delta * (6.0 if target > _duck else 1.5))
	var bus := AudioServer.get_bus_index(&"Music")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, Settings.volume_db(Settings.volume(&"music")) + DUCK_DB * _duck)
	if _ambience.playing:
		_ambience.volume_db = _ambience_db + AMBIENCE_DUCK_DB * _duck
	if _web:
		_update_web_layers()
	if not _fetching.is_empty():
		_collect_fetched()


func play(sfx: StringName, pitch_variation := 0.08, volume_db := 0.0) -> void:
	play_at_pitch(sfx, 1.0 + randf_range(-pitch_variation, pitch_variation), volume_db)


func play_at_pitch(sfx: StringName, pitch: float, volume_db := 0.0) -> void:
	var stream := _get_stream(sfx)
	if stream == null:
		return
	var player := _pool[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


func play_at(sfx: StringName, at: Vector3, pitch_variation := 0.08, volume_db := 0.0, near := 8.0, far := 24.0) -> void:
	var gain := clampf(1.0 - (listener_point().distance_to(at) - near) / (far - near), 0.0, 1.0)
	if gain <= 0.02:
		return
	play(sfx, pitch_variation, volume_db + linear_to_db(gain))


func listener_point() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.INF
	var origin := camera.global_position
	var forward := -camera.global_basis.z
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL and forward.y < -0.05 and origin.y > 0.5:
		return origin + forward * minf((origin.y - 0.5) / -forward.y, LISTENER_REACH)
	return origin + forward * 4.0


func play_music(path: String, fade := 0.0, from_position := 0.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = _theme_stream() if path == THEME_MUSIC else _looping(load(path))
	if _music.stream == stream and _music.playing:
		return
	if _music_tween:
		_music_tween.kill()
	if fade <= 0.0:
		_music_old.stop()
		_music.stream = stream
		_music.volume_db = MUSIC_VOLUME_DB
		_start_music(from_position)
		return
	var old := _music
	_music = _music_old
	_music_old = old
	_music.stream = stream
	_music.volume_db = SILENT_DB
	_start_music(from_position)
	_music_tween = create_tween().set_parallel()
	_music_tween.tween_property(_music, "volume_db", MUSIC_VOLUME_DB, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_music_tween.tween_property(_music_old, "volume_db", SILENT_DB, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_music_tween.chain().tween_callback(_music_old.stop)


func music_path(track: String) -> String:
	for extension in ["ogg", "wav", "mp3"]:
		var path: String = MUSIC_DIR + track + "." + extension
		if ResourceLoader.exists(path):
			return path
	return ""


func _start_music(from_position: float) -> void:
	_music.play(from_position)
	_music_started_usec = Time.get_ticks_usec()
	_music_from = from_position
	_web_position_live = false
	if _web and _music.stream == _theme_base:
		_theme_player = _music
		for player in _layer_players:
			player.volume_db = SILENT_DB
			player.play(from_position)
		_update_web_layers()


func _update_web_layers() -> void:
	var theme_on := _theme_player != null and _theme_player.playing and _theme_player.stream == _theme_base
	for i in _layer_players.size():
		var player := _layer_players[i]
		if not theme_on:
			if player.playing:
				player.stop()
			continue
		var db := maxf(_theme_player.volume_db + _layer_db[i + 1], SILENT_DB)
		if not is_equal_approx(player.volume_db, db):
			player.volume_db = db


func set_music_layer(layer: int, audible: bool, fade_time := 0.8) -> void:
	if layer >= _layer_db.size():
		return
	var target := 0.0 if audible else SILENT_DB
	if is_equal_approx(_layer_db[layer], target):
		return
	if _layer_tweens.has(layer):
		(_layer_tweens[layer] as Tween).kill()
	var tween := create_tween()
	tween.tween_method(_set_layer_db.bind(layer), _layer_db[layer], target, fade_time) \
		.set_trans(Tween.TRANS_EXPO if audible else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_layer_tweens[layer] = tween


func is_music_layer_on(layer: int) -> bool:
	return layer < _layer_db.size() and _layer_db[layer] > SILENT_DB * 0.5


func music_time() -> float:
	if not _music.playing:
		return -1.0
	if _web:
		var reported := _music.get_playback_position()
		if reported > 0.0:
			_web_position_live = true
		if _web_position_live:
			return reported
		var elapsed := _music_from + (Time.get_ticks_usec() - _music_started_usec) / 1000000.0
		var length := _music.stream.get_length() if _music.stream else 0.0
		return fposmod(elapsed, length) if length > 0.0 else elapsed
	return _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


func stop_music(fade := 0.0) -> void:
	if _music_tween:
		_music_tween.kill()
	if fade <= 0.0:
		_music.stop()
		_music_old.stop()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", SILENT_DB, fade)
	_music_tween.tween_callback(_music.stop)


func play_ambience(sfx: StringName, volume_db := -6.0, fade := 1.0) -> void:
	if _ambience_tween:
		_ambience_tween.kill()
	_ambience_tween = create_tween()
	var stream := _get_stream(sfx) if sfx != &"" else null
	if stream == null:
		_ambience_tween.tween_property(self, "_ambience_db", SILENT_DB, fade)
		_ambience_tween.tween_callback(_ambience.stop)
		return
	if _ambience.stream != stream or not _ambience.playing:
		_ambience.stream = _looping(stream)
		_ambience_db = SILENT_DB
		_ambience.volume_db = SILENT_DB
		_ambience.play()
	_ambience_tween.tween_property(self, "_ambience_db", volume_db, fade)


func play_voice(stream: AudioStream) -> void:
	_voice.stop()
	if stream == null:
		return
	_voice.stream = stream
	_voice.play()


func stop_voice() -> void:
	_voice.stop()


func is_voice_playing() -> bool:
	return _voice.playing


func voice_level() -> float:
	if _voice_meter == null or not _voice.playing:
		return 0.0
	var magnitude := _voice_meter.get_magnitude_for_frequency_range(120.0, 3500.0).length()
	return clampf((linear_to_db(maxf(magnitude, 0.00001)) + 48.0) / 36.0, 0.0, 1.0)


func stop_all() -> void:
	_music.stop()
	_music_old.stop()
	for player in _layer_players:
		player.stop()
	_ambience.stop()
	_voice.stop()
	for player in _pool:
		player.stop()


func _theme_stream() -> AudioStream:
	if _theme_base:
		return _theme_base
	var paths := [THEME_MUSIC]
	for layer: String in THEME_LAYERS:
		if ResourceLoader.exists(layer):
			paths.append(layer)
	if _web:
		_theme_base = _looping(load(THEME_MUSIC))
		_layer_db = [0.0]
		for i in range(1, paths.size()):
			var player := _player(&"Music", SILENT_DB)
			player.stream = _looping(load(paths[i]))
			_layer_players.append(player)
			_layer_db.append(SILENT_DB)
		return _theme_base
	_theme = AudioStreamSynchronized.new()
	_theme_base = _theme
	_theme.stream_count = paths.size()
	_layer_db.clear()
	for i in paths.size():
		_theme.set_sync_stream(i, _looping(load(paths[i])))
		var db := 0.0 if i == 0 else SILENT_DB
		_theme.set_sync_stream_volume(i, db)
		_layer_db.append(db)
	return _theme


func _set_layer_db(db: float, layer: int) -> void:
	_layer_db[layer] = db
	if _theme:
		_theme.set_sync_stream_volume(layer, db)


func _prefetch_sfx() -> void:
	for file in ResourceLoader.list_directory(SFX_DIR):
		var sfx := StringName(file.get_basename())
		if file.get_extension() in ["ogg", "wav"] and not _fetching.has(sfx):
			var path := SFX_DIR + file
			if ResourceLoader.load_threaded_request(path) == OK:
				_fetching[sfx] = path


func _collect_fetched() -> void:
	for sfx: StringName in _fetching.keys():
		var path: String = _fetching[sfx]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_streams[sfx] = ResourceLoader.load_threaded_get(path) as AudioStream
			_fetching.erase(sfx)
		elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_fetching.erase(sfx)


func _get_stream(sfx: StringName) -> AudioStream:
	if _streams.has(sfx):
		return _streams[sfx]
	var stream: AudioStream = null
	if _fetching.has(sfx):
		stream = ResourceLoader.load_threaded_get(_fetching[sfx]) as AudioStream
		_fetching.erase(sfx)
		if stream:
			_streams[sfx] = stream
			return stream
	for extension in ["ogg", "wav"]:
		var path: String = SFX_DIR + String(sfx) + "." + extension
		if ResourceLoader.exists(path):
			stream = load(path)
			break
	_streams[sfx] = stream
	return stream


func _looping(stream: AudioStream) -> AudioStream:
	var wav := stream as AudioStreamWAV
	if wav and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	var ogg := stream as AudioStreamOggVorbis
	if ogg:
		ogg.loop = true
	return stream


func _player(bus: StringName, volume_db := 0.0) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	player.volume_db = volume_db
	add_child(player)
	return player


func _make_buses() -> void:
	for bus: StringName in [&"Music", &"SFX", &"Voice"]:
		if AudioServer.get_bus_index(bus) != -1:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, &"Master")
	var voice_bus := AudioServer.get_bus_index(&"Voice")
	if AudioServer.get_bus_effect_count(voice_bus) == 0:
		var analyzer := AudioEffectSpectrumAnalyzer.new()
		analyzer.buffer_length = 0.1
		analyzer.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_512
		AudioServer.add_bus_effect(voice_bus, analyzer)
	_voice_meter = AudioServer.get_bus_effect_instance(voice_bus, 0) as AudioEffectSpectrumAnalyzerInstance
	var master := AudioServer.get_bus_index(&"Master")
	var has_limiter := false
	for i in AudioServer.get_bus_effect_count(master):
		has_limiter = has_limiter or AudioServer.get_bus_effect(master, i) is AudioEffectHardLimiter
	if not has_limiter:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		limiter.release = 0.08
		AudioServer.add_bus_effect(master, limiter)

