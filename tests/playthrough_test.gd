extends Node

const TITLE_SCENE := "res://src/ui/title_screen.tscn"
const ZONES := ["Courtyard", "TreeHall", "Pantry", "Gallery", "ThroneRoom"]
const ZONE_TIMEOUT_FRAMES := 60 * 60

var _failures: PackedStringArray = []
var _saved_language := ""


func _ready() -> void:
	Settings.persist = false
	GameState.persist = false
	_saved_language = Settings.language
	Settings.cutscenes_enabled = true
	Settings.intro_seen = false
	var title: Node = load(TITLE_SCENE).instantiate()
	get_tree().root.add_child.call_deferred(title)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = title
	await _run_all()
	_finish()


func _run_all() -> void:
	await _test_title_screen()
	await _test_intro()
	await _test_pause_menu()
	await _test_tutorial()
	await _test_victory_run()
	await _test_retry_and_defeat()
	await _test_back_to_title()
	await _test_continue()


func _test_title_screen() -> void:
	await _frames(5)
	var title := get_tree().current_scene
	var play: Button = title.get_node("%Play")
	_check(play.has_focus(), "Play has keyboard focus on the title screen")

	_check(not title.has_node("%Languages"), "language is chosen only in the settings")

	var settings_button: Button = title.get_node("%Settings")
	settings_button.pressed.emit()
	await _frames(3)
	_check(SettingsMenu.is_open(title), "Settings opens from the main menu")
	var menu: SettingsMenu = title.get_node("SettingsMenu")
	_check(menu._tabs.get_tab_count() == 4, "settings have audio, graphics, language and controls tabs")
	_check(menu._language_buttons.size() == Settings.LANGUAGES.size(), "a language button per language in the settings")
	(menu._language_buttons["kk"] as Button).pressed.emit()
	_check(Settings.language == "kk" and tr("MENU_PLAY") == "Ойнау", "the settings language button switches to Kazakh")
	Settings.set_language(_saved_language)
	menu._on_render_scale_selected(Settings.RENDER_SCALES.size() - 1)
	_check(is_equal_approx(get_tree().root.scaling_3d_scale, Settings.RENDER_SCALES.back()), "3D resolution option scales the 3D picture")
	menu._on_render_scale_selected(0)
	_check(is_equal_approx(get_tree().root.scaling_3d_scale, 1.0), "3D resolution back to 100%")
	await _press(&"ui_cancel")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not SettingsMenu.is_open(title) and settings_button.has_focus(), "Back closes the settings")

	play.pressed.emit()
	for i in 240:
		if get_tree().root.has_node(^"LoadingCurtain"):
			break
		await get_tree().process_frame
	_check(get_tree().root.has_node(^"LoadingCurtain"), "Play leaves the menu for the loading curtain")
	await _frames(10)
	await _wait_for_level()
	_check(get_tree().current_scene.name == "Level", "Play opens the level")
	_check(GameState.is_running or GameState.in_cutscene, "the run (or the intro before it) is on")


func _test_intro() -> void:
	var level := get_tree().current_scene
	var intro: IntroCutscene = null
	for i in 120:
		intro = level.get_node_or_null("IntroCutscene") as IntroCutscene
		if intro:
			break
		await _frames(1)
	_check(intro != null, "the intro plays before the first game")
	if intro == null:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	_check(GameState.in_cutscene and not player.visible, "the film has the stage: no Nutcracker, no control")
	_check(not GameState.is_running, "the run has not started during the film")
	var tutorial := level.get_node_or_null("Tutorial")
	await _frames(240)
	_check(intro.is_playing(), "the film keeps going on its own")
	_check(tutorial == null or tutorial.current_step() == -1, "the tutorial waits for the film")
	var saw_subtitle := false
	for i in 400:
		if intro.subtitle_text() != "":
			saw_subtitle = true
			break
		await _frames(1)
	_check(saw_subtitle, "the narrator's first line is subtitled")
	Input.action_press(&"skip_cutscene")
	await _frames(60)
	Input.action_release(&"skip_cutscene")
	await _frames(40)
	_check(not GameState.in_cutscene and player.visible, "holding Skip hands the Nutcracker over")
	_check(GameState.is_running, "the run starts after the film")
	_check(get_viewport().get_camera_3d() is IsoCamera, "the game's own camera is back")
	_check(Settings.intro_seen, "the intro counts as seen")


