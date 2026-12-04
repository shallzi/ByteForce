extends Node
## Headless smoke test: plays through the core mechanics with simulated
## input and exits with code 1 if anything is off. Run it before demos:
##
##   godot --headless --path . res://tests/smoke_test.tscn
##
## It runs in the sandbox arena (endless mice, no zones); the full run from
## the title screen to the results is covered by playthrough_test.tscn.

const MAIN_SCENE := "res://src/level/test_arena.tscn"
const SCOUT_SCENE := preload("res://src/enemies/mouse_scout.tscn")

var _main: Node
var _player: Player
var _actions: Array[StringName] = []
var _player_actions: Array[StringName] = []
var _failures: PackedStringArray = []
var _saved_best_score := 0
var _saved_record_rank := 0
var _saved_language := ""


func _ready() -> void:
	_saved_best_score = GameState.best_score
	_saved_record_rank = GameState.record_rank
	_saved_language = Settings.language
	StyleMeter.points_gained.connect(func(_points: float, action: StringName) -> void: _actions.append(action))
	Events.player_action.connect(func(action: StringName) -> void: _player_actions.append(action))
	# The level becomes the current scene; this node stays beside it under
	# root, so it survives GameState.restart().
	_main = load(MAIN_SCENE).instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = _main
	await _run_all()
	_finish()


func _run_all() -> void:
	await _frames(10)
	_player = get_tree().get_first_node_in_group(&"player")
	_check(_player != null, "player exists")
	_main.get_node("EnemySpawner").max_alive = 0
	_clear_enemies()
	# The core tests count exact damage: no on-beat bonus until the waltz test.
	Waltz.enabled = false

	await _test_saber_combo()
	await _test_snowball()
	await _test_ice_slide_and_bowling()
	await _test_surfing()
	await _test_perfect_dodge()
	await _test_grand_waltz()
	await _test_ice_shatter()
	await _test_figure_loop()
	await _test_toy_train()
	await _test_gift_and_treat()
	await _test_language()
	await _test_death_and_restart()


func _test_saber_combo() -> void:
	var aim := _player.get_aim_direction()
	var scout := _spawn_scout(_player.global_position + aim * 1.4)
	await _frames(3)
	for i in 3:
		await _tap(&"attack_saber")
		await _frames(18)
	await _frames(20)
	_check(&"saber_hit" in _actions, "saber hits register style")
	_check(&"saber_finisher" in _actions, "third hit is the finisher")
	_check(not is_instance_valid(scout) or scout.state in [MouseEnemy.State.KNOCKED_DOWN, MouseEnemy.State.DEAD],
		"finisher knocks the mouse down")
	_check(StyleMeter.value > 0.0, "style meter is filled")
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored after hitstop")
	_clear_enemies()


func _test_snowball() -> void:
	# Aim follows the real cursor, and the ground point under it shifts while
	# the camera catches up after the saber lunges, so let the camera settle.
	await _frames(40)
	var aim := _player.get_aim_direction()
	var scout := _spawn_scout(_player.global_position + aim * 4.5)
	await _tap(&"throw_snowball")
	await _frames(30)
	_check(&"snowball_hit" in _actions, "snowball hits a mouse at range")
	_check(not is_instance_valid(scout) or scout._health < scout.max_health, "snowball deals damage")
	_clear_enemies()


func _test_ice_slide_and_bowling() -> void:
	# Both mice stand on the ice rink (x 0..14, z -11..-1).
	var pusher := _spawn_scout(Vector3(1.5, 0, -6))
	var target := _spawn_scout(Vector3(8.0, 0, -6))
	await _frames(4)
	_check(pusher.get_surface().grip < MouseEnemy.ICE_GRIP, "surface sensor detects ice")
	pusher.take_hit(HitInfo.new(0, Vector3(16, 0, 0), 0.3, true))
	await _frames(60)
	_check(&"enemy_collision" in _actions, "sliding mouse bowls over another one")
	_check(target.state == MouseEnemy.State.KNOCKED_DOWN, "bowled mouse is knocked down")


