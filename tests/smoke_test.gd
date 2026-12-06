extends Node

const MAIN_SCENE := "res://src/level/test_arena.tscn"
const SCOUT_SCENE := preload("res://src/enemies/mouse_scout.tscn")

var _main: Node
var _player: Player
var _actions: Array[StringName] = []
var _player_actions: Array[StringName] = []
var _failures: PackedStringArray = []
var _saved_language := ""
var _saber: Saber


func _ready() -> void:
	Settings.persist = false
	GameState.persist = false
	_saved_language = Settings.language
	StyleMeter.points_gained.connect(func(_points: float, action: StringName) -> void: _actions.append(action))
	Events.player_action.connect(func(action: StringName) -> void: _player_actions.append(action))
	_main = load(MAIN_SCENE).instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = _main
	await _run_all()
	_finish()


func _run_all() -> void:
	await _frames(2)
	_check(Engine.time_scale < 0.01, "game time stands still under the loading curtain")
	await _wait_for_level()
	_player = get_tree().get_first_node_in_group(&"player")
	_check(_player != null, "player exists")
	_main.get_node("EnemySpawner").max_alive = 0
	_clear_enemies()
	Waltz.enabled = false

	_saber = _player.get_node(^"Saber")

	await _test_style_rules()
	await _test_saber_combo()
	await _test_pause_combo()
	await _test_lock_on_and_air_moves()
	await _test_taunt()
	await _test_snowball()
	await _test_ice_slide_and_bowling()
	await _test_surfing()
	await _test_ride_limit()
	await _test_perfect_dodge()
	await _test_grand_waltz()
	await _test_special_combos()
	await _test_snowball_ammo()
	await _test_mouse_tactics()
	await _test_boss_phases()
	await _test_ice_shatter()
	await _test_figure_loop()
	await _test_toy_train()
	await _test_gift_and_treat()
	await _test_input_devices()
	await _test_rebinding()
	await _test_cache_cleanup()
	await _test_language()
	await _test_death_and_restart()


func _test_style_rules() -> void:
	var points: Array[float] = []
	var record := func(amount: float, _action: StringName) -> void: points.append(amount)
	StyleMeter.points_gained.connect(record)
	StyleMeter.reset()
	for i in 4:
		StyleMeter.register(&"snowball_hit")
	StyleMeter.points_gained.disconnect(record)
	_check(points.size() == 4 and points[1] < points[0] and points[2] < points[1], "repeating a move pays less and less")
	_check(points.size() == 4 and points[3] <= 0.001, "the fourth repeat in a row pays nothing")
	StyleMeter.reset()
	var variety: Array[StringName] = [&"attack_1", &"snowball_hit", &"launcher", &"perfect_dodge", &"wall_splat",
		&"surf_mount", &"air_1", &"figure_skate", &"enemy_collision", &"gift_smash", &"taunt", &"helm_breaker"]
	for i in 3:
		for action in variety:
			StyleMeter.register(action)
	var high := StyleMeter.rank
	_check(high >= 4, "varied moves climb to S and above (rank %s)" % StyleMeter.rank_letter())
	StyleMeter.on_player_damaged(2)
	_check(StyleMeter.rank == maxi(high - 2, 0), "a heavy hit drops two ranks")
	_check(StyleMeter.rank_progress() < 0.001, "and empties the rank's bar")
	_check(StyleMeter.reward_multiplier(6) > StyleMeter.reward_multiplier(0), "a higher rank multiplies rewards")
	StyleMeter.reset()
	_actions.clear()


func _test_saber_combo() -> void:
	var aim := _player.get_aim_direction()
	var scout := _tough_scout(_player.global_position + aim * 1.4)
	await _frames(3)
	for i in 5:
		var move := StringName("attack_%d" % (i + 1))
		await _tap(&"attack_saber")
		await _wait_until(func() -> bool: return _saber.move_name() == move, 120)
		await _frames(6)
	await _wait_until(func() -> bool: return &"attack_5" in _actions, 120)
	await _frames(30)
	for move: StringName in [&"attack_1", &"attack_2", &"attack_3", &"attack_4", &"attack_5"]:
		_check(move in _actions, "%s of the five-hit combo lands" % move)
	_check(not is_instance_valid(scout) or scout.state in [MouseEnemy.State.KNOCKED_DOWN, MouseEnemy.State.DEAD],
		"the fifth hit knocks the mouse down")
	_check(StyleMeter.value > 0.0, "style meter is filled")
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored after hitstop")
	_clear_enemies()
	await _frames(30)