func _test_pause_menu() -> void:
	var pause_menu: CanvasLayer = get_tree().current_scene.get_node("PauseMenu")
	await _press(&"pause")
	_check(get_tree().paused and pause_menu.visible, "Esc pauses the game")
	await _press(&"pause")
	_check(not get_tree().paused and not pause_menu.visible, "Esc again resumes")
	await _press(&"pause")
	pause_menu.get_node("%Settings").pressed.emit()
	await _frames(2)
	_check(SettingsMenu.is_open(pause_menu), "Settings opens from the pause menu")
	await _press(&"ui_cancel")
	_check(not SettingsMenu.is_open(pause_menu) and pause_menu.visible and get_tree().paused,
		"Back returns to the pause menu")
	await _press(&"pause")
	_check(not get_tree().paused, "and Esc resumes the game")


func _test_tutorial() -> void:
	var tutorial := get_tree().current_scene.get_node_or_null("Tutorial")
	_check(tutorial != null, "tutorial runs on the first visit")
	if tutorial == null:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	player._invulnerable_left = 999.0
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

	for i in 120:
		if tutorial._accepting:
			break
		await _frames(1)
	await _tap(&"dash")
	await _frames(60)
	_check(tutorial.current_step() == 4, "a dash completes the fourth step")

	for i in 120:
		if tutorial._accepting:
			break
		await _frames(1)
	for i in 2:
		await _tap(&"jump")
		await _frames(70)
	await _frames(20)
	_check(tutorial.current_step() == 5, "two jumps complete the jump step")

	for i in 300:
		if not get_tree().get_nodes_in_group(&"enemies").is_empty():
			break
		await _frames(1)
	var board: MouseEnemy = get_tree().get_nodes_in_group(&"enemies")[0]
	player.global_position = board.global_position + Vector3(-3, 0, 0)
	await _frames(2)
	await _tap(&"lock_on")
	_check(player.lock_on.has_target(), "lock-on catches a mouse in the courtyard")
	await _frames(50)
	_check(tutorial.current_step() == 6, "locking on completes the lock-on step")
	await _tap(&"lock_on")

	var mount_ready := false
	for attempt in 60:
		if board.state != MouseEnemy.State.KNOCKED_DOWN:
			board.take_hit(HitInfo.new(0, Vector3(0.3, 0, 0), 0.3, true))
		await _frames(2)
		player.global_position = board.global_position + Vector3(-1.5, 0, 0)
		await _frames(2)
		if player.can_mount_now() and not player.is_airborne() and player.state == Player.State.MOVE:
			mount_ready = true
			break
	_check(mount_ready, "the mount prompt shows next to the knocked-down mouse")
	var mounted := [false]
	var on_action := func(action: StringName) -> void: mounted[0] = mounted[0] or action == &"mount"
	Events.player_action.connect(on_action)
	player.global_position = board.global_position + Vector3(-1.5, 0, 0)
	await _tap(&"mount")
	Events.player_action.disconnect(on_action)
	_check(mounted[0], "the knocked-down mouse can be ridden")
	await _frames(50)
	_check(tutorial.current_step() == 7, "riding a mouse completes the mount step")
	if player.state == Player.State.RIDE:
		await _tap(&"mount")
	await _frames(20)

	for i in 3:
		await _wait_for_beat()
		await _tap(&"throw_snowball")
		await _frames(4)
	await _frames(50)
	_check(tutorial.current_step() == 8, "three snowballs on the beat complete the waltz step")

	Events.player_action.emit(&"figure")
	await _frames(50)
	_check(GameState.tutorial_done, "skating a loop finishes the tutorial")


func _wait_for_beat() -> void:
	for i in 240:
		await get_tree().process_frame
		var step := clampf(get_process_delta_time(), 0.005, 0.2)
		var until_beat := (1.0 - Waltz.phase()) * Waltz.BEAT
		if until_beat <= step + 0.02 and until_beat >= step - Waltz.WINDOW * 0.8:
			return


