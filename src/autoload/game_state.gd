extends Node
## Session bookkeeping and scene flow: score, kills, time, the saved best
## result, restart and the way back to the title screen.
## Score = style points × rank multiplier, so playing stylishly pays twice.

signal score_changed(score: int)
signal session_ended(victory: bool)

const RECORDS_PATH := "user://records.cfg"
const TITLE_SCENE := "res://src/ui/title_screen.tscn"
const LEVEL_SCENE := "res://src/level/level.tscn"

var score := 0
var kills := 0
var elapsed := 0.0
var best_rank := 0
var best_score := 0
## Best style rank reached in the record run.
var record_rank := 0
var is_running := false
## Results of the last finished run, for the results screen.
var victory := false
var is_new_record := false
## The tutorial is shown until it is finished once per launch, so a quick
## restart skips it, but the next player at the jury's laptop sees it.
var tutorial_done := false

var _score_exact := 0.0


func _ready() -> void:
	StyleMeter.points_gained.connect(_on_points_gained)
	StyleMeter.rank_changed.connect(_on_rank_changed)
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.player_died.connect(end_session.bind(false))
	# Closing the window goes through quit_game() too.
	get_tree().auto_accept_quit = false
	_load_records()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func _process(delta: float) -> void:
	if is_running:
		elapsed += delta


func start_session() -> void:
	score = 0
	kills = 0
	elapsed = 0.0
	best_rank = 0
	victory = false
	is_new_record = false
	_score_exact = 0.0
	is_running = true
	StyleMeter.reset()
	Waltz.reset()
	Fx.reset()
	score_changed.emit(score)


func start_game() -> void:
	_change_scene(LEVEL_SCENE)


## Instant restart of the current level: no menus, no loading screen.
func restart() -> void:
	_leave_level()
	get_tree().reload_current_scene()


func go_to_menu() -> void:
	_change_scene(TITLE_SCENE)


## Quits cleanly: the audio server lets go of a stream only on its next mix
## step, and streams still held at exit are reported as leaks.
func quit_game(exit_code := 0) -> void:
	Audio.stop_all()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit(exit_code)


func end_session(won: bool) -> void:
	if not is_running:
		return
	is_running = false
	victory = won
	is_new_record = score > best_score
	if is_new_record:
		best_score = score
		record_rank = best_rank
		_save_records()
	session_ended.emit(won)


## Higher rank → every action is worth more score: D ×1 … SSS ×4.
func score_multiplier() -> float:
	return 1.0 + 0.5 * StyleMeter.rank


## Elapsed time as m:ss for the results screen.
func elapsed_text() -> String:
	return "%d:%02d" % [int(elapsed / 60.0), int(elapsed) % 60]


func _change_scene(path: String) -> void:
	_leave_level()
	get_tree().change_scene_to_file(path)


## Whatever state the level left behind (pause, hitstop) must not leak
## into the next scene.
func _leave_level() -> void:
	is_running = false
	get_tree().paused = false
	Fx.reset()


func _on_points_gained(points: float, _action: StringName) -> void:
	if not is_running:
		return
	_score_exact += points * score_multiplier()
	var new_score := int(_score_exact)
	if new_score != score:
		score = new_score
		score_changed.emit(score)


func _on_rank_changed(new_rank: int, _old_rank: int) -> void:
	best_rank = maxi(best_rank, new_rank)


func _on_enemy_killed(_enemy: Node3D) -> void:
	kills += 1


func _load_records() -> void:
	var config := ConfigFile.new()
	if config.load(RECORDS_PATH) == OK:
		best_score = config.get_value("records", "best_score", 0)
		record_rank = config.get_value("records", "record_rank", 0)


func _save_records() -> void:
	var config := ConfigFile.new()
	config.set_value("records", "best_score", best_score)
	config.set_value("records", "record_rank", record_rank)
	config.save(RECORDS_PATH)
