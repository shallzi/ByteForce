extends Node
## Tiny audio helper: a pool of one-shot SFX players plus one music player.
##
## Sounds are looked up by name in assets/audio/sfx/ (.ogg or .wav). Missing
## files are skipped silently, so gameplay code can call sounds that don't
## exist yet — swap in the final assets later without touching the code.

const SFX_DIR := "res://assets/audio/sfx/"
const THEME_MUSIC := "res://assets/audio/music/ice_waltz.wav"
const POOL_SIZE := 12

var _streams := {}  # StringName -> AudioStream (or null if the file is missing)
var _pool: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_pool.append(player)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -8.0
	add_child(_music)


## Plays a sound once. A little random pitch keeps repeated hits from
## sounding like a machine gun.
func play(sfx: StringName, pitch_variation := 0.08, volume_db := 0.0) -> void:
	var stream := _get_stream(sfx)
	if stream == null:
		return
	var player := _pool[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	player.stream = stream
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.volume_db = volume_db
	player.play()


func play_music(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if _music.stream == stream and _music.playing:
		return
	_music.stream = stream
	_music.play()


## Position in the music as it is heard right now, or -1 without music.
func music_time() -> float:
	if not _music.playing:
		return -1.0
	return _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


func stop_music() -> void:
	_music.stop()


## Silences everything (see GameState.quit_game).
func stop_all() -> void:
	_music.stop()
	for player in _pool:
		player.stop()


func _get_stream(sfx: StringName) -> AudioStream:
	if _streams.has(sfx):
		return _streams[sfx]
	var stream: AudioStream = null
	for extension in ["ogg", "wav"]:
		var path: String = SFX_DIR + String(sfx) + "." + extension
		if ResourceLoader.exists(path):
			stream = load(path)
			break
	_streams[sfx] = stream
	return stream
