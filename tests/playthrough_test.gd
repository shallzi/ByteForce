extends Node
## Headless playthrough of the whole game loop: title screen → Play →
## tutorial → the three zones → the Mouse King → victory results → Retry
## (no tutorial the second time) → defeat → Menu.
## Mice are defeated by script, so this checks the flow, not the balance:
##
##   godot --headless --path . res://tests/playthrough_test.tscn

const TITLE_SCENE := "res://src/ui/title_screen.tscn"
const ZONES := ["Courtyard", "TreeHall", "ThroneRoom"]
## Generous: waves come every couple of seconds when mice die instantly.
const ZONE_TIMEOUT_FRAMES := 60 * 60

var _failures: PackedStringArray = []
var _saved_best_score := 0
var _saved_record_rank := 0
var _saved_language := ""


func _ready() -> void:
	_saved_best_score = GameState.best_score
	_saved_record_rank = GameState.record_rank
	_saved_language = Settings.language
	# The scenes under test become the current scene; this node stays beside
	# them under root, so scene changes don't free it.
	var title: Node = load(TITLE_SCENE).instantiate()
	get_tree().root.add_child.call_deferred(title)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = title
	await _run_all()
	_finish()


func _run_all() -> void:
	await _test_title_screen()
	await _test_pause_menu()
	await _test_tutorial()
	await _test_victory_run()
	await _test_retry_and_defeat()
	await _test_back_to_title()


func _test_title_screen() -> void:
	await _frames(5)
	var title := get_tree().current_scene
	var play: Button = title.get_node("%Play")
	_check(play.has_focus(), "Play has keyboard focus on the title screen")

	var languages := title.get_node("%Languages")
	_check(languages.get_child_count() == Settings.LANGUAGES.size(), "a button per language")
	var kazakh: Button = languages.get_child(Settings.LANGUAGES.find("kk"))
	kazakh.pressed.emit()
	_check(Settings.language == "kk" and tr("MENU_PLAY") == "Ойнау", "language button switches to Kazakh")
	Settings.set_language(_saved_language)

	play.pressed.emit()
	await _frames(10)
	_check(get_tree().current_scene.name == "Level", "Play opens the level")
	_check(GameState.is_running, "session is running")


func _test_pause_menu() -> void:
	var pause_menu: CanvasLayer = get_tree().current_scene.get_node("PauseMenu")
	await _press(&"pause")
	_check(get_tree().paused and pause_menu.visible, "Esc pauses the game")
	await _press(&"pause")
	_check(not get_tree().paused and not pause_menu.visible, "Esc again resumes")


## Every step is done with real input, the way a player would do it.
func _test_tutorial() -> void:
	var tutorial := get_tree().current_scene.get_node_or_null("Tutorial")
	_check(tutorial != null, "tutorial runs on the first visit")
	if tutorial == null:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	player._invulnerable_left = 999.0  # The first mice arrive mid-tutorial.
	await _frames(60)
	_check(tutorial.current_step() == 0, "first card: run")

	Input.action_press(&"move_up")
	await _frames(90)
	Input.action_release(&"move_up")
	await _frames(50)
	_check(tutorial.current_step() == 1, "running completes the first step")

	for i in 3:
		await _tap(&"attack_saber")
		await _frames(18)
	await _frames(50)
	_check(tutorial.current_step() == 2, "three saber swings complete the second step")

	for i in 2:
		await _tap(&"throw_snowball")
		await _frames(25)
	await _frames(50)
	_check(tutorial.current_step() == 3, "two snowballs complete the third step")

	await _tap(&"dash")
	await _frames(60)
	_check(tutorial.current_step() == 4, "a dash completes the fourth step")

	# Riding needs a knocked-down mouse: wait for the first wave.
	for i in 300:
		if not get_tree().get_nodes_in_group(&"enemies").is_empty():
			break
		await _frames(1)
	var board: MouseEnemy = get_tree().get_nodes_in_group(&"enemies")[0]
	board.take_hit(HitInfo.new(0, Vector3(2, 0, 0), 0.3, true))
	await _frames(2)
	player.global_position = board.global_position + Vector3(-1, 0, 0)
	await _frames(2)
	await _tap(&"mount")
	_check(player.state == Player.State.RIDE, "the knocked-down mouse can be ridden")
	await _frames(50)  # The card plays its "done" flash first.
	_check(tutorial.current_step() == 5, "riding a mouse completes the fifth step")
	if player.state == Player.State.RIDE:
		await _tap(&"mount")  # Jump off again.
	await _frames(20)

	for i in 3:
		await _wait_for_beat()
		await _tap(&"throw_snowball")
		await _frames(4)
	await _frames(50)
	_check(tutorial.current_step() == 6, "three snowballs on the beat complete the waltz step")

	# The real skating loop is covered by the smoke test; the courtyard is
	# full of props and mice, so here the figure is reported directly.
	Events.player_action.emit(&"figure")
	await _frames(50)
	_check(GameState.tutorial_done, "skating a loop finishes the tutorial")


