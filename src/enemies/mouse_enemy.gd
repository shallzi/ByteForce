class_name MouseEnemy
extends CharacterBody3D

signal board_crashed
signal health_changed(current: int, maximum: int)

enum State { CHASE, WINDUP, STRIKE, STAGGER, KNOCKED_DOWN, RIDDEN, DEAD, FROZEN, AIRBORNE, EVADE }

const ATTACKS := {
	&"thrust": {"kind": &"melee", "min": 0.8, "range": 2.4, "windup": 0.5, "recover": 0.4, "lunge": 11.0,
		"damage": 1.0, "reach": 1.8, "cooldown": 1.4, "pose": &"thrust", "weight": 1.0},
	&"tail_sweep": {"kind": &"sweep", "min": 0.0, "range": 1.7, "windup": 0.55, "recover": 0.45, "radius": 2.1,
		"damage": 0.8, "cooldown": 2.2, "pose": &"sweep", "danger": true, "weight": 0.8},
	&"pounce": {"kind": &"leap", "min": 3.0, "range": 6.5, "windup": 0.55, "recover": 0.5, "radius": 1.5,
		"damage": 1.2, "cooldown": 3.0, "pose": &"pounce", "danger": true, "weight": 1.2},
	&"smash": {"kind": &"melee", "min": 0.0, "range": 2.3, "windup": 0.6, "recover": 0.5, "lunge": 6.5,
		"damage": 1.0, "reach": 2.3, "cooldown": 1.1, "pose": &"smash", "weight": 1.3, "impact": 1.1},
	&"stomp": {"kind": &"slam", "min": 0.0, "range": 0.0, "windup": 0.42, "recover": 0.55, "radius": 2.6,
		"offset": 0.0, "damage": 0.7, "cooldown": 0.9, "pose": &"slam", "danger": true, "revenge": true},
	&"ground_slam": {"kind": &"slam", "min": 0.0, "range": 3.2, "windup": 1.0, "recover": 0.8, "radius": 2.8,
		"offset": 1.2, "damage": 1.0, "cooldown": 2.4, "pose": &"slam", "danger": true, "weight": 1.0},
	&"shield_charge": {"kind": &"charge", "min": 3.0, "range": 12.0, "windup": 0.75, "recover": 0.6, "speed": 15.0,
		"time": 0.8, "damage": 0.9, "cooldown": 2.6, "pose": &"charge", "danger": true, "weight": 0.9},
	&"hammer_leap": {"kind": &"leap", "min": 2.2, "range": 6.5, "windup": 0.6, "recover": 0.6, "radius": 2.0,
		"leap_time": 0.62, "damage": 0.9, "cooldown": 2.2, "pose": &"hammer_leap", "danger": true, "weight": 1.4},
	&"bolt_shot": {"kind": &"shoot", "min": 1.4, "range": 13.0, "windup": 0.6, "recover": 0.5, "count": 1,
		"spread": 0.0, "speed": 13.0, "damage": 1.0, "cooldown": 1.6, "pose": &"aim", "weight": 1.0},
	&"bolt_volley": {"kind": &"shoot", "min": 3.0, "range": 11.0, "windup": 0.8, "recover": 0.55, "count": 3,
		"spread": 26.0, "interval": 0.17, "speed": 11.5, "damage": 1.0, "cooldown": 3.0, "pose": &"volley", "weight": 0.8},
	&"kick": {"kind": &"melee", "min": 0.0, "range": 1.5, "windup": 0.35, "recover": 0.3, "lunge": 5.0,
		"damage": 0.7, "reach": 1.6, "cooldown": 1.2, "pose": &"thrust", "weight": 1.0, "hop_back": true},
	&"hop_strike": {"kind": &"hop", "min": 0.0, "range": 4.2, "windup": 0.26, "recover": 0.35, "damage": 0.8,
		"reach": 1.25, "cooldown": 2.0, "pose": &"hop", "weight": 1.0, "air_target": true},
}
const MAX_ATTACKERS := 2
const MAX_SHOOTERS := 3
const MAX_BRUTES := 2
const POISE_REGEN := 1.8
const POISE_REGEN_DELAY := 1.0
const REVENGE_HITS := 3
const REVENGE_WINDOW := 1.8
const REVENGE_COOLDOWN := 3.0
const TOKEN_TIMEOUT := 3.0
const MAX_RIDES := 3
const STEADY_TIME := 1.5
const CLOSE_IN_MARGIN := 2.5
const BOLT_HEIGHT := 0.8
const DODGE_SLACK := 1.6
const REPATH_TIME := 0.35
const WAYPOINT_REACHED := 0.6
const SEPARATION_RADIUS := 1.3
const SEPARATION_WEIGHT := 1.6
const STUCK_TIME := 0.5
const UNSTICK_TIME := 0.45
const EVADE_TIME := 0.32
const EVADE_SPEED := 9.5
const EVADE_COOLDOWN := 2.5
const LEAP_TIME := 0.6
const HOP_TIME := 0.36
const AIR_TARGET_HEIGHT := 0.9
const MELEE_HEIGHT := 1.3
const SLOT_SPACING := 0.85
const GROUND_KINDS: Array[StringName] = [&"melee", &"sweep", &"slam", &"leap", &"charge", &"combo"]
const STRIKE_COLOR := Color(1.0, 0.3, 0.25)

static var _melee_tokens: Array[int] = []
static var _ranged_tokens: Array[int] = []
static var _brute_tokens: Array[int] = []

