extends Node

signal session_ended(victory: bool)
signal cutscene_started
signal gameplay_started

const RECORDS_PATH := "user://records.cfg"
const CHECKPOINT_PATH := "user://checkpoint.cfg"
const TITLE_SCENE := "res://src/ui/title_screen.tscn"
const LEVEL_SCENE := "res://src/level/level.tscn"

var kills := 0
var elapsed := 0.0
var best_rank := 0
var record_rank := 0
var best_time := 0.0
var is_running := false
var in_cutscene := false
var victory := false
var is_new_record := false
var tutorial_done := false
var persist := true
var presentation := false
var _persist_before := true
var _launch_checked := false

var _intro_requested := false
var _resume: Dictionary = {}
var _level_scene: PackedScene


func _ready() -> void:
	StyleMeter.rank_changed.connect(_on_rank_changed)
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.player_died.connect(end_session.bind(false))
	Events.zone_cleared.connect(_on_zone_cleared)
	get_tree().auto_accept_quit = false
	_load_records()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func _process(delta: float) -> void:
	if is_running:
		elapsed += delta


func start_session(resume: Dictionary = {}) -> void:
	kills = resume.get("kills", 0)
	elapsed = resume.get("elapsed", 0.0)
	best_rank = resume.get("best_rank", 0)
	victory = false
	is_new_record = false
	is_running = true
	StyleMeter.reset()
	StyleAudio.apply_layers(0)
	Waltz.reset()
	Fx.reset()


func start_game(force_intro := false) -> void:
	_resume = {}
	_intro_requested = force_intro or (Settings.cutscenes_enabled and not Settings.intro_seen)
	_load_level()


func wants_launch_presentation() -> bool:
	if _launch_checked:
		return false
	_launch_checked = true
	return OS.get_cmdline_user_args().has("--presentation") or OS.get_cmdline_args().has("--presentation")


func start_presentation() -> void:
	if not presentation:
		_persist_before = persist
	presentation = true
	persist = false
	_resume = {}
	_intro_requested = false
	_load_level()


func end_presentation() -> void:
	if not presentation:
		return
	presentation = false
	persist = _persist_before
	go_to_menu()


func continue_game() -> void:
	_intro_requested = false
	_resume = load_checkpoint()
	_load_level()


func consume_intro_request() -> bool:
	var requested := _intro_requested
	_intro_requested = false
	return requested


func consume_resume() -> Dictionary:
	var resume := _resume
	_resume = {}
	return resume


func restart() -> void:
	_leave_level()
	_resume = {}
	_intro_requested = false
	get_tree().reload_current_scene()


func preload_level() -> void:
	if _level_scene == null and ResourceLoader.load_threaded_get_status(LEVEL_SCENE) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(LEVEL_SCENE)


func go_to_menu() -> void:
	StyleAudio.apply_layers(0)
	_change_scene(TITLE_SCENE)


func quit_game(exit_code := 0) -> void:
	Audio.stop_all()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit(exit_code)


func end_session(won: bool) -> void:
	if not is_running:
		return
	is_running = false
	victory = won
	var faster := won and (best_time <= 0.0 or elapsed < best_time)
	is_new_record = best_rank > record_rank or faster
	if is_new_record:
		record_rank = maxi(record_rank, best_rank)
		if faster:
			best_time = elapsed
		_save_records()
	if won:
		clear_checkpoint()
	session_ended.emit(won)


func elapsed_text() -> String:
	return time_text(elapsed)


static func time_text(seconds: float) -> String:
	return "%d:%02d" % [int(seconds / 60.0), int(seconds) % 60]


func begin_cutscene() -> void:
	in_cutscene = true
	cutscene_started.emit()


func end_cutscene() -> void:
	in_cutscene = false
	Settings.mark_intro_seen()
	gameplay_started.emit()


func save_checkpoint(next_zone: int) -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("checkpoint", "zone", next_zone)
	config.set_value("checkpoint", "kills", kills)
	config.set_value("checkpoint", "elapsed", elapsed)
	config.set_value("checkpoint", "best_rank", best_rank)
	config.save(CHECKPOINT_PATH)


func has_checkpoint() -> bool:
	return not load_checkpoint().is_empty()


func load_checkpoint() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(CHECKPOINT_PATH) != OK or not config.has_section_key("checkpoint", "zone"):
		return {}
	var data := {}
	for key in config.get_section_keys("checkpoint"):
		data[key] = config.get_value("checkpoint", key)
	return data


func clear_checkpoint() -> void:
	if persist and FileAccess.file_exists(CHECKPOINT_PATH):
		DirAccess.remove_absolute(CHECKPOINT_PATH)


func _load_level() -> void:
	ShaderWarmup.cover(get_tree())
	_leave_level()
	var status := ResourceLoader.load_threaded_get_status(LEVEL_SCENE)
	if _level_scene == null and (status == ResourceLoader.THREAD_LOAD_LOADED or status == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		_level_scene = ResourceLoader.load_threaded_get(LEVEL_SCENE)
	if _level_scene:
		get_tree().change_scene_to_packed(_level_scene)
	else:
		get_tree().change_scene_to_file(LEVEL_SCENE)


func _change_scene(path: String) -> void:
	_leave_level()
	get_tree().change_scene_to_file(path)


func _leave_level() -> void:
	is_running = false
	in_cutscene = false
	get_tree().paused = false
	Fx.reset()
	Audio.stop_voice()
	Audio.play_ambience(&"", 0.0, 0.3)


func _on_rank_changed(new_rank: int, _old_rank: int) -> void:
	best_rank = maxi(best_rank, new_rank)


func _on_enemy_killed(_enemy: Node3D) -> void:
	kills += 1


func _on_zone_cleared(zone: Node3D) -> void:
	if not is_running or (zone as Zone).exit_gate == null:
		return
	var index := LevelDirector.ZONES.find(String(zone.name))
	if index >= 0:
		save_checkpoint(index + 1)


func _load_records() -> void:
	var config := ConfigFile.new()
	if config.load(RECORDS_PATH) == OK:
		record_rank = config.get_value("records", "record_rank", 0)
		best_time = config.get_value("records", "best_time", 0.0)


func _save_records() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("records", "record_rank", record_rank)
	config.set_value("records", "best_time", best_time)
	config.save(RECORDS_PATH)

