class_name Presentation
extends Node

const SCOUT: PackedScene = preload("res://src/enemies/mouse_scout.tscn")
const HEAVY: PackedScene = preload("res://src/enemies/mouse_heavy.tscn")
const SHOOTER: PackedScene = preload("res://src/enemies/mouse_shooter.tscn")
const KING: PackedScene = preload("res://src/enemies/mouse_king.tscn")

const RIGHT := Vector3(0.7071, 0.0, -0.7071)
const DOWN := Vector3(0.7071, 0.0, 0.7071)
const STURDY := 60
const PARTS := [
	["DEMO_INTRO", "Courtyard", Vector3(0.0, 0.2, 2.0), &"_part_intro", 5.0],
	["DEMO_MOVE", "Courtyard", Vector3(0.0, 0.2, 2.0), &"_part_move", 7.0],
	["DEMO_SABER", "Courtyard", Vector3(0.0, 0.2, 2.0), &"_part_saber", 11.0],
	["DEMO_SNOW", "Courtyard", Vector3(0.0, 0.2, 2.0), &"_part_snow", 8.0],
	["DEMO_DODGE", "Courtyard", Vector3(0.0, 0.2, 2.0), &"_part_dodge", 8.0],
	["DEMO_AIR", "Courtyard", Vector3(0.0, 0.2, 2.0), &"_part_air", 9.0],
	["DEMO_RIDE", "Courtyard", Vector3(0.0, 0.2, 2.0), &"_part_ride", 10.0],
	["DEMO_ENEMIES", "Pantry", Vector3(0.0, 0.2, 6.0), &"_part_enemies", 12.0],
	["DEMO_BOSS_1", "ThroneRoom", Vector3(0.0, 0.2, 4.0), &"_part_boss_1", 12.0],
	["DEMO_BOSS_2", "ThroneRoom", Vector3(0.0, 0.2, 4.0), &"_part_boss_2", 11.0],
	["DEMO_BOSS_3", "ThroneRoom", Vector3(0.0, 0.2, 4.0), &"_part_boss_3", 15.0],
	["DEMO_FINALE", "ThroneRoom", Vector3(0.0, 0.2, 4.0), &"_part_finale", 5.0],
]
const KING_OFFSET := Vector3(0.0, 0.2, -2.0)
const LEASH := 5.5
const ACTIONS: Array[StringName] = [&"attack_saber", &"dash", &"jump", &"mount", &"throw_snowball", &"taunt"]

var _level: LevelDirector
var _player: Player
var _ui: PresentationUI
var _running := false
var _switching := false
var _part := -1
var _token := 0
var _clock := 0.0
var _part_left := 0.0
var _zone := ""
var _home := Vector3.ZERO
var _king: MouseKing

var _aim_at: Node3D
var _fight := false
var _circle := false
var _fight_clock := 0.0
var _dash_clock := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_level = get_parent() as LevelDirector
	_player = _level.get_node("Player") as Player
	_player.demo_mode = true
	_ui = PresentationUI.new()
	add_child(_ui)
	var lengths: Array[float] = []
	for part: Array in PARTS:
		lengths.append(part[4])
	_ui.set_parts(lengths)
	_ui.set_clock(0.0)


func start() -> void:
	if _running:
		return
	_running = true
	_next_part()


func _exit_tree() -> void:
	_running = false
	_token += 1
	for action in ACTIONS:
		Input.action_release(action)


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_leave()
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode in [KEY_TAB, KEY_N, KEY_PAGEDOWN]:
		get_viewport().set_input_as_handled()
		_next_part()


func _process(delta: float) -> void:
	if not _running:
		return
	var passed := delta / maxf(Engine.time_scale, 0.01)
	if _switching:
		return
	_clock += passed
	_part_left -= passed
	_ui.set_clock(_clock)
	if _part_left <= 0.0:
		_next_part()