const BUMP_MIN_SPEED := 5.0
const WALL_SPLAT_SPEED := 8.0
const BUMP_COOLDOWN := 0.4
const STRIKE_TIME := 0.35
const DEATH_SLIDE_TIME := 0.8
const ICE_GRIP := 0.4
const FROZEN_KNOCKBACK := 1.6
const FROZEN_FRICTION := 0.5
const SHATTER_SPEED := 6.0
const SHATTER_DAMAGE := 3
const FROZEN_TINT := Color(0.55, 0.8, 1.0, 0.45)
const AIR_GRAVITY_SCALE := 2.0
const JUGGLE_GRAVITY_SCALE := 0.15
const JUGGLE_TIME := 0.45
const JUGGLE_LIFT := 2.2
const MAX_LAUNCH_WEIGHT := 4.0
const SLAM_SPEED := 26.0
const TREAT_CHANCE := 0.05

@export_group("Stats")
@export var max_health := 3
@export var move_speed := 5.0
@export var acceleration := 28.0
@export var weight := 1.0

@export_group("Attack")
@export var attack_range := 1.3
@export var attack_damage := 14
@export var windup_time := 0.5
@export var strike_lunge := 6.0
@export var attack_cooldown := 1.2
@export var attacks: PackedStringArray = []
var hold_attacks := false
@export var classic_attack := true

@export_group("Tactics")
@export var hover_distance := 3.4
@export var ranged := false
@export var orbit_speed := 2.2
@export_range(0.0, 1.0) var evade_chance := 0.0
@export var uses_tokens := true

@export_group("Balance")
@export var knockdown_speed := 8.0
@export var slips_on_ice := false
@export var super_armor := false
@export var mountable_when_staggered := false
@export var down_time := 1.1
@export var lying_height := 0.3
@export var poise := 0.0
@export var revenge_attack := &""

var state := State.CHASE

var _health := 0
var _state_time := 0.0
var _stagger_time := 0.0
var _cooldown_left := 0.0
var _facing := Vector3.FORWARD
var _emerge_left := 0.0
var _bump_cooldowns := {}
var _player: Player
var _scale_tween: Tween
var _frozen_time := 0.0
var _ice_block: IceBlock
var _juggle_left := 0.0
var _slammed := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _attack: Dictionary = {}
var _attack_name := &""
var _attack_cooldowns := {}
var _target_point := Vector3.ZERO
var _strike_hit := false
var _landed_at := -1.0
var _has_token := false
var _rides := 0
var _token_age := 0.0
var _steady_left := 0.0
var _path := PackedVector3Array()
var _path_index := 0
var _goal := Vector3.INF
var _repath_in := 0.0
var _stuck_for := 0.0
var _unstick_left := 0.0
var _unstick_direction := Vector3.ZERO
var _slot_angle := INF
var _strafe_sign := 1.0
var _strafe_flip_in := 2.0
var _evade_cooldown := 0.0
var _sight_check_in := 0.0
var _blocked_for := 0.0
var _shots_fired := 0
var _last_shot := -INF
var _poise_left := 0.0
var _poise_rest := 0.0
var _recent_hits := 0
var _recent_left := 0.0
var _revenge_cooldown := 0.0

@onready var _visual: MouseModel = $Visual
@onready var _surface_sensor: SurfaceSensor = $SurfaceSensor


func _ready() -> void:
	add_to_group(&"enemies")
	_health = max_health
	_poise_left = poise
	_cooldown_left = randf_range(0.3, attack_cooldown)
	_repath_in = randf_range(0.0, REPATH_TIME)
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	Events.player_action.connect(_on_player_action)


func _exit_tree() -> void:
	_release_token()


func emerge(direction: Vector3, duration: float) -> void:
	_face(direction)
	_visual.rotation.y = IsoMath.yaw_of(_facing)
	_visual.scale = Vector3(0.82, 1.2, 0.82)
	_emerge_left = duration


func is_emerging() -> bool:
	return _emerge_left > 0.0


func _physics_process(delta: float) -> void:
	if _emerge_left > 0.0:
		_emerge_left -= delta
		if _emerge_left <= 0.0:
			velocity = Vector3.ZERO
			_tween_scale(Vector3.ONE, 0.22, Tween.TRANS_BACK)
		return
	_state_time += delta
	_cooldown_left -= delta
	_juggle_left -= delta
	_evade_cooldown -= delta
	for attack_name in _attack_cooldowns:
		_attack_cooldowns[attack_name] -= delta
	if _has_token:
		_token_age += delta
	_steady_left -= delta
	_tick_poise(delta)
	_tick_bump_cooldowns(delta)

	match state:
		State.CHASE:
			_chase(delta)
		State.WINDUP:
			_windup(delta)
		State.STRIKE:
			_strike_update(delta)
		State.EVADE:
			_coast(delta)
			if _state_time >= EVADE_TIME:
				_enter(State.CHASE)
		State.STAGGER:
			_coast(delta)
			if _state_time >= _stagger_time:
				_enter(State.CHASE)
		State.KNOCKED_DOWN:
			_coast(delta)
			if _state_time >= down_time and planar_speed() < 1.0:
				_enter(State.CHASE)
		State.RIDDEN:
			pass
		State.DEAD:
			_coast(delta)
			if _state_time >= DEATH_SLIDE_TIME:
				_pop()
				return
		State.FROZEN:
			_slide_frozen(delta)
		State.AIRBORNE:
			var drag := exp(-1.5 * delta)
			velocity.x *= drag
			velocity.z *= drag

	_apply_gravity(delta)
	var velocity_before_move := velocity
	move_and_slide()
	_stay_off_bodies(velocity_before_move)
	if state == State.AIRBORNE and _state_time > 0.12 and is_on_floor():
		_land()
	_resolve_impacts(velocity_before_move)
	_update_visual(delta)


func can_be_hit() -> bool:
	return state != State.DEAD and state != State.RIDDEN and _emerge_left <= 0.0