func _test_surfing() -> void:
	var board := _first_enemy_in_state(MouseEnemy.State.KNOCKED_DOWN)
	_check(board != null, "a knocked-down mouse is available to ride")
	if board == null:
		return
	_player.global_position = board.global_position + Vector3(-1.0, 0, 0)
	await _frames(2)
	_check(_player.can_mount_now(), "HUD mount prompt condition is true")
	await _tap(&"mount")
	_check(_player.state == Player.State.RIDE, "player is riding")
	_check(&"surf_mount" in _actions, "mounting registers style")
	await _frames(20)
	if _player.state == Player.State.RIDE:
		await _tap(&"attack_saber")
		_check(&"surf_dismount_slash" in _actions, "dismount slash registers style")
	_check(_player.state != Player.State.RIDE, "ride has ended")
	await _frames(30)
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored after slash")
	_clear_enemies()
	_player.global_position = Vector3(-2, 0, 3)
	await _frames(30)


func _test_perfect_dodge() -> void:
	var health := _player.health
	Input.action_press(&"dash")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(&"dash")
	_check(_player.state == Player.State.DASH, "dash starts")
	_player.take_hit(HitInfo.new(1, Vector3.ZERO))
	_check(&"perfect_dodge" in _actions, "hit during dash is a perfect dodge")
	_check(_player.health == health, "no damage while dashing")
	await _frames(30)


func _test_grand_waltz() -> void:
	Waltz.enabled = true
	Waltz.reset()
	_player.global_position = Vector3(0, 0, 12)
	await _frames(20)
	var aim := _player.get_aim_direction()
	var side := aim.cross(Vector3.UP).normalized()
	var left := _spawn_scout(_player.global_position + side * 2.0)
	var right := _spawn_scout(_player.global_position - side * 2.0)
	for i in 3:
		await _wait_for_beat()
		await _tap(&"throw_snowball")
		await _frames(6)
	_check(Waltz.streak >= 3 and Waltz.charged, "three actions on the beat charge the Grand Waltz")
	await _tap(&"attack_saber")
	await _frames(20)
	_check(&"on_beat" in _actions, "actions on the beat register style")
	_check(&"grand_waltz" in _actions, "the next swing is the Grand Waltz")
	_check(not Waltz.charged, "the Grand Waltz uses up the charge")
	_check(is_instance_valid(left) and left.is_frozen() and is_instance_valid(right) and right.is_frozen(),
			"the Grand Waltz freezes the mice all around")
	await _frames(40)
	Waltz.enabled = false
	_clear_enemies()
	await _frames(5)


func _test_ice_shatter() -> void:
	var scout := _spawn_scout(Vector3(0, 0, 18))
	await _frames(3)
	scout.freeze(4.0)
	_check(scout.is_frozen(), "a mouse can be frozen")
	scout.take_hit(HitInfo.new(1, Vector3(0, 0, 14), 0.3, true))
	_check(scout.is_frozen(), "a hit sends the frozen mouse sliding, still frozen")
	await _frames(40)
	_check(&"ice_shatter" in _actions, "a frozen mouse shatters against a wall")
	_clear_enemies()
	await _frames(5)


## Skates a rectangle (right, down, left, up past the start) around a mouse
## standing still in the middle: the closed loop has to freeze it.
func _test_figure_loop() -> void:
	var camera := get_viewport().get_camera_3d()
	var right := IsoMath.screen_to_world(Vector2.RIGHT, camera).normalized()
	var down := IsoMath.screen_to_world(Vector2.DOWN, camera).normalized()
	var speed := _player.move_speed
	var center := Vector3(0, 0, 12)
	_player.global_position = center - right * speed * 0.3 - down * speed * 0.25
	_player.velocity = Vector3.ZERO
	await _frames(10)
	var scout := _spawn_scout(center)
	scout.move_speed = 0.0
	var legs := [[&"move_right", 0.6], [&"move_down", 0.5], [&"move_left", 0.45], [&"move_up", 0.7]]
	for leg in legs:
		Input.action_press(leg[0])
		await _frames(roundi(leg[1] * Engine.physics_ticks_per_second))
		Input.action_release(leg[0])
	await _frames(5)
	_check(&"figure" in _player_actions, "skating a loop closes the figure")
	_check(is_instance_valid(scout) and scout.is_frozen(), "the loop freezes the mouse inside")
	_check(&"figure_skate" in _actions, "the figure registers style")
	_clear_enemies()
	await _frames(5)