func _physics_process(delta: float) -> void:
	if not _running or _switching or not is_instance_valid(_player):
		return
	if _player.health < _player.max_health * 0.6 and Engine.get_physics_frames() % 15 == 0:
		_player.heal(3)
	var target: Node3D = _aim_at if _is_up(_aim_at) else null
	if target == null and (_fight or _circle):
		target = _nearest_enemy()
	if target and _player.state != Player.State.RIDE:
		var to_target := IsoMath.flat(target.global_position - _player.global_position)
		if to_target.length() > 0.2:
			_player.aim_override = to_target.normalized()
	elif _player.aim_override == Vector3.ZERO:
		_player.aim_override = _player.facing()
	if _fight:
		_fight_step(target, delta)
	elif _circle:
		_circle_step(delta)


func _next_part() -> void:
	if _switching or not _running:
		return
	_token += 1
	_let_go()
	_part += 1
	if _part >= PARTS.size():
		_leave()
		return
	var part: Array = PARTS[_part]
	_clock = 0.0
	for i in _part:
		_clock += PARTS[i][4]
	_part_left = part[4]
	_player.heal(_player.max_health)
	if part[1] != _zone:
		_switching = true
		var first := _zone.is_empty()
		if not first:
			await _ui.curtain(true, 0.3)
		_clear_enemies()
		_zone = part[1]
		_level.place_player(_zone, part[2])
		_home = _player.global_position
		if _zone == "ThroneRoom":
			_home = _level.get_node(_zone).global_position + Vector3(0.0, 0.2, 0.5)
		if not first:
			await get_tree().create_timer(0.15, true, false, true).timeout
			_ui.curtain(false, 0.35)
		_switching = false
	_ui.show_caption(_part, part[0])
	_ui.set_clock(_clock)
	call(part[3], _token)


func _leave() -> void:
	if not _running:
		return
	_running = false
	_token += 1
	_let_go()
	_player.demo_mode = false
	GameState.end_presentation()


func _part_intro(t: int) -> void:
	_player.aim_override = DOWN
	_player.move_override = DOWN * 0.7
	if not await _wait(t, 1.3):
		return
	_player.move_override = Vector3.ZERO
	await _tap(&"taunt")


func _part_move(t: int) -> void:
	var legs := [RIGHT, DOWN, -RIGHT, -DOWN]
	for i in legs.size():
		_player.move_override = legs[i]
		_player.aim_override = legs[i]
		if i % 2 == 1:
			_tap(&"jump")
		if not await _wait(t, 1.05 if i % 2 == 1 else 0.7):
			return
	_player.move_override = RIGHT
	_player.aim_override = RIGHT
	_tap(&"jump")
	if not await _wait(t, 0.4):
		return
	_tap(&"dash")
	if not await _wait(t, 0.9):
		return
	_player.move_override = -RIGHT
	_player.aim_override = -RIGHT
	_tap(&"dash")
	if not await _wait(t, 0.5):
		return
	_player.move_override = Vector3.ZERO


func _part_saber(t: int) -> void:
	var ahead := _front()
	var first := _spawn(SCOUT, _player.global_position + ahead * 2.6)
	var second := _spawn(SCOUT, _player.global_position + ahead * 2.6 + ahead.rotated(Vector3.UP, -PI * 0.5) * 2.4)
	_aim_at = first
	if not await _wait(t, 0.5) or not await _close_in(t, first, 1.4):
		return
	for i in 5:
		await _tap(&"attack_saber")
		if not await _wait(t, 0.2):
			return
	if not await _wait(t, 0.9):
		return
	_aim_at = second
	if not await _close_in(t, second, 1.4):
		return
	await _tap(&"attack_saber")
	if not await _wait(t, 0.62):
		return
	await _tap(&"attack_saber")
	await _tap(&"attack_saber")
	if not await _wait(t, 1.2):
		return
	_weaken(first, 2)
	_weaken(second, 2)
	_aim_at = null
	_fight = true