func _test_pause_combo() -> void:
	var aim := _player.get_aim_direction()
	var scout := _tough_scout(_player.global_position + aim * 1.4)
	await _frames(3)
	await _tap(&"attack_saber")
	await _frames(38)
	await _tap(&"attack_saber")
	await _frames(2)
	_check(_saber.move_name() == &"pause_1", "a press after a pause starts the pause combo")
	await _tap(&"attack_saber")
	await _frames(40)
	_check(&"pause_finisher" in _actions, "the pause combo ends in the heavy finisher")
	_check(not is_instance_valid(scout) or scout.state in [MouseEnemy.State.KNOCKED_DOWN, MouseEnemy.State.DEAD],
		"the finisher knocks the mouse down")
	_clear_enemies()
	await _frames(30)


func _test_lock_on_and_air_moves() -> void:
	_player.global_position = Vector3(-2, 0, 8)
	_player.velocity = Vector3.ZERO
	await _frames(10)
	var camera := get_viewport().get_camera_3d()
	var screen_up := IsoMath.screen_to_world(Vector2.UP, camera).normalized()
	var scout := _tough_scout(_player.global_position + screen_up * 1.6)
	await _frames(3)
	await _tap(&"lock_on")
	_check(_player.lock_on.has_target(), "lock-on picks the nearby mouse")
	_check(&"lock_on" in _player_actions, "lock-on is reported")
	Input.action_press(&"move_down")
	await _frames(2)
	Input.action_press(&"attack_saber")
	await _frames(26)
	Input.action_release(&"attack_saber")
	Input.action_release(&"move_down")
	_check(&"launcher" in _actions, "back + saber is the launcher")
	_check(is_instance_valid(scout) and scout.is_airborne(), "the launcher throws the mouse into the air")
	await _wait_until(func() -> bool: return not _saber.is_swinging, 90)
	_check(&"launcher_jump" in _actions and _player.is_airborne(), "holding the button jumps up after it")
	Input.action_press(&"move_down")
	await _frames(2)
	await _tap(&"attack_saber")
	Input.action_release(&"move_down")
	_check(_saber.move_name() == &"helm_breaker", "back + saber in the air is the Helm Breaker")
	await _frames(60)
	_check(&"helm_breaker" in _player_actions, "the Helm Breaker slams into the ground")
	_check(not _player.is_airborne(), "the Nutcracker is back on the ground")
	if _player.lock_on.has_target():
		await _tap(&"lock_on")
	_check(not _player.lock_on.has_target(), "pressing lock-on again releases the target")
	_clear_enemies()
	await _frames(30)


func _test_taunt() -> void:
	var scout := _spawn_scout(_player.global_position + Vector3(3, 0, 0))
	scout.move_speed = 0.0
	await _frames(20)
	await _tap(&"taunt")
	_check(_player.state == Player.State.TAUNT, "taunt starts")
	var speed := _player.planar_speed()
	Input.action_press(&"move_right")
	await _frames(10)
	_check(_player.state == Player.State.TAUNT and _player.planar_speed() <= speed + 0.01, "taunting locks movement")
	Input.action_release(&"move_right")
	await _frames(55)
	_check(&"taunt" in _actions, "a finished taunt near a mouse gives style")
	_clear_enemies()
	await _frames(5)


func _test_snowball() -> void:
	await _frames(40)
	var aim := _player.get_aim_direction()
	var scout := _spawn_scout(_player.global_position + aim * 4.5)
	await _tap(&"throw_snowball")
	await _frames(30)
	_check(&"snowball_hit" in _actions, "snowball hits a mouse at range")
	_check(not is_instance_valid(scout) or scout._health < scout.max_health, "snowball deals damage")
	_clear_enemies()


func _test_ice_slide_and_bowling() -> void:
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
		_check(&"surf_attack" in _player_actions, "saber while riding is a surf attack")
		_check(_player.state == Player.State.RIDE, "the surf attack keeps him on the board")
		await _frames(25)
	if _player.state == Player.State.RIDE:
		await _tap(&"jump")
		_check(&"surf_dismount_slash" in _actions, "jumping off spins a slash")
		await _wait_until(_player.is_airborne, 40)
		_check(_player.state != Player.State.RIDE and _player.is_airborne(), "jump leaps off the board")
	_check(_player.state != Player.State.RIDE, "ride has ended")
	await _frames(30)
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored after slash")
	_clear_enemies()
	_player.global_position = Vector3(-2, 0, 3)
	await _frames(30)