func _test_toy_train() -> void:
	var train := ToyTrain.new()
	train.radius = 4.0
	train.position = Vector3(14, 0, -16)
	_main.add_child(train)
	# The engine starts at angle 0 and runs counter-clockwise: wait ahead of it.
	var scout := _spawn_scout(train.position + Vector3(cos(0.7), 0, sin(0.7)) * 4.0)
	scout.move_speed = 0.0
	await _frames(70)
	_check(&"train_hit" in _actions, "the toy train runs over a mouse on its track")
	_check(not is_instance_valid(scout) or scout.state != MouseEnemy.State.CHASE, "the mouse is knocked off its feet")
	train.queue_free()
	_clear_enemies()
	await _frames(5)


func _test_gift_and_treat() -> void:
	var gift := GiftBox.new()
	gift.treat_chance = 1.0
	gift.position = Vector3(6, 0, 16)
	_main.add_child(gift)
	await _frames(2)
	gift.take_hit(HitInfo.new(1, Vector3.ZERO))
	_check(is_instance_valid(gift) and not gift.is_queued_for_deletion(), "a present takes two hits")
	gift.take_hit(HitInfo.new(1, Vector3.ZERO))
	await _frames(3)
	_check(&"gift_smash" in _actions, "smashing a present registers style")
	var treats := _main.find_children("*", "Pickup", false, false)
	_check(treats.size() == 1, "a smashed present drops a treat")
	if treats.is_empty():
		return
	_player.health = _player.max_health - 2
	_player.global_position = treats[0].global_position
	await _frames(6)
	_check(_player.health == _player.max_health - 1, "the treat heals the Nutcracker")


func _wait_for_beat() -> void:
	# Just after a beat: the next physics frame is well inside the window.
	for i in 120:
		await get_tree().process_frame
		if Waltz.phase() > 0.85:
			break
	for i in 60:
		await get_tree().process_frame
		if Waltz.phase() < 0.5:
			return


func _test_language() -> void:
	var before := tr("HUD_SCORE")
	Settings.cycle_language()
	_check(tr("HUD_SCORE") != before, "language switch changes texts")
	Settings.set_language("kk")
	_check(tr("STYLE_RANK_SSS") == "Қарағанды стилі!", "kazakh translation loaded")
	Settings.set_language(_saved_language)


func _test_death_and_restart() -> void:
	while _player.health > 0:
		_player._invulnerable_left = 0.0
		_player.take_hit(HitInfo.new(1, Vector3.ZERO))
		await _frames(2)
	await _frames(5)
	_check(not _player.is_alive(), "player dies at zero health")
	_check(not GameState.is_running, "session ended on death")
	await _frames(90)  # The results screen waits a moment before showing up.
	_check(_main.get_node("ResultsScreen").visible, "results screen is shown")
	_check(get_tree().paused, "game is paused behind the results")

	GameState.restart()
	await _frames(15)
	_main = get_tree().current_scene
	_player = get_tree().get_first_node_in_group(&"player")
	_check(_player != null and _player.is_alive(), "restart spawns a fresh Nutcracker")
	_check(GameState.score == 0 and GameState.is_running, "restart resets the session")
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale is normal after restart")
	_check(not get_tree().paused, "restart unpauses the game")
	await _frames(120)  # Let the spawner and mice run a bit in the new session.


# --- Helpers ------------------------------------------------------------------

func _spawn_scout(at: Vector3) -> MouseEnemy:
	var scout: MouseEnemy = SCOUT_SCENE.instantiate()
	scout.position = _main.to_local(at)
	_main.add_child(scout)
	scout._cooldown_left = 999.0  # No counter-attacks during the scripted tests.
	return scout


func _clear_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()


func _first_enemy_in_state(state: MouseEnemy.State) -> MouseEnemy:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as MouseEnemy
		if enemy and enemy.state == state:
			return enemy
	return null


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print(("  ok    " if condition else "  FAIL  ") + description)
	if not condition:
		_failures.append(description)


func _finish() -> void:
	# Don't let the test overwrite the real best score.
	GameState.best_score = _saved_best_score
	GameState.record_rank = _saved_record_rank
	GameState._save_records()
	print("Style actions seen: ", ", ".join(PackedStringArray(_actions.duplicate())).left(300))
	if _failures.is_empty():
		print("SMOKE TEST PASSED")
	else:
		print("SMOKE TEST FAILED: %d problem(s)" % _failures.size())
	GameState.quit_game(0 if _failures.is_empty() else 1)