func _part_snow(t: int) -> void:
	_clear_enemies()
	_player.refill_snowballs(99)
	var ahead := _front()
	var target := _spawn(SCOUT, _player.global_position + ahead * 5.0)
	target.move_speed = 0.0
	_aim_at = target
	if not await _wait(t, 0.7):
		return
	for i in 2:
		await _tap(&"throw_snowball")
		if not await _wait(t, 0.55):
			return
	_aim_at = null
	_player.aim_override = ahead.rotated(Vector3.UP, 0.9)
	await _tap(&"throw_snowball")
	if not await _wait(t, 0.6):
		return
	_player.aim_override = ahead.rotated(Vector3.UP, -0.9)
	await _tap(&"throw_snowball")
	if not await _wait(t, 0.8):
		return
	_aim_at = target
	target.move_speed = 5.0
	_weaken(target, 2)
	for i in 3:
		await _tap(&"throw_snowball")
		if not await _wait(t, 0.5):
			return
	_fight = true


func _part_dodge(t: int) -> void:
	_clear_enemies()
	var brute := _spawn(HEAVY, _player.global_position + _front() * 2.0)
	_aim_at = brute
	if not await _wait(t, 0.8):
		return
	for attempt in 2:
		if not await _until(t, func() -> bool: return _is_up(brute) and brute.perform(&"smash"), 1.5):
			return
		var strike := func() -> bool: return brute.state != MouseEnemy.State.WINDUP \
				or brute.current_windup() - brute.state_time() <= 0.08
		if not await _until(t, strike, 2.0):
			return
		_player.move_override = IsoMath.flat(brute.global_position - _player.global_position).normalized()
		await _tap(&"dash")
		_player.move_override = Vector3.ZERO
		if not await _wait(t, 1.3):
			return
		for i in 3:
			await _tap(&"attack_saber")
			if not await _wait(t, 0.2):
				return
		if not await _wait(t, 0.6):
			return


func _part_air(t: int) -> void:
	_clear_enemies()
	for round in 2:
		var mouse := _spawn(SCOUT, _player.global_position + _front() * 1.7)
		_aim_at = mouse
		if not await _wait(t, 0.5):
			return
		var away := -IsoMath.flat(mouse.global_position - _player.global_position).normalized()
		_player.move_override = away
		if not await _wait(t, 0.05):
			return
		await _tap(&"attack_saber", 0.45)
		_player.move_override = Vector3.ZERO
		if not await _until(t, func() -> bool: return not _player._saber.is_swinging, 1.0):
			return
		await _tap(&"attack_saber")
		if not await _until(t, func() -> bool: return not _player._saber.is_swinging, 1.0):
			return
		_player.move_override = away
		await _tap(&"attack_saber")
		_player.move_override = Vector3.ZERO
		if not await _wait(t, 1.3):
			return
		_weaken(mouse, 1)
		await _tap(&"attack_saber")
		if not await _wait(t, 0.5):
			return


func _part_ride(t: int) -> void:
	_clear_enemies()
	var ahead := _front()
	var board := _spawn(SCOUT, _player.global_position + ahead * 1.8)
	var side := ahead.rotated(Vector3.UP, -PI * 0.5)
	for i in 3:
		_spawn(SCOUT, _player.global_position + ahead * (6.0 + i) + side * (i - 1) * 1.6, false)
	_aim_at = board
	if not await _wait(t, 0.4) or not await _close_in(t, board, 1.4):
		return
	for i in 5:
		await _tap(&"attack_saber")
		if not await _wait(t, 0.2):
			return
	if not await _wait(t, 0.3) or not await _close_in(t, board, 1.0):
		return
	_knock_down(board)
	_aim_at = null
	await _mount()
	if _player.state != Player.State.RIDE:
		_fight = true
		return
	_player.move_override = ahead
	if not await _wait(t, 1.2):
		return
	await _tap(&"attack_saber")
	if not await _wait(t, 1.0):
		return
	_player.move_override = side
	if not await _wait(t, 0.8):
		return
	await _tap(&"jump")
	_player.move_override = Vector3.ZERO
	if not await _wait(t, 0.8):
		return
	_fight = true