func take_hit(hit: HitInfo) -> void:
	if not can_be_hit():
		return
	if hit.source is Player:
		StyleMeter.count_hit()
	if state == State.FROZEN:
		velocity += hit.knockback * FROZEN_KNOCKBACK / weight
		_visual.flash(0.06, Color(0.85, 0.95, 1.0, 0.7))
		Audio.play(&"bump", 0.1, -4.0)
		if hit.freeze > 0.0:
			_frozen_time = maxf(_frozen_time, _freeze_duration(hit.freeze))
		return
	var broken := false
	if poise > 0.0 and _is_standing():
		if _soak_hit(hit):
			return
		broken = true
	var armored := not broken and super_armor and (state == State.WINDUP or state == State.STRIKE) \
		and not hit.knockdown and hit.launch <= 0.0 and hit.freeze <= 0.0 and not hit.slam
	velocity += hit.knockback / weight * (0.3 if armored else 1.0)
	_punch()
	Audio.play(&"mouse_squeak")
	_damage(hit.damage)
	if state == State.DEAD or armored:
		return
	if hit.freeze > 0.0:
		freeze(hit.freeze)
		return
	if hit.slam and state == State.AIRBORNE:
		_slammed = true
		velocity = Vector3(velocity.x * 0.2, -SLAM_SPEED, velocity.z * 0.2)
		return
	if hit.launch > 0.0 and weight < MAX_LAUNCH_WEIGHT:
		launch(hit.launch)
		return
	if state == State.AIRBORNE:
		if hit.air or not hit.knockdown:
			velocity.y = maxf(velocity.y, JUGGLE_LIFT)
			_juggle_left = JUGGLE_TIME
		else:
			velocity.y = minf(velocity.y, -3.0)
		return
	if super_armor and state == State.KNOCKED_DOWN and not hit.knockdown:
		return
	var on_ice := get_surface().grip < ICE_GRIP
	var trips := planar_speed() > knockdown_speed or (slips_on_ice and on_ice)
	if super_armor and _steady_left > 0.0:
		trips = false
	if broken or hit.knockdown or trips:
		_enter(State.KNOCKED_DOWN)
	elif state != State.KNOCKED_DOWN:
		_stagger_time = hit.stagger_time / sqrt(maxf(weight, 1.0))
		_enter(State.STAGGER)


func freeze(seconds: float) -> void:
	if state == State.DEAD or state == State.RIDDEN:
		return
	_frozen_time = _freeze_duration(seconds)
	if state == State.FROZEN:
		return
	_enter(State.FROZEN)
	if _scale_tween:
		_scale_tween.kill()
	_visual.scale = Vector3.ONE
	_visual.frozen = true
	_visual.tint(FROZEN_TINT)
	var capsule := $CollisionShape3D.shape as CapsuleShape3D
	_ice_block = IceBlock.encase(self, capsule.radius if capsule else 0.4, capsule.height if capsule else 1.2)
	Audio.play(&"freeze", 0.1)


func is_frozen() -> bool:
	return state == State.FROZEN


func launch(speed: float) -> void:
	if state == State.DEAD or state == State.RIDDEN or state == State.FROZEN:
		return
	velocity.y = speed / sqrt(weight)
	velocity.x *= 0.3
	velocity.z *= 0.3
	_juggle_left = 0.0
	_slammed = false
	_enter(State.AIRBORNE)


func is_airborne() -> bool:
	return state == State.AIRBORNE


func saddle_point() -> Vector3:
	var capsule := $CollisionShape3D.shape as CapsuleShape3D
	var body_length := capsule.height if capsule else 1.2
	var thickness := capsule.radius if capsule else 0.4
	var heading := IsoMath.flat(velocity)
	heading = heading.normalized() if heading.length() > 0.5 else _facing
	return global_position + heading * body_length * 0.42 + Vector3.UP * (lying_height + thickness * 0.9)


func can_be_mounted() -> bool:
	if _rides >= MAX_RIDES:
		return false
	return state == State.KNOCKED_DOWN or (mountable_when_staggered and state == State.STAGGER)


func rides_left() -> int:
	return maxi(MAX_RIDES - _rides, 0)


func start_ride() -> void:
	_rides += 1
	_enter(State.RIDDEN)


func end_ride() -> void:
	if state == State.RIDDEN:
		_enter(State.KNOCKED_DOWN)


func drive(planar_velocity: Vector3) -> void:
	velocity.x = planar_velocity.x
	velocity.z = planar_velocity.z


func perform(attack_name: StringName) -> bool:
	var player := _find_player()
	if player == null or state != State.CHASE or _attack_info(attack_name).is_empty():
		return false
	_begin_attack(attack_name, player)
	return true


func state_time() -> float:
	return _state_time


func get_surface() -> SurfaceProfile:
	return _surface_sensor.current


func planar_speed() -> float:
	return IsoMath.flat(velocity).length()


func attack_pose() -> StringName:
	return _attack.get("pose", &"bite")


func current_windup() -> float:
	return _attack.get("windup", windup_time)


func current_attack() -> StringName:
	return _attack_name if state == State.WINDUP or state == State.STRIKE else &""


func _chase(delta: float) -> void:
	var player := _find_player()
	if player == null or not player.is_alive():
		_coast(delta)
		return
	var to_player := IsoMath.flat(player.global_position - global_position)
	var distance := to_player.length()
	_face(to_player)
	if _slot_angle == INF:
		_slot_angle = atan2(-to_player.z, -to_player.x)
	if _has_token and _token_age > TOKEN_TIMEOUT:
		_release_token()
		_cooldown_left = 0.6
	if not hold_attacks and _cooldown_left <= 0.0:
		var choice := _pick_attack(distance, player)
		var close_in := choice == &"" and not ranged and (not uses_tokens or distance <= hover_distance + CLOSE_IN_MARGIN)
		if (choice != &"" or close_in) and (_has_token or _take_token()):
			if choice != &"":
				_begin_attack(choice, player)
				return
			_steer_to(player.global_position, move_speed * (1.25 if super_armor else 1.0), delta)
			return
		if _has_token:
			_release_token()
	_hover(player, to_player, distance, delta)