func _test_ride_limit() -> void:
	var scout := _tough_scout(_player.global_position + Vector3(3, 0, 0))
	await _frames(2)
	var mountable := []
	for i in MouseEnemy.MAX_RIDES + 1:
		scout._enter(MouseEnemy.State.KNOCKED_DOWN)
		mountable.append(scout.can_be_mounted())
		if scout.can_be_mounted():
			scout.start_ride()
			scout.end_ride()
	_check(mountable == [true, true, true, false] and scout.rides_left() == 0, "each mouse can be ridden only three times")
	_clear_enemies()
	await _frames(10)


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
	_check(Fx.is_slow_motion() and Engine.time_scale < 0.5, "a perfect dodge slows time down")
	_check(_player.aura_level == 1, "a perfect dodge builds a level of aura")
	await _wait_until(func() -> bool: return not Fx.is_slow_motion(), 120)
	await _wait_until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0), 30)
	_check(is_equal_approx(Engine.time_scale, 1.0), "time speeds up again after the slow motion")
	await _wait_until(func() -> bool: return _player.state == Player.State.MOVE, 120)
	_player.take_hit(HitInfo.new(1, Vector3.ZERO))
	_check(_player.aura_level == 0, "getting hurt loses the aura")
	_player.heal(100)
	await _frames(60)


func _test_grand_waltz() -> void:
	Waltz.enabled = true
	Waltz.reset()
	StyleMeter.reset()
	_player.global_position = Vector3(0, 0, 12)
	await _frames(20)
	await _wait_for_beat()
	await _tap(&"dash")
	await _frames(4)
	_check(StyleMeter.value <= 0.001, "an action on the beat earns no style by itself")
	await _frames(30)
	var aim := _player.get_aim_direction()
	var side := aim.cross(Vector3.UP).normalized()
	var left := _spawn_scout(_player.global_position + side * 2.2)
	var right := _spawn_scout(_player.global_position - side * 2.2)
	for i in 3:
		await _wait_for_beat()
		await _tap(&"attack_saber")
	await _frames(20)
	_check(&"grand_waltz" in _actions, "the third swing on the beat is the Grand Waltz")
	_check(is_instance_valid(left) and left.is_frozen() and is_instance_valid(right) and right.is_frozen(),
			"the Grand Waltz freezes the mice all around")
	await _frames(40)
	Waltz.enabled = false
	_clear_enemies()
	await _frames(5)


func _test_special_combos() -> void:
	_player.global_position = Vector3(0, 0, 12)
	await _frames(40)
	var aim := _player.get_aim_direction()
	var scout := _tough_scout(_player.global_position + aim * 2.0)
	await _frames(3)
	await _tap(&"throw_snowball")
	await _frames(6)
	await _tap(&"attack_saber")
	await _frames(16)
	await _tap(&"attack_saber")
	await _frames(4)
	_check(_saber.move_name() == &"frost_lunge", "snowball → saber → saber is the Frost Lunge")
	await _frames(40)
	_clear_enemies()
	await _frames(40)
	aim = _player.get_aim_direction()
	scout = _tough_scout(_player.global_position + aim * 1.4)
	await _frames(3)
	await _tap(&"attack_saber")
	await _frames(38)
	await _tap(&"attack_saber")
	await _frames(14)
	await _frames(24)
	await _tap(&"attack_saber")
	await _frames(3)
	_check(_saber.move_name() == &"pause_flurry", "saber, pause, saber, pause, saber is the flurry")
	await _frames(45)
	_check(&"pause_flurry" in _actions, "the flurry lands")
	_clear_enemies()
	await _frames(30)
	Waltz.enabled = true
	Waltz.reset()
	for attempt in 3:
		(_player.get_node(^"SnowballThrower") as SnowballThrower).refill(8)
		for action: StringName in [&"throw_snowball", &"attack_saber", &"throw_snowball", &"attack_saber"]:
			await _wait_for_beat()
			await _tap(action)
		await _wait_until(func() -> bool: return _saber.move_name() == &"blizzard", 20)
		if _saber.move_name() == &"blizzard":
			break
		await _wait_until(func() -> bool: return not _saber.is_swinging, 120)
		await _frames(30)
	_check(_saber.move_name() == &"blizzard", "snowball → saber → snowball → saber on the beat is the Blizzard")
	await _frames(50)
	Waltz.enabled = false
	_player.refill_snowballs(99)
	await _frames(10)