func _part_enemies(t: int) -> void:
	var squad: Array[Array] = [[SCOUT, 0.0, "DEMO_SCOUT"], [HEAVY, 70.0, "DEMO_BRUTE"], [SHOOTER, 150.0, "DEMO_CROSSBOW"],
		[SCOUT, 215.0, ""], [SHOOTER, 290.0, ""]]
	var shooters: Array[MouseEnemy] = []
	for entry in squad:
		var at := _player.global_position + Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(entry[1])) * 6.5
		var enemy := _spawn(entry[0], at, false, false)
		if enemy.ranged:
			shooters.append(enemy)
		if not String(entry[2]).is_empty():
			_name_tag(enemy, entry[2])
	if not await _wait(t, 0.8):
		return
	for shooter in shooters:
		shooter.perform(&"bolt_volley")
	if not await _wait(t, 0.6):
		return
	_fight = true


func _part_boss_1(t: int) -> void:
	_ensure_king()
	_aim_at = _king
	if not await _wait(t, 1.6):
		return
	if not await _king_attack(t, &"royal_rush"):
		return
	var close := func() -> bool: return not _is_up(_king) or _king.state != MouseEnemy.State.WINDUP \
			and _king.global_position.distance_to(_player.global_position) < 3.2
	if not await _until(t, close, 2.5):
		return
	_player.move_override = Vector3.ZERO
	await _tap(&"dash")
	if not await _wait(t, 1.0):
		return
	_fight = true
	if not await _wait(t, 2.2):
		return
	_fight = false
	if not await _king_attack(t, &"slam_ring"):
		return
	_player.move_override = IsoMath.flat(_player.global_position - _king.global_position).normalized()
	if not await _wait(t, 0.5):
		return
	_tap(&"dash")
	if not await _wait(t, 0.6):
		return
	_player.move_override = Vector3.ZERO
	await _tap(&"attack_saber")
	if not await _wait(t, 0.8):
		return
	if not await _king_attack(t, &"sceptre_combo"):
		return
	_fight = true


func _part_boss_2(t: int) -> void:
	_ensure_king()
	if not await _to_phase(t, 2):
		return
	_aim_at = _king
	_circle = true
	for attack: StringName in [&"twin_spiral", &"aimed_fans", &"bauble_rain"]:
		if not await _king_attack(t, attack):
			return
		if not await _until(t, func() -> bool: return not _is_up(_king) or _king.state == MouseEnemy.State.CHASE, 4.0):
			return
	_circle = false
	_fight = true


func _part_boss_3(t: int) -> void:
	_ensure_king()
	if not await _to_phase(t, 3):
		return
	_aim_at = _king
	if not await _king_attack(t, &"royal_leap"):
		return
	_player.move_override = IsoMath.flat(_player.global_position - _king.global_position).normalized()
	if not await _wait(t, 0.3):
		return
	_player.move_override = Vector3.ZERO
	var landed := func() -> bool: return not _is_up(_king) or _king.state != MouseEnemy.State.STRIKE \
			or _king.state_time() > 0.3 and _king.is_on_floor()
	if not await _until(t, landed, 3.0) or not await _wait(t, 0.7):
		return
	if not await _until(t, func() -> bool: return not _is_up(_king) or _king.state == MouseEnemy.State.CHASE, 2.5):
		return
	if not await _close_in(t, _king, 1.6):
		return
	_knock_down(_king)
	await _mount()
	if _player.state == Player.State.RIDE:
		_player.move_override = IsoMath.flat(_home - _player.global_position).normalized()
		if not await _wait(t, 0.8):
			return
		await _tap(&"attack_saber")
		if not await _wait(t, 0.6):
			return
		await _tap(&"jump")
		_player.move_override = Vector3.ZERO
	if not await _wait(t, 1.0):
		return
	_weaken(_king, 3)
	_fight = true


func _part_finale(t: int) -> void:
	if _is_up(_king):
		_king._damage(_king._health)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node != _king:
			node.queue_free()
	Bullets.clear_all(get_tree())
	Audio.play(&"zone_clear", 0.0)
	_player.aim_override = DOWN
	if not await _wait(t, 0.5):
		return
	await _tap(&"taunt")