func _wait_for_beat() -> void:
	for i in 120:
		await get_tree().process_frame
		if Waltz.phase() > 0.85:
			break
	for i in 60:
		await get_tree().process_frame
		if Waltz.phase() < 0.5:
			return


func _test_victory_run() -> void:
	var level := get_tree().current_scene
	var player: Player = get_tree().get_first_node_in_group(&"player")
	for zone_name: String in ZONES:
		var zone: Zone = level.get_node(zone_name)
		# Walk in through the door: a few metres inside, on the player's side.
		player.global_position = zone.global_position + Vector3(0, 0, 6)
		player.velocity = Vector3.ZERO
		await _frames(5)
		_check(zone.is_active, "%s starts when the Nutcracker walks in" % zone_name)
		if zone.entry_gate:
			_check(not zone.entry_gate.is_open, "%s locks the gate behind" % zone_name)
		await _fight(zone, player)
		if zone.exit_gate:
			_check(zone.is_cleared, "%s is cleared after its last wave" % zone_name)
			_check(zone.exit_gate.is_open, "%s opens the gate ahead" % zone_name)

	_check(not GameState.is_running and GameState.victory, "beating the Mouse King wins the game")
	_check(GameState.kills == _count_spawn_points(level), "every mouse of every wave was met")
	_check(GameState.score > 0, "the run scored points")
	await _frames(130)  # The results screen waits for the last blow to land.
	var results: CanvasLayer = level.get_node("ResultsScreen")
	_check(results.visible and get_tree().paused, "victory shows the results screen")
	_check(results.get_node("%Title").text == "RESULTS_VICTORY", "results say it's a victory")
	_check(results.get_node("%Score").text == str(GameState.score), "results show the score")


## Defeats every mouse as soon as it appears until the zone is done. The
## Mouse King gets a few frames first, to check his health bar.
func _fight(zone: Zone, player: Player) -> void:
	var hud := get_tree().current_scene.get_node("HUD")
	for i in ZONE_TIMEOUT_FRAMES:
		if zone.is_cleared or not GameState.is_running:
			return
		player._invulnerable_left = 999.0  # Scripted run: the mice can't hurt us.
		await get_tree().physics_frame
		var boss := get_tree().get_first_node_in_group(&"boss") as MouseEnemy
		if boss and boss.state != MouseEnemy.State.DEAD:
			await _frames(10)
			_check(hud.get_node("BossBar").visible, "boss health bar appears with the Mouse King")
			boss.take_hit(HitInfo.new(5))
			await _frames(20)
			_check(hud.get_node("BossBar/Health").value < boss.max_health, "boss health bar goes down")
		for enemy in get_tree().get_nodes_in_group(&"enemies"):
			enemy.take_hit(HitInfo.new(999))
	_check(false, "%s finishes in time" % zone.name)


func _test_retry_and_defeat() -> void:
	var results := get_tree().current_scene.get_node("ResultsScreen")
	results.get_node("%Retry").pressed.emit()
	await _frames(10)
	_check(not get_tree().paused, "Retry unpauses the game")
	_check(GameState.is_running and GameState.score == 0, "Retry starts a fresh run")
	_check(get_tree().current_scene.get_node_or_null("Tutorial") == null, "no tutorial after a restart")

	var player: Player = get_tree().get_first_node_in_group(&"player")
	while player.is_alive():
		player._invulnerable_left = 0.0
		player.take_hit(HitInfo.new(1))
		await _frames(2)
	await _frames(90)
	results = get_tree().current_scene.get_node("ResultsScreen")
	_check(results.visible and not GameState.victory, "defeat shows the results screen")
	_check(results.get_node("%Title").text == "RESULTS_DEFEAT", "results say it's a defeat")


func _test_back_to_title() -> void:
	var results := get_tree().current_scene.get_node("ResultsScreen")
	results.get_node("%Menu").pressed.emit()
	await _frames(10)
	var title := get_tree().current_scene
	_check(title.name == "TitleScreen", "Menu returns to the title screen")
	_check(not get_tree().paused, "title screen is not paused")
	_check(str(GameState.best_score) in title.get_node("%Best").text, "title screen shows the best score")


# --- Helpers ------------------------------------------------------------------

func _count_spawn_points(node: Node) -> int:
	var count := 1 if node is SpawnPoint else 0
	for child in node.get_children():
		count += _count_spawn_points(child)
	return count


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


## A real input event, so _unhandled_input handlers see it.
func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print(("  ok    " if condition else "  FAIL  ") + description)
	if not condition:
		_failures.append(description)


func _finish() -> void:
	# Don't let the test overwrite the real records or language.
	GameState.best_score = _saved_best_score
	GameState.record_rank = _saved_record_rank
	GameState._save_records()
	Settings.set_language(_saved_language)
	if _failures.is_empty():
		print("PLAYTHROUGH TEST PASSED")
	else:
		print("PLAYTHROUGH TEST FAILED: %d problem(s)" % _failures.size())
	GameState.quit_game(0 if _failures.is_empty() else 1)