func _test_snowball_ammo() -> void:
	_player.refill_snowballs(99)
	var full := _player.snowballs()
	_check(full == _player.max_snowballs(), "the pocket starts full")
	await _tap(&"throw_snowball")
	await _frames(20)
	_check(_player.snowballs() == full - 1, "a throw uses a snowball")
	while _player.snowballs() > 0:
		await _tap(&"throw_snowball")
		await _frames(20)
	await _tap(&"throw_snowball")
	await _frames(4)
	_check(&"snowball_empty" in _player_actions, "an empty pocket throws nothing")
	var heap := SnowHeap.new()
	_main.add_child(heap)
	heap.global_position = _player.global_position + Vector3(1.0, 0, 0)
	await _frames(3)
	_check(_player.interactable_now() == heap, "a snow heap next to him can be used")
	await _tap(&"mount")
	await _frames(30)
	_check(_player.snowballs() == full, "scooping a heap refills the pocket")
	_check(heap.scoops_left() == SnowHeap.SCOOPS - 1, "the heap shrinks")
	heap.queue_free()
	await _frames(5)


func _test_mouse_tactics() -> void:
	_player.global_position = Vector3(0, 0, 12)
	_player.heal(100)
	await _frames(10)
	var mice: Array[MouseEnemy] = []
	for i in 5:
		var angle := TAU * i / 5.0
		var mouse: MouseEnemy = SCOUT_SCENE.instantiate()
		mouse.position = _main.to_local(_player.global_position + Vector3(cos(angle), 0, sin(angle)) * 3.5)
		_main.add_child(mouse)
		mice.append(mouse)
	var most_attacking := 0
	for i in 150:
		await get_tree().physics_frame
		var attacking := 0
		for mouse in mice:
			if is_instance_valid(mouse) and mouse.state in [MouseEnemy.State.WINDUP, MouseEnemy.State.STRIKE]:
				attacking += 1
		most_attacking = maxi(most_attacking, attacking)
		_player.health = _player.max_health
	_check(most_attacking >= 1 and most_attacking <= MouseEnemy.MAX_ATTACKERS + 1,
		"mice take turns: at most %d attack at once (saw %d)" % [MouseEnemy.MAX_ATTACKERS, most_attacking])
	_clear_enemies()
	await _frames(5)
	var shooter: MouseEnemy = load("res://src/enemies/mouse_shooter.tscn").instantiate()
	shooter.position = _main.to_local(_player.global_position + Vector3(7, 0, 0))
	_main.add_child(shooter)
	var bullets := Bullets.ensure(_main)
	var fired := false
	for i in 240:
		await get_tree().physics_frame
		_player.health = _player.max_health
		if bullets.count() > 0:
			fired = true
			break
	_check(fired, "a shooter mouse fires crossbow bolts")
	_clear_enemies()
	bullets.clear(false)
	await _frames(20)


func _test_boss_phases() -> void:
	_player.global_position = Vector3(0, 0, 12)
	await _frames(10)
	var king: MouseKing = load("res://src/enemies/mouse_king.tscn").instantiate()
	king.position = _main.to_local(_player.global_position + Vector3(0, 0, -6))
	_main.add_child(king)
	var phases: Array[int] = []
	king.phase_changed.connect(func(phase: int) -> void: phases.append(phase))
	await _frames(5)
	king.take_hit(HitInfo.new(int(king.max_health * 0.4), Vector3.ZERO, 0.2, false, _player))
	await _frames(3)
	_check(not king.can_be_hit(), "the King roars between phases, untouchable")
	await _wait_until(func() -> bool: return not phases.is_empty(), 180)
	_check(phases == [2], "the King enters his second phase")
	var bullets := Bullets.ensure(_main)
	var cast := false
	for i in 400:
		await get_tree().physics_frame
		_player.health = _player.max_health
		if bullets.count() > 4:
			cast = true
			break
	_check(cast, "the second phase fills the air with magic")
	king.queue_free()
	bullets.clear(false)
	_clear_enemies()
	await _frames(10)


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
	var treats := _main.find_children("*", "Pickup", false, false).filter(
		func(treat: Node) -> bool: return (treat as Node3D).global_position.distance_to(Vector3(6, 0, 16)) < 1.0)
	_check(treats.size() == 1, "a smashed present drops a treat")
	if treats.is_empty():
		return
	_player.health = _player.max_health - 30
	_player.global_position = treats[0].global_position
	await _frames(6)
	var healed := _player.health - (_player.max_health - 30)
	_check(healed in [Pickup.MANDARIN_HEAL, Pickup.BAURSAK_HEAL], "the treat heals a little (+%d)" % healed)
	var mandarin := Pickup.spawn(_main, _player.global_position + Vector3(2, 0, 0), Pickup.Kind.MANDARIN)
	await _frames(2)
	var before := _player.health
	_player.global_position = mandarin.global_position
	await _frames(6)
	_check(_player.health - before == Pickup.MANDARIN_HEAL, "a mandarin heals MANDARIN_HEAL")