func _ensure_king() -> void:
	if _is_up(_king):
		return
	_king = _spawn(KING, _level.get_node(_zone).global_position + KING_OFFSET, false) as MouseKing
	Events.boss_spawned.emit(_king)


func _king_attack(t: int, attack: StringName) -> bool:
	_fight = false
	if _is_up(_king) and _king.state == MouseEnemy.State.FROZEN:
		_king._thaw(false)
		_king._enter(MouseEnemy.State.CHASE)
	return await _until(t, func() -> bool: return _is_up(_king) and _king.perform(attack), 3.0)


func _to_phase(t: int, phase: int) -> bool:
	if _king.phase >= phase:
		return true
	_king.phase = maxi(_king.phase, phase - 1)
	_king._health = mini(_king._health, int(_king.max_health * MouseKing.PHASE_AT[phase - 1]) + 2)
	_king.health_changed.emit(_king._health, _king.max_health)
	_aim_at = _king
	_fight = true
	var reached := await _until(t, func() -> bool: return not _is_up(_king) or _king.phase >= phase, 4.0)
	if not reached and _is_up(_king):
		_king._pending_phase = phase
	_fight = false
	_player.move_override = IsoMath.flat(_player.global_position - _king.global_position).normalized()
	if not await _wait(t, 0.5):
		return false
	_player.move_override = Vector3.ZERO
	return await _until(t, func() -> bool: return not _is_up(_king) or _king.state == MouseEnemy.State.CHASE, 3.0)


func _fight_step(target: Node3D, delta: float) -> void:
	_fight_clock -= delta
	_dash_clock -= delta
	if _player.state == Player.State.RIDE:
		return
	if target == null:
		_player.move_override = Vector3.ZERO
		return
	var threat := _threat()
	if threat and _dash_clock <= 0.0:
		_dash_clock = 0.9
		_player.move_override = IsoMath.flat(threat.global_position - _player.global_position).normalized()
		_tap(&"dash")
		return
	var to_target := IsoMath.flat(target.global_position - _player.global_position)
	var reach := 2.4 if target is MouseKing else 1.6
	var to_home := IsoMath.flat(_home - _player.global_position)
	if to_home.length() > LEASH and to_target.dot(to_home) < 0.0:
		_player.move_override = to_home.normalized()
	elif to_target.length() > reach:
		_player.move_override = to_target.normalized()
		if to_target.length() > 4.0 and to_target.length() < 6.5 and _fight_clock <= 0.0 and _player.snowballs() > 0 \
				and randf() < 0.03:
			_fight_clock = 0.5
			_tap(&"throw_snowball")
	else:
		_player.move_override = Vector3.ZERO
		if _fight_clock <= 0.0:
			_fight_clock = 0.24
			_tap(&"attack_saber")


func _circle_step(delta: float) -> void:
	_fight_clock -= delta
	_dash_clock -= delta
	if not _is_up(_king) or _player.state == Player.State.RIDE:
		return
	var from_king := IsoMath.flat(_player.global_position - _king.global_position)
	var out := from_king.normalized() if from_king.length() > 0.1 else DOWN
	var tangent := Vector3.UP.cross(out)
	var to_home := IsoMath.flat(_home - _player.global_position)
	var pull := to_home * clampf((to_home.length() - LEASH) * 0.3, 0.0, 1.0) / maxf(to_home.length(), 0.01)
	_player.move_override = (tangent + out * clampf((6.5 - from_king.length()) * 0.5, -1.0, 1.0) + pull).normalized()
	if _dash_clock <= 0.0:
		_dash_clock = 1.1
		_tap(&"dash")
	elif _fight_clock <= 0.0:
		_fight_clock = 1.3
		_tap(&"attack_saber")


func _threat() -> MouseEnemy:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var mouse := node as MouseEnemy
		if mouse == null or mouse.state != MouseEnemy.State.WINDUP:
			continue
		var left := mouse.current_windup() - mouse.state_time()
		if left < 0.0 or left > 0.09:
			continue
		if mouse.global_position.distance_to(_player.global_position) <= 3.4:
			return mouse
	return null