func _test_victory_run() -> void:
	var level := get_tree().current_scene
	var player: Player = get_tree().get_first_node_in_group(&"player")
	for zone_name: String in ZONES:
		var zone: Zone = level.get_node(zone_name)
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
		if zone_name == "TreeHall":
			await _climb(level, player, "Stairs1", "Floor2Arrival")
		elif zone_name == "Pantry":
			var wall: CrackedWall = level.get_node("CrackedWall")
			_check(not wall.is_broken, "the cracked wall blocks the vault")
			var bomb := NutBomb.give(player)
			await _frames(3)
			_check(player.held_item == bomb, "the Nutcracker holds the nut bomb over his head")
			bomb.global_position = wall.global_position + Vector3(0, 0.5, 1.0)
			bomb.explode()
			await _frames(5)
			_check(wall.is_broken, "a nut bomb blows up the cracked wall")
			await _climb(level, player, "Stairs2", "Floor3Arrival")

	_check(not GameState.is_running and GameState.victory, "beating the Mouse King wins the game")
	_check(GameState.kills == _count_spawn_points(level), "every mouse of every wave was met")
	await _frames(130)
	var results: CanvasLayer = level.get_node("ResultsScreen")
	_check(results.visible and get_tree().paused, "victory shows the results screen")
	_check(results.get_node("%Title").text == "RESULTS_VICTORY", "results say it's a victory")
	_check(results.get_node("%Score").text == StyleMeter.rank_letter(GameState.record_rank), "results show the record style rank")
	_check(results.get_node("%Best").text == GameState.time_text(GameState.best_time), "results show the best time")
	var hud := level.get_node("HUD")
	_check(hud.find_children("*", "HealthBar", true, false).size() == 1, "the HUD has the segmented health bar")


func _climb(level: Node, player: Player, stairs_name: String, arrival_name: String) -> void:
	var floors: Array[int] = []
	var record := func(floor_index: int, _title: String) -> void: floors.append(floor_index)
	Events.floor_entered.connect(record)
	(level.get_node(stairs_name) as Staircase).climb(player)
	await _frames(70)
	Events.floor_entered.disconnect(record)
	var arrival := level.get_node(arrival_name) as Node3D
	_check(player.global_position.distance_to(arrival.global_position) < 1.5, "%s takes the Nutcracker up" % stairs_name)
	_check(floors.size() == 1, "%s announces the new floor" % stairs_name)


func _fight(zone: Zone, player: Player) -> void:
	var hud := get_tree().current_scene.get_node("HUD")
	for i in ZONE_TIMEOUT_FRAMES:
		if zone.is_cleared or not GameState.is_running:
			return
		player._invulnerable_left = 999.0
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
	await _wait_for_level()
	_check(not get_tree().paused, "Retry unpauses the game")
	_check(GameState.is_running and GameState.kills == 0, "Retry starts a fresh run")
	_check(get_tree().current_scene.get_node_or_null("Tutorial") == null, "no tutorial after a restart")

	var player: Player = get_tree().get_first_node_in_group(&"player")
	while player.is_alive():
		player._invulnerable_left = 0.0
		player.take_hit(HitInfo.new(30))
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
	var best: String = title.get_node("%Best").text
	_check(GameState.time_text(GameState.best_time) in best, "title screen shows the record (%s)" % best)
	await _frames(30)


func _test_continue() -> void:
	GameState._resume = {"zone": 2, "kills": 7, "elapsed": 95.0, "best_rank": 2}
	GameState._intro_requested = false
	GameState._load_level()
	await _frames(10)
	await _wait_for_level()
	var level := get_tree().current_scene
	var player: Player = get_tree().get_first_node_in_group(&"player")
	_check(level.get_node_or_null("IntroCutscene") == null, "Continue never plays the intro")
	_check(level.get_node("Courtyard").is_cleared and level.get_node("TreeHall").is_cleared,
		"the zones already won count as cleared")
	_check(absf(player.global_position.x - 120.0) < 20.0, "the run picks up on the second floor")
	_check(GameState.is_running and GameState.kills == 7 and GameState.elapsed >= 95.0,
		"time and kills carry on from the checkpoint")
	_check(level.get_node_or_null("Tutorial") == null, "no tutorial when continuing")


func _count_spawn_points(node: Node) -> int:
	var count := 1 if node is SpawnPoint else 0
	for child in node.get_children():
		count += _count_spawn_points(child)
	return count


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _settle_input()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _settle_input()


func _settle_input() -> void:
	await _frames(2)
	await get_tree().process_frame
	await get_tree().process_frame


func _wait_for_level() -> void:
	for i in 900:
		if not get_tree().root.has_node(^"LoadingCurtain"):
			break
		await get_tree().process_frame
	_check(not get_tree().root.has_node(^"LoadingCurtain") and is_equal_approx(Engine.time_scale, 1.0),
		"the loading curtain lifts and time runs again")


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print(("  ok    " if condition else "  FAIL  ") + description)
	if not condition:
		_failures.append(description)


func _finish() -> void:
	Settings.set_language(_saved_language)
	if _failures.is_empty():
		print("PLAYTHROUGH TEST PASSED")
	else:
		print("PLAYTHROUGH TEST FAILED: %d problem(s)" % _failures.size())
	GameState.quit_game(0 if _failures.is_empty() else 1)