func _hover(player: Player, to_player: Vector3, distance: float, delta: float) -> void:
	_strafe_flip_in -= delta
	if _strafe_flip_in <= 0.0:
		_strafe_flip_in = randf_range(1.5, 3.5)
		_strafe_sign = -_strafe_sign
	_slot_angle += _strafe_sign * minf(orbit_speed / maxf(hover_distance, 0.5), 1.0) * delta
	_slot_angle += _slot_spread() * delta
	if ranged:
		_find_line_of_fire(player, delta)
	var around := Vector3(cos(_slot_angle), 0.0, sin(_slot_angle))
	var goal := player.global_position + around * hover_distance
	var speed := move_speed * (0.65 if distance > hover_distance * 0.7 else 0.9)
	if not ranged and distance > hover_distance + CLOSE_IN_MARGIN:
		goal = player.global_position
		speed = move_speed * (1.15 if super_armor else 0.9)
	if ranged and distance < hover_distance * 0.55:
		var away := -to_player.normalized()
		var side := Vector3(-away.z, 0.0, away.x) * _strafe_sign
		goal = global_position + (away + side * 0.8).normalized() * 3.0
		speed = move_speed
	_steer_to(goal, speed, delta)
	_face(to_player)


func _steer_to(goal: Vector3, speed: float, delta: float) -> void:
	_repath_in -= delta
	if _repath_in <= 0.0 or _goal.distance_squared_to(goal) > 2.25:
		_repath_in = REPATH_TIME * randf_range(0.8, 1.2)
		_goal = goal
		_path = LevelNavigation.path(get_world_3d(), global_position, goal)
		_path_index = 0
	var target := goal
	while _path_index < _path.size():
		var waypoint := _path[_path_index]
		if IsoMath.flat(waypoint - global_position).length() < WAYPOINT_REACHED and _path_index < _path.size() - 1:
			_path_index += 1
			continue
		target = waypoint
		break
	var to_target := IsoMath.flat(target - global_position)
	var direction := to_target.normalized() if to_target.length() > 0.3 else Vector3.ZERO
	direction += _separation() * SEPARATION_WEIGHT
	if _unstick_left > 0.0:
		_unstick_left -= delta
		direction = _unstick_direction
	elif direction.length() > 0.2 and planar_speed() < 0.5:
		_stuck_for += delta
		if _stuck_for > STUCK_TIME:
			_stuck_for = 0.0
			_unstick_left = UNSTICK_TIME
			var side := Vector3(-direction.z, 0.0, direction.x).normalized()
			_unstick_direction = side * (1.0 if randf() < 0.5 else -1.0)
			_repath_in = 0.0
	else:
		_stuck_for = 0.0
	if direction.length() > 1.0:
		direction = direction.normalized()
	velocity = SlidePhysics.steer(velocity, direction * speed, acceleration, get_surface(), delta)


func _separation() -> Vector3:
	var push := Vector3.ZERO
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node == self:
			continue
		var away := IsoMath.flat(global_position - (node as Node3D).global_position)
		var distance := away.length()
		if distance < SEPARATION_RADIUS and distance > 0.01:
			push += away / distance * (1.0 - distance / SEPARATION_RADIUS)
	return push


func _attack_names() -> Array[StringName]:
	var names: Array[StringName] = []
	if classic_attack:
		names.append(&"bite")
	for attack_name in attacks:
		names.append(StringName(attack_name))
	if not ranged:
		names.append(&"hop_strike")
	return names


func _attack_info(attack_name: StringName) -> Dictionary:
	if attack_name == &"bite":
		return {"kind": &"melee", "min": 0.0, "range": attack_range, "windup": windup_time, "recover": STRIKE_TIME,
			"lunge": strike_lunge, "damage": 1.0, "reach": attack_range + 0.6, "cooldown": attack_cooldown,
			"pose": &"bite", "weight": 1.0}
	return ATTACKS.get(attack_name, {})


func _pick_attack(distance: float, player: Player) -> StringName:
	var options: Array[StringName] = []
	var total := 0.0
	var player_up := player.is_airborne() and player.global_position.y - global_position.y > AIR_TARGET_HEIGHT
	for attack_name in _attack_names():
		var info := _attack_info(attack_name)
		if info.is_empty() or info.get("revenge", false) or distance < info.get("min", 0.0) or distance > info["range"]:
			continue
		if info.get("air_target", false) and not player_up:
			continue
		if player_up and info["kind"] in GROUND_KINDS:
			continue
		if _attack_cooldowns.get(attack_name, 0.0) > 0.0:
			continue
		var line_height := BOLT_HEIGHT if info["kind"] == &"shoot" else 0.6
		if info["kind"] in [&"shoot", &"leap", &"charge"] and not _clear_line_to(player.global_position, line_height):
			continue
		options.append(attack_name)
		total += info.get("weight", 1.0)
	if options.is_empty():
		return &""
	var roll := randf() * total
	for attack_name in options:
		roll -= _attack_info(attack_name).get("weight", 1.0)
		if roll <= 0.0:
			return attack_name
	return options[-1]