func _close_in(t: int, target: Node3D, reach: float) -> bool:
	var near := func() -> bool:
		if not _is_up(target):
			return true
		var to_target := IsoMath.flat(target.global_position - _player.global_position)
		_player.move_override = to_target.normalized() if to_target.length() > reach else Vector3.ZERO
		return to_target.length() <= reach
	var arrived := await _until(t, near, 1.6)
	_player.move_override = Vector3.ZERO
	return arrived or t == _token


func _tap(action: StringName, hold := 0.0) -> void:
	await get_tree().physics_frame
	Input.action_press(action)
	await get_tree().physics_frame
	if hold > 0.0:
		await get_tree().create_timer(hold, true, true).timeout
	Input.action_release(action)


func _wait(t: int, seconds: float) -> bool:
	if t != _token:
		return false
	await get_tree().create_timer(seconds, true, true).timeout
	return t == _token


func _until(t: int, condition: Callable, timeout: float) -> bool:
	var left := timeout
	while t == _token and left > 0.0:
		if condition.call():
			return true
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
	return t == _token and condition.call()


func _let_go() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	_aim_at = null
	_fight = false
	_circle = false
	if is_instance_valid(_player):
		_player.move_override = Vector3.ZERO
		_player.attack_held_override = -1


func _spawn(scene: PackedScene, at: Vector3, sturdy := true, hold := true) -> MouseEnemy:
	var enemy := scene.instantiate() as MouseEnemy
	if sturdy:
		enemy.max_health = STURDY
	enemy.hold_attacks = hold
	enemy.position = _level.to_local(at)
	_level.add_child(enemy)
	Fx.snow_burst(at + Vector3.UP * 0.5, 18)
	return enemy


func _clear_enemies() -> void:
	if _player.state == Player.State.RIDE:
		_player._surf.dismount(false)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		Fx.snow_burst((node as Node3D).global_position + Vector3.UP * 0.5, 10)
		node.queue_free()
	_king = null
	Bullets.clear_all(get_tree(), false)


func _mount() -> void:
	await _tap(&"mount")
	if _player.state != Player.State.RIDE and _player.can_mount_now() and _player._surf.try_mount():
		_player._enter(Player.State.RIDE)
		Events.player_action.emit(&"mount")


func _knock_down(enemy: MouseEnemy) -> void:
	if _is_up(enemy) and enemy.state != MouseEnemy.State.KNOCKED_DOWN:
		enemy.take_hit(HitInfo.new(0, Vector3.ZERO, 0.4, true, _player))


static func _weaken(enemy: MouseEnemy, health: int) -> void:
	if is_instance_valid(enemy):
		enemy._health = mini(enemy._health, health)
		enemy.hold_attacks = false


static func _is_up(node) -> bool:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return false
	return not (node is MouseEnemy and (node as MouseEnemy).state == MouseEnemy.State.DEAD)


func _nearest_enemy() -> MouseEnemy:
	var best: MouseEnemy = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var mouse := node as MouseEnemy
		if not _is_up(mouse):
			continue
		var distance := mouse.global_position.distance_squared_to(_player.global_position)
		if distance < best_distance:
			best = mouse
			best_distance = distance
	return best


func _front() -> Vector3:
	var home := IsoMath.flat(_home - _player.global_position)
	return home.normalized() if home.length() > 3.0 else RIGHT


func _name_tag(enemy: MouseEnemy, key: String) -> void:
	var tag := Label3D.new()
	tag.text = key
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.render_priority = 10
	tag.font = Typography.font(&"badge")
	tag.font_size = 54
	tag.outline_size = 14
	tag.pixel_size = 0.006
	tag.modulate = Color(1.0, 0.9, 0.55)
	tag.outline_modulate = Color(0.06, 0.07, 0.16)
	tag.shaded = false
	tag.position = Vector3.UP * 2.3
	enemy.add_child(tag)
	var tween := tag.create_tween()
	tween.tween_interval(4.5)
	tween.tween_property(tag, "modulate:a", 0.0, 0.5)
	tween.tween_callback(tag.queue_free)