func _test_input_devices() -> void:
	var prompt := ActionPrompt.create(&"attack_saber")
	add_child(prompt)
	InputDevice.use(InputDevice.Device.KEYBOARD)
	await get_tree().process_frame
	_check(prompt.get_children().any(func(child: Node) -> bool: return child is MouseIcon), "keyboard prompt shows the mouse button")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	pad.pressed = true
	Input.parse_input_event(pad)
	await _frames(2)
	_check(InputDevice.is_gamepad(), "a pad button switches to the gamepad")
	_check(prompt.get_children().any(func(child: Node) -> bool: return child is PadIcon), "prompts swap to pad buttons")
	pad.pressed = false
	Input.parse_input_event(pad)
	_check(PadIcon.label_for(JOY_BUTTON_A, true) == "✕" and PadIcon.label_for(JOY_BUTTON_A, false) == "A",
		"PlayStation and Xbox glyphs differ")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F12
	key.keycode = KEY_F12
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	key.pressed = false
	Input.parse_input_event(key)
	_check(InputDevice.current == InputDevice.Device.KEYBOARD, "a key switches back to keyboard prompts")
	prompt.queue_free()


func _test_rebinding() -> void:
	var k := InputEventKey.new()
	k.physical_keycode = KEY_K
	Settings.rebind(&"jump", Settings.SLOT_KEYBOARD, k)
	_check(Settings.binding(&"jump", Settings.SLOT_KEYBOARD) == {"key": KEY_K}, "jump rebinds to K")
	_check(Settings.binding(&"throw_snowball", Settings.SLOT_ALT) == {"key": KEY_SPACE}, "the action that had K gets the old key")
	_check(InputMap.event_is_action(k, &"jump") and not InputMap.event_is_action(k, &"throw_snowball"), "the InputMap follows")
	var stick := InputEventJoypadButton.new()
	stick.button_index = JOY_BUTTON_LEFT_STICK
	Settings.rebind(&"lock_on", Settings.SLOT_PAD, stick)
	_check(Settings.binding(&"lock_on", Settings.SLOT_PAD) == {"pad": JOY_BUTTON_LEFT_STICK}, "gamepad slots rebind too")
	_check(Settings.is_reserved({"key": KEY_W}) and not Settings.is_reserved({"key": KEY_G}), "movement keys are reserved")
	var menu := SettingsMenu.open(self)
	await _frames(2)
	menu._start_capture(&"dash", Settings.SLOT_KEYBOARD)
	await _wait_until(func() -> bool: return Time.get_ticks_msec() - menu._capture_since > SettingsMenu.CAPTURE_GRACE * 1000.0 + 30.0, 240)
	var g := InputEventKey.new()
	g.physical_keycode = KEY_G
	g.keycode = KEY_G
	g.pressed = true
	Input.parse_input_event(g)
	await _settle_input()
	g.pressed = false
	Input.parse_input_event(g)
	await _settle_input()
	_check(Settings.binding(&"dash", Settings.SLOT_KEYBOARD) == {"key": KEY_G}, "the settings menu captures a new key")
	menu.close()
	Settings.reset_bindings()
	_check(Settings.binding(&"jump", Settings.SLOT_KEYBOARD) == {"key": KEY_SPACE}, "reset restores the defaults")
	await _frames(2)