func _clear_line_to(point: Vector3, height := 0.6) -> bool:
	var from := global_position + Vector3.UP * height
	var query := PhysicsRayQueryParameters3D.create(from, Vector3(point.x, from.y, point.z), Layers.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _begin_attack(attack_name: StringName, player: Player) -> void:
	_attack_name = attack_name
	_attack = _attack_info(attack_name)
	_token_age = 0.0
	_enter(State.WINDUP)
	var windup: float = _attack["windup"]
	_tween_scale(Vector3.ONE * 1.22, windup, Tween.TRANS_SINE)
	var lead: Vector3 = IsoMath.flat(player.velocity) * 0.18
	_target_point = player.global_position + lead
	_face(_target_point - global_position)
	var warn: bool = _attack.get("danger", false)
	match _attack["kind"]:
		&"sweep":
			Fx.danger_zone(global_position, _attack["radius"], windup)
		&"slam":
			_target_point = global_position + _facing * _attack.get("offset", 1.0)
			Fx.danger_zone(_target_point, _attack["radius"], windup)
		&"leap":
			var jump := IsoMath.flat(_target_point - global_position)
			_target_point = global_position + jump.limit_length(_attack["range"])
			Fx.danger_zone(_target_point, _attack["radius"], windup + _attack.get("leap_time", LEAP_TIME))
		&"charge":
			var length: float = _attack["speed"] * _attack["time"]
			Fx.danger_line(global_position, _facing, length, 1.1, windup)
		&"shoot":
			Fx.danger_line(global_position, _facing, minf(_attack["range"], 10.0), 0.12, windup, Color(1.0, 0.45, 0.2))
	if warn:
		Audio.play(&"danger", 0.05, -8.0)
	_on_attack_started(attack_name)


func _on_attack_started(_attack_name_started: StringName) -> void:
	pass


func _windup(delta: float) -> void:
	_coast(delta)
	var player := _find_player()
	var kind: StringName = _attack.get("kind", &"melee")
	var windup: float = _attack.get("windup", windup_time)
	if player and kind in [&"melee", &"shoot", &"combo"] and _state_time < windup * 0.7:
		_face(player.global_position - global_position)
	if _state_time >= windup:
		_strike()


func _strike() -> void:
	_enter(State.STRIKE)
	_strike_hit = false
	_landed_at = -1.0
	_last_shot = -INF
	_tween_scale(Vector3.ONE, 0.12, Tween.TRANS_BACK)
	var player := _find_player()
	match _attack.get("kind", &"melee"):
		&"melee":
			velocity += _facing * _attack.get("lunge", strike_lunge)
			Audio.play(&"mouse_squeak", 0.15)
		&"sweep":
			Audio.play(&"saber_swing", 0.1, -2.0)
			Fx.shockwave(global_position, _attack["radius"], STRIKE_COLOR)
			_area_hit(global_position, _attack["radius"], player)
		&"slam":
			Audio.play(&"slam", 0.1)
			Fx.shockwave(_target_point, _attack["radius"], STRIKE_COLOR)
			Fx.shake(0.35)
			_area_hit(_target_point, _attack["radius"], player)
		&"leap":
			var jump := IsoMath.flat(_target_point - global_position)
			var flight: float = _attack.get("leap_time", LEAP_TIME)
			velocity = jump / flight + Vector3.UP * _gravity * _attack.get("leap_gravity", 1.0) * flight * 0.5
			Audio.play(&"jump", 0.1)
		&"charge":
			Audio.play(&"launch", 0.1)
		&"shoot":
			_shots_fired = 0
			_fire_bolt(player)
		&"hop":
			_hop_at(player)


func _strike_update(delta: float) -> void:
	var kind: StringName = _attack.get("kind", &"melee")
	var recover: float = _attack.get("recover", STRIKE_TIME)
	var done := _state_time >= recover
	var player := _find_player()
	match kind:
		&"melee":
			_coast(delta)
			if not _strike_hit and _state_time >= 0.06 and player:
				_strike_hit = true
				var to_player := IsoMath.flat(player.global_position - global_position)
				var reach: float = _attack.get("reach", attack_range + 0.6)
				var in_reach := to_player.length() <= reach and _facing.dot(to_player.normalized()) > 0.35
				if _attack.has("impact"):
					var spot: Vector3 = global_position + _facing * float(_attack["impact"])
					Fx.shockwave(spot, 1.2, STRIKE_COLOR)
					Fx.snow_burst(spot + Vector3.UP * 0.2, 10)
					Fx.shake(0.18)
					Audio.play(&"slam", 0.15, -7.0)
					in_reach = in_reach or IsoMath.flat(player.global_position - spot).length() <= 1.2
				if _hit_player(player, in_reach, to_player.length() <= reach + DODGE_SLACK, _facing * 7.0) and _attack.get("hop_back", false):
					velocity = -_facing * 7.0
		&"leap":
			if _landed_at < 0.0:
				if _state_time > 0.12 and is_on_floor():
					_landed_at = _state_time
					velocity = Vector3.ZERO
					Fx.snow_burst(global_position + Vector3.UP * 0.2, 16)
					Fx.shockwave(global_position, _attack["radius"], STRIKE_COLOR)
					Fx.shake(0.35 if super_armor else 0.25)
					Audio.play(&"slam" if super_armor else &"land", 0.1)
					_area_hit(global_position, _attack["radius"], player)
					_on_leap_landed()
			else:
				_coast(delta)
			done = (_landed_at >= 0.0 and _state_time - _landed_at >= recover) or _state_time > 2.0
		&"charge":
			var rush: float = _attack["time"]
			if _state_time < rush:
				velocity.x = _facing.x * _attack["speed"]
				velocity.z = _facing.z * _attack["speed"]
				if player and not _strike_hit:
					var gap := IsoMath.flat(player.global_position - global_position).length()
					if gap < 1.4 or (gap < 1.4 + DODGE_SLACK and player.is_dodging()):
						_strike_hit = _hit_player(player, gap < 1.4, true, _facing * 13.0)
				if _hit_wall():
					Fx.shake(0.3)
					Fx.snow_burst(global_position + _facing * 0.6 + Vector3.UP * 0.6, 16)
					Audio.play(&"bump")
					_finish_attack()
					_stagger_time = 1.1
					_enter(State.STAGGER)
					return
			else:
				_coast(delta)
			done = _state_time >= rush + recover
		&"shoot":
			_coast(delta)
			var count: int = _attack.get("count", 1)
			var interval: float = _attack.get("interval", 0.0)
			if _shots_fired < count and _state_time >= interval * _shots_fired:
				_fire_bolt(player)
			done = _state_time >= interval * (count - 1) + recover
		&"hop":
			if player and not _strike_hit:
				var gap := (player.global_position + Vector3.UP * 0.75) - (global_position + Vector3.UP * 0.55)
				var reach: float = _attack["reach"]
				if gap.length() < reach + DODGE_SLACK:
					var push := IsoMath.flat(gap).normalized() * 6.0 + Vector3.DOWN * 4.0
					_strike_hit = _hit_player(player, gap.length() < reach, true, push)
			if _landed_at < 0.0:
				if _state_time > 0.12 and is_on_floor():
					_landed_at = _state_time
					velocity.x *= 0.3
					velocity.z *= 0.3
			else:
				_coast(delta)
			done = (_landed_at >= 0.0 and _state_time - _landed_at >= recover) or _state_time > 2.0
		_:
			_coast(delta)
	if done:
		_finish_attack()
		_enter(State.CHASE)


func _finish_attack() -> void:
	_cooldown_left = _attack.get("cooldown", attack_cooldown) * randf_range(0.85, 1.25)
	_attack_cooldowns[_attack_name] = _attack.get("cooldown", attack_cooldown) * 1.5
	_release_token()


func _area_hit(center: Vector3, radius: float, player: Player) -> void:
	if player == null:
		return
	var away := IsoMath.flat(player.global_position - center)
	var gap := away.length()
	var push := (away.normalized() if gap > 0.1 else _facing) * 9.0
	var share := lerpf(1.0, 0.5, clampf(gap / radius, 0.0, 1.0)) if _attack.get("falloff", false) else 1.0
	_hit_player(player, gap <= radius + 0.3, gap <= radius + DODGE_SLACK, push, share)


func _on_leap_landed() -> void:
	pass


func _hit_player(player: Player, in_reach: bool, near: bool, knockback: Vector3, share := 1.0) -> bool:
	if _attack.get("kind", &"melee") != &"hop" and player.global_position.y - global_position.y > MELEE_HEIGHT:
		return false
	if in_reach or (near and player.is_dodging()):
		var damage := maxi(1, roundi(attack_damage * float(_attack.get("damage", 1.0)) * share))
		player.take_hit(HitInfo.new(damage, knockback, 0.3, false, self))
		return true
	return false


func _hit_wall() -> bool:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var other := collision.get_collider()
		if other is MouseEnemy or other is Player:
			continue
		if collision.get_normal().dot(_facing) < -0.6:
			return true
	return false


func _fire_bolt(player: Player) -> void:
	var count: int = _attack.get("count", 1)
	var spread: float = deg_to_rad(_attack.get("spread", 0.0))
	var aim := _facing
	if player:
		var to_player := IsoMath.flat(player.global_position + IsoMath.flat(player.velocity) * 0.25 - global_position)
		if to_player.length() > 0.5:
			aim = to_player.normalized()
			_face(aim)
	var damage := maxi(1, roundi(attack_damage * float(_attack.get("damage", 1.0))))
	var angle := 0.0 if count == 1 else lerpf(-spread * 0.5, spread * 0.5, float(_shots_fired) / (count - 1))
	var direction := aim.rotated(Vector3.UP, angle)
	var speed: float = _attack["speed"]
	var from := global_position + Vector3.UP * BOLT_HEIGHT + direction * 0.7
	var bolt_velocity := direction * speed
	if player and player.is_airborne():
		var flat_distance := IsoMath.flat(player.global_position - from).length()
		var rise := player.global_position.y + 0.7 - from.y
		bolt_velocity.y = clampf(rise / maxf(flat_distance / speed, 0.15), -speed * 0.5, speed * 0.7)
	Bullets.fire(self, from, bolt_velocity, Bullets.Kind.BOLT, damage)
	_shots_fired += 1
	_last_shot = _state_time
	Audio.play(&"shoot", 0.1)


func time_since_shot() -> float:
	return _state_time - _last_shot if state == State.STRIKE and _attack.get("kind", &"") == &"shoot" else INF


func _hop_at(player: Player) -> void:
	if player == null:
		return
	var t := HOP_TIME
	var aim := player.global_position + IsoMath.flat(player.velocity) * t * 0.7
	aim.y = maxf(player.global_position.y + player.velocity.y * t - _gravity * t * t, global_position.y)
	var to := aim - global_position
	var rise := clampf(to.y + 0.2, 0.6, 4.5)
	velocity = IsoMath.flat(to).limit_length(_attack["range"]) / t + Vector3.UP * (rise / t + 0.5 * _gravity * t)
	_face(to)
	Audio.play(&"jump", 0.1)
	Audio.play(&"mouse_squeak", 0.2, -3.0)


func _stay_off_bodies(velocity_before: Vector3) -> void:
	if state == State.AIRBORNE or (state == State.STRIKE and _attack.get("kind", &"") in [&"leap", &"hop"]):
		return
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var other := collision.get_collider()
		if not (other is MouseEnemy or other is Player):
			continue
		velocity.y = minf(velocity.y, maxf(velocity_before.y, 0.0))
		if collision.get_normal().y > 0.4:
			var away := IsoMath.flat(global_position - (other as Node3D).global_position)
			velocity += (away.normalized() if away.length() > 0.05 else _facing) * 2.0
			velocity.y = minf(velocity.y, -1.0)


func _slot_spread() -> float:
	var push := 0.0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as MouseEnemy
		if other == null or other == self or other.ranged != ranged or other._slot_angle == INF or not other.uses_tokens:
			continue
		var gap := angle_difference(other._slot_angle, _slot_angle)
		if absf(gap) < SLOT_SPACING:
			push += (1.0 if gap >= 0.0 else -1.0) * (SLOT_SPACING - absf(gap))
	return clampf(push * 2.5, -1.6, 1.6)


func _find_line_of_fire(player: Player, delta: float) -> void:
	_sight_check_in -= delta
	if _sight_check_in > 0.0:
		return
	_sight_check_in = 0.4
	if _clear_line_to(player.global_position, BOLT_HEIGHT):
		_blocked_for = 0.0
		return
	_blocked_for += 0.4
	if _blocked_for >= 1.0:
		_blocked_for = 0.0
		_slot_angle += _strafe_sign * PI / 3.0

func _take_token() -> bool:
	if not uses_tokens:
		_has_token = true
		_token_age = 0.0
		return true
	var pool := _ranged_tokens if ranged else (_brute_tokens if super_armor else _melee_tokens)
	var holders := pool.filter(func(id: int) -> bool:
		var holder := instance_from_id(id) as MouseEnemy
		return holder != null and holder.is_inside_tree() and holder._has_token)
	pool.assign(holders)
	var limit := MAX_SHOOTERS if ranged else (MAX_BRUTES if super_armor else MAX_ATTACKERS + (1 if StyleMeter.rank >= 4 else 0))
	if pool.size() >= limit:
		return false
	pool.append(get_instance_id())
	_has_token = true
	_token_age = 0.0
	return true


func _release_token() -> void:
	if not _has_token:
		return
	_has_token = false
	_melee_tokens.erase(get_instance_id())
	_ranged_tokens.erase(get_instance_id())
	_brute_tokens.erase(get_instance_id())


func _on_player_action(action: StringName) -> void:
	if action != &"saber" or evade_chance <= 0.0 or _evade_cooldown > 0.0:
		return
	if state != State.CHASE:
		return
	var player := _find_player()
	if player == null:
		return
	var from_player := IsoMath.flat(global_position - player.global_position)
	if from_player.length() > 2.8 or player.facing().dot(from_player.normalized()) < 0.5:
		return
	_evade_cooldown = EVADE_COOLDOWN
	if randf() > evade_chance:
		return
	var side := Vector3(-from_player.z, 0.0, from_player.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
	velocity = from_player.normalized() * EVADE_SPEED + side * 3.0
	_cooldown_left = minf(_cooldown_left, 0.15)
	_enter(State.EVADE)
	Audio.play(&"mouse_squeak", 0.2, -4.0)


func _coast(delta: float) -> void:
	velocity = SlidePhysics.coast(velocity, get_surface(), delta)


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y <= 0.0:
		return
	var scale := 1.0
	if state == State.AIRBORNE:
		scale = JUGGLE_GRAVITY_SCALE if _juggle_left > 0.0 else AIR_GRAVITY_SCALE
	elif state == State.STRIKE:
		scale = _attack.get("leap_gravity", 1.0)
	velocity.y -= _gravity * scale * delta


func _land() -> void:
	velocity.y = 0.0
	if _slammed:
		_slammed = false
		velocity.y = 3.5
		Fx.snow_burst(global_position + Vector3.UP * 0.3, 14)
		_damage(1)
		if state == State.DEAD:
			return
	_enter(State.KNOCKED_DOWN)


func _freeze_duration(seconds: float) -> float:
	return seconds / (weight if poise > 0.0 else sqrt(weight))


func _slide_frozen(delta: float) -> void:
	var drag := exp(-FROZEN_FRICTION * delta)
	velocity.x *= drag
	velocity.z *= drag
	if is_instance_valid(_ice_block):
		_ice_block.set_crack(clampf((_state_time - _frozen_time + 0.8) / 0.8, 0.0, 1.0))
	if _state_time >= _frozen_time:
		_thaw(false)


func _thaw(smashed: bool) -> void:
	if is_instance_valid(_ice_block):
		_ice_block.break_apart(smashed)
	_ice_block = null
	_visual.frozen = false
	_visual.clear_tint()
	if smashed:
		StyleMeter.register(&"ice_shatter")
		Fx.callout(global_position + Vector3.UP * 2.0, "CALLOUT_SHATTER", Color(0.7, 0.92, 1.0), 0.8)
		Fx.shake(0.4)
		Fx.hitstop(0.05)
		_enter(State.KNOCKED_DOWN)
		_damage(SHATTER_DAMAGE)
	else:
		_stagger_time = 0.5
		_enter(State.STAGGER)


func _enter(new_state: State) -> void:
	if state == State.KNOCKED_DOWN and new_state == State.CHASE:
		_steady_left = STEADY_TIME
	if new_state not in [State.CHASE, State.WINDUP, State.STRIKE]:
		_release_token()
		if state == State.WINDUP or state == State.STRIKE:
			_cooldown_left = maxf(_cooldown_left, attack_cooldown * 0.5)
	state = new_state
	_state_time = 0.0


func _is_standing() -> bool:
	return state in [State.CHASE, State.WINDUP, State.STRIKE, State.STAGGER, State.EVADE]


func _tick_poise(delta: float) -> void:
	if poise <= 0.0:
		return
	_revenge_cooldown -= delta
	_recent_left -= delta
	if _recent_left <= 0.0:
		_recent_hits = 0
	_poise_rest -= delta
	if _poise_rest <= 0.0:
		_poise_left = minf(poise, _poise_left + POISE_REGEN * delta)


func _soak_hit(hit: HitInfo) -> bool:
	var heavy := hit.knockdown or hit.launch > 0.0 or hit.slam
	var cost := (2.0 if heavy else 1.0) + (1.0 if hit.freeze > 0.0 else 0.0)
	if slips_on_ice and get_surface().grip < ICE_GRIP:
		cost *= 1.5
	if _steady_left > 0.0:
		cost = 0.0
	_poise_left -= cost
	_poise_rest = POISE_REGEN_DELAY
	if _poise_left <= 0.0:
		_poise_left = poise
		_recent_hits = 0
		Fx.shockwave(global_position + Vector3.UP * 0.1, 1.6, Color(1.0, 0.85, 0.5))
		Fx.shake(0.3)
		Audio.play(&"shatter", 0.1, -6.0)
		return false
	velocity += hit.knockback / weight * 0.2
	_visual.flash(0.06)
	Audio.play(&"wood_knock", 0.15, -4.0)
	_damage(hit.damage)
	if state == State.DEAD:
		return true
	if hit.freeze > 0.0:
		freeze(hit.freeze)
		return true
	if state != State.CHASE and state != State.STAGGER:
		return true
	_recent_hits += 1
	_recent_left = REVENGE_WINDOW
	if _recent_hits >= REVENGE_HITS and _revenge_cooldown <= 0.0 and revenge_attack != &"":
		var player := _find_player()
		if player:
			_recent_hits = 0
			_revenge_cooldown = REVENGE_COOLDOWN
			_begin_attack(revenge_attack, player)
	return true


func _find_player() -> Player:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	return _player


func _is_tumbling() -> bool:
	return state in [State.STAGGER, State.KNOCKED_DOWN, State.RIDDEN, State.DEAD, State.FROZEN, State.AIRBORNE]


func _resolve_impacts(velocity_before_move: Vector3) -> void:
	if not _is_tumbling():
		return
	var impact := IsoMath.flat(velocity_before_move)
	var speed := impact.length()
	if speed < BUMP_MIN_SPEED:
		return
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var other := collision.get_collider()
		if other is MouseEnemy:
			_bump_into(other as MouseEnemy, impact)
		elif other is Player:
			continue
		elif state == State.FROZEN and speed >= SHATTER_SPEED and impact.normalized().dot(collision.get_normal()) < -0.5:
			velocity = impact.bounce(collision.get_normal()) * 0.25
			if other != null and other.has_method("take_hit"):
				other.take_hit(HitInfo.new(1, impact * 0.5, 0.0, false, self))
			_thaw(true)
			return
		elif speed >= WALL_SPLAT_SPEED and impact.normalized().dot(collision.get_normal()) < -0.5:
			_wall_splat(other, collision.get_normal(), impact)
			return


func _bump_into(other: MouseEnemy, impact: Vector3) -> void:
	var id := other.get_instance_id()
	if _bump_cooldowns.has(id) or not other.can_be_hit():
		return
	_bump_cooldowns[id] = BUMP_COOLDOWN
	other.take_hit(HitInfo.new(2 if state == State.FROZEN else 1, impact * 0.85, 0.4, true, self))
	velocity.x = impact.x * 0.5
	velocity.z = impact.z * 0.5
	StyleMeter.register(&"surf_bowl" if state == State.RIDDEN else &"enemy_collision")
	Fx.snow_burst((global_position + other.global_position) * 0.5 + Vector3.UP * 0.5, 12)
	Fx.shake(0.25)
	Fx.hitstop(0.03)
	Audio.play(&"bump")


func _wall_splat(wall: Object, normal: Vector3, impact: Vector3) -> void:
	velocity = impact.bounce(normal) * 0.3
	StyleMeter.register(&"wall_splat")
	Fx.snow_burst(global_position + Vector3.UP * 0.5, 16)
	Fx.shake(0.35)
	Audio.play(&"bump")
	if wall != null and wall.has_method("take_hit"):
		wall.take_hit(HitInfo.new(1, impact * 0.5, 0.0, false, self))
	if state == State.RIDDEN:
		board_crashed.emit()
	_damage(1)


func _tick_bump_cooldowns(delta: float) -> void:
	for id in _bump_cooldowns.keys():
		_bump_cooldowns[id] -= delta
		if _bump_cooldowns[id] <= 0.0:
			_bump_cooldowns.erase(id)


func _damage(amount: int) -> void:
	_health -= amount
	health_changed.emit(maxi(_health, 0), max_health)
	if _health <= 0 and state != State.DEAD:
		_die()


func _die() -> void:
	_release_token()
	if state == State.RIDDEN:
		board_crashed.emit()
	if is_instance_valid(_ice_block):
		_ice_block.break_apart(true)
		_visual.frozen = false
		_visual.clear_tint()
	_enter(State.DEAD)
	remove_from_group(&"enemies")
	Events.enemy_killed.emit(self)


func _pop() -> void:
	Fx.snow_burst(global_position + Vector3.UP * 0.5, 20)
	Audio.play(&"mouse_squeak", 0.2)
	if randf() < TREAT_CHANCE * StyleMeter.reward_multiplier():
		Pickup.spawn(get_parent(), Vector3(global_position.x, 0.0, global_position.z), Pickup.Kind.MANDARIN)
	queue_free()


func _is_lying() -> bool:
	return state in [State.KNOCKED_DOWN, State.RIDDEN, State.DEAD, State.AIRBORNE]


func _face(direction: Vector3) -> void:
	var flat_direction := IsoMath.flat(direction)
	if flat_direction.length_squared() > 0.0001:
		_facing = flat_direction.normalized()


func _update_visual(delta: float) -> void:
	var lying := _is_lying()
	if lying and planar_speed() > 1.0:
		_face(velocity)
	var blend := 1.0 - exp(-14.0 * delta)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, IsoMath.yaw_of(_facing), blend)
	_visual.rotation.x = lerpf(_visual.rotation.x, -PI * 0.5 if lying else 0.0, blend)
	_visual.position.y = lerpf(_visual.position.y, lying_height if lying else 0.0, blend)


func _punch() -> void:
	_visual.flash(0.08)
	_visual.scale = Vector3(1.35, 0.7, 1.35)
	_tween_scale(Vector3.ONE, 0.18, Tween.TRANS_BACK)


func _tween_scale(target: Vector3, duration: float, transition: Tween.TransitionType) -> void:
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(_visual, "scale", target, duration) \
		.set_trans(transition).set_ease(Tween.EASE_OUT)