func _test_cache_cleanup() -> void:
	var folder := "user://_smoke_cache"
	var inner := folder.path_join("SceneShaderGLES3/base")
	DirAccess.make_dir_recursive_absolute(inner)
	var file := FileAccess.open(inner.path_join("test.cache"), FileAccess.WRITE)
	file.store_buffer(PackedByteArray([1, 2, 3, 4]))
	file.close()
	var before := SettingsMenu.folder_size(folder)
	SettingsMenu.clear_folder(folder)
	_check(before == 4 and SettingsMenu.folder_size(folder) == 0 and DirAccess.dir_exists_absolute(inner),
		"clearing the quick start cache removes its files and keeps the folders")
	DirAccess.remove_absolute(inner)
	DirAccess.remove_absolute(folder.path_join("SceneShaderGLES3"))
	DirAccess.remove_absolute(folder)
	var menu := SettingsMenu.open(self)
	await _frames(2)
	var expected := tr("SETTINGS_CLEAR_CACHE") % ("%.1f" % (SettingsMenu.folder_size(SettingsMenu.SHADER_CACHE_DIR) / 1048576.0))
	_check(menu._cache_button != null and menu._cache_button.text == expected, "the graphics tab offers to clear the quick start cache")
	menu.close()
	await _frames(5)


func _wait_for_beat() -> void:
	for i in 120:
		await get_tree().process_frame
		if Waltz.phase() > 0.85:
			break
	for i in 60:
		await get_tree().process_frame
		if Waltz.phase() < 0.5:
			return


func _settle_input() -> void:
	await _frames(2)
	await get_tree().process_frame
	await get_tree().process_frame


func _test_language() -> void:
	var before := tr("MENU_PLAY")
	Settings.cycle_language()
	_check(tr("MENU_PLAY") != before, "language switch changes texts")
	Settings.set_language("kk")
	_check(tr("STYLE_RANK_SSS") == "Қарағанды стилі!", "kazakh translation loaded")
	Settings.set_language(_saved_language)


func _test_death_and_restart() -> void:
	while _player.health > 0:
		_player._invulnerable_left = 0.0
		_player.take_hit(HitInfo.new(30, Vector3.ZERO))
		await _frames(2)
	await _frames(5)
	_check(not _player.is_alive(), "player dies at zero health")
	_check(not GameState.is_running, "session ended on death")
	await _frames(90)
	_check(_main.get_node("ResultsScreen").visible, "results screen is shown")
	_check(get_tree().paused, "game is paused behind the results")

	GameState.restart()
	await _frames(2)
	await _wait_for_level()
	_main = get_tree().current_scene
	_player = get_tree().get_first_node_in_group(&"player")
	_check(_player != null and _player.is_alive(), "restart spawns a fresh Nutcracker")
	_check(GameState.kills == 0 and GameState.best_rank == 0 and GameState.is_running, "restart resets the session")
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale is normal after restart")
	_check(not get_tree().paused, "restart unpauses the game")
	await _frames(120)


func _spawn_scout(at: Vector3) -> MouseEnemy:
	var scout: MouseEnemy = SCOUT_SCENE.instantiate()
	scout.position = _main.to_local(at)
	_main.add_child(scout)
	scout._cooldown_left = 999.0
	scout.evade_chance = 0.0
	scout.hover_distance = 0.8
	scout.orbit_speed = 0.0
	return scout


func _tough_scout(at: Vector3) -> MouseEnemy:
	var scout := _spawn_scout(at)
	scout._health = 60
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


func _wait_for_level() -> void:
	await _wait_until(func() -> bool: return not get_tree().root.has_node(^"LoadingCurtain"), 900)
	_check(not get_tree().root.has_node(^"LoadingCurtain") and is_equal_approx(Engine.time_scale, 1.0),
		"the loading curtain lifts and time runs again")


func _wait_until(condition: Callable, max_frames: int) -> void:
	for i in max_frames:
		if condition.call():
			return
		await get_tree().physics_frame


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	print(("  ok    " if condition else "  FAIL  ") + description)
	if not condition:
		_failures.append(description)


func _finish() -> void:
	print("Style actions seen: ", ", ".join(PackedStringArray(_actions.duplicate())).left(300))
	if _failures.is_empty():
		print("SMOKE TEST PASSED")
	else:
		print("SMOKE TEST FAILED: %d problem(s)" % _failures.size())
	GameState.quit_game(0 if _failures.is_empty() else 1)

