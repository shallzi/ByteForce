class_name Player
extends CharacterBody3D

signal animation_changed(animation: StringName)
signal aura_changed(level: int)

enum State { MOVE, ATTACK, DASH, RIDE, HURT, DEAD, TAUNT, SCOOP }

const HEAVY_HIT := 16
const BRUTAL_HIT := 26
const TAUNT_TIME := 0.9
const TAUNT_RADIUS := 7.0
const COYOTE_TIME := 0.1
const AIM_ASSIST_DEGREES := 28.0
const AIM_ASSIST_RANGE := 6.0
const DODGE_SLOW_TIME := 0.5
const AURA_MAX := 3
const AURA_TIME := 8.0
const AURA_SPEED := [0.0, 0.1, 0.15, 0.22]
const AURA_DAMAGE := [0, 0, 1, 1]
const SCOOP_TIME := 0.35
const DEMO_MIN_HEALTH := 30

@export_group("Movement")
@export var move_speed := 7.0
@export var acceleration := 60.0
@export_range(0.0, 1.0) var attack_control := 0.25
@export_range(0.0, 1.0) var air_control := 0.55

@export_group("Jump")
@export var jump_speed := 9.0
@export var gravity_scale := 2.0

@export_group("Dash")
@export var dash_speed := 17.0
@export var dash_time := 0.18
@export var dash_cooldown := 0.45

@export_group("Health")
@export var max_health := 100
@export var hurt_time := 0.35
@export var invulnerability_time := 1.0

var state := State.MOVE
var health := 0
var time_since_throw := INF
var aim_override := Vector3.ZERO
var attack_held_override := -1
var move_override := Vector3.ZERO
var demo_mode := false
var aura_level := 0
var held_item: Node3D

var _state_time := 0.0
var _dash_cooldown_left := 0.0
var _invulnerable_left := 0.0
var _hover_left := 0.0
var _since_floor := 0.0
var _was_airborne := false
var _facing := Vector3.FORWARD
var _pad_aim := Vector3.ZERO
var _animation := &"idle"
var _aura_left := 0.0
var _dodged_this_dash := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _visual: NutcrackerModel = $Visual
@onready var _saber: Saber = $Saber
@onready var _thrower: SnowballThrower = $SnowballThrower
@onready var _surf: SurfController = $SurfController
@onready var _surface_sensor: SurfaceSensor = $SurfaceSensor
var lock_on: LockOn
var _dodge_aura: DodgeAura


func _ready() -> void:
	add_to_group(&"player")
	health = max_health
	lock_on = LockOn.new()
	lock_on.name = "LockOn"
	add_child(lock_on)
	_saber.swing_started.connect(_on_swing_started)
	add_child(BeatRing.new())
	add_child(SkateFigure.new())
	add_child(SurfaceKick.new())
	add_child(StyleAura.new())
	_dodge_aura = DodgeAura.new()
	add_child(_dodge_aura)
	Events.player_health_changed.emit.call_deferred(health, max_health)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_dash_cooldown_left -= delta
	_invulnerable_left -= delta
	_hover_left -= delta
	time_since_throw += delta
	_since_floor = 0.0 if is_on_floor() else _since_floor + delta
	_tick_aura(delta)

	var move_input := _read_move_input()
	if state != State.RIDE and state != State.DEAD:
		_face(get_aim_direction())

	if state == State.RIDE:
		_handle_ride_input()
	else:
		_handle_action_input(move_input)

	match state:
		State.MOVE:
			_walk(move_input, delta)
		State.ATTACK:
			velocity = SlidePhysics.steer(velocity, Vector3.ZERO, acceleration * attack_control, current_surface(), delta)
			if not _saber.is_swinging:
				_enter(State.MOVE)
		State.DASH:
			if is_airborne():
				velocity.y = maxf(velocity.y, 0.0)
			if _state_time >= dash_time:
				_enter(State.MOVE)
		State.SCOOP:
			velocity = SlidePhysics.coast(velocity, current_surface(), delta)
			if _state_time >= SCOOP_TIME:
				_enter(State.MOVE)
		State.RIDE:
			_surf.update_ride(delta, move_input)
		State.HURT:
			velocity = SlidePhysics.coast(velocity, current_surface(), delta)
			if _state_time >= hurt_time:
				_enter(State.MOVE)
		State.TAUNT:
			velocity = SlidePhysics.coast(velocity, current_surface(), delta)
			if _state_time >= TAUNT_TIME:
				_finish_taunt()
		State.DEAD:
			velocity = SlidePhysics.coast(velocity, current_surface(), delta)

	if state != State.RIDE:
		_apply_gravity(delta)
		var velocity_before := velocity
		move_and_slide()
		_stay_off_mice(velocity_before)
		_check_landing()

	StyleMeter.track_player_motion(planar_speed(), delta, is_airborne())
	_update_visual(delta)
	_update_animation()


func take_hit(hit: HitInfo) -> void:
	if state == State.DEAD:
		return
	if state == State.DASH:
		_perfect_dodge()
		return
	if state == State.RIDE or _invulnerable_left > 0.0:
		return

	health -= hit.damage
	if demo_mode:
		health = maxi(health, DEMO_MIN_HEALTH)
	velocity += hit.knockback
	_invulnerable_left = invulnerability_time
	_saber.cancel()
	_set_aura(0)
	_drop_held_item()
	StyleMeter.on_player_damaged(1 if hit.damage < HEAVY_HIT else (2 if hit.damage < BRUTAL_HIT else 3))
	_visual.flash(0.1)
	Events.player_health_changed.emit(health, max_health)
	Fx.shake(0.5)
	Fx.hitstop(0.06)
	Audio.play(&"player_hurt")
	if health <= 0:
		health = 0
		_enter(State.DEAD)
		Events.player_died.emit()
	else:
		_enter(State.HURT)


func heal(amount: int) -> void:
	if state == State.DEAD:
		return
	health = mini(health + amount, max_health)
	Events.player_health_changed.emit(health, max_health)


func is_alive() -> bool:
	return state != State.DEAD


func is_dodging() -> bool:
	return state == State.DASH


func aura_damage_bonus() -> int:
	return AURA_DAMAGE[aura_level]


func aura_time_left() -> float:
	return _aura_left if aura_level > 0 else 0.0


func snowballs() -> int:
	return _thrower.ammo


func max_snowballs() -> int:
	return _thrower.max_ammo


func refill_snowballs(amount: int) -> int:
	return _thrower.refill(amount)


func is_airborne() -> bool:
	return state != State.RIDE and not is_on_floor() and _since_floor > 0.02


func state_time() -> float:
	return _state_time


func planar_speed() -> float:
	return IsoMath.flat(velocity).length()


func current_surface() -> SurfaceProfile:
	return _surface_sensor.current


func facing() -> Vector3:
	return _facing


func can_mount_now() -> bool:
	return state != State.RIDE and state != State.DEAD and _surf.find_board() != null


func interactable_now() -> Node3D:
	if state == State.RIDE or state == State.DEAD or is_airborne():
		return null
	var best: Node3D = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group(&"interactables"):
		var thing := node as Node3D
		if not thing.has_method("can_interact") or not thing.can_interact(self):
			continue
		var distance := IsoMath.flat(thing.global_position - global_position).length()
		if distance <= thing.get(&"reach") and distance < best_distance:
			best = thing
			best_distance = distance
	return best


func is_attack_held() -> bool:
	if attack_held_override >= 0:
		return attack_held_override == 1
	return Input.is_action_pressed(&"attack_saber")


func get_aim_direction(ignore_lock := false) -> Vector3:
	if aim_override != Vector3.ZERO:
		return IsoMath.flat(aim_override).normalized()
	if not ignore_lock and lock_on and lock_on.has_target():
		var to_target := IsoMath.flat(lock_on.target.global_position - global_position)
		if to_target.length() > 0.2:
			return to_target.normalized()
	if InputDevice.is_gamepad():
		return _pad_aim_direction()
	var point: Variant = IsoMath.mouse_on_ground(get_viewport(), global_position.y)
	if point == null:
		return _facing
	var to_cursor := IsoMath.flat(point - global_position)
	return to_cursor.normalized() if to_cursor.length() > 0.3 else _facing


func ride_follow(saddle: Vector3, heading: Vector3, board_velocity: Vector3) -> void:
	global_position = saddle
	velocity = board_velocity
	_face(heading)


func on_dismounted(launch_velocity: Vector3) -> void:
	velocity = launch_velocity
	_invulnerable_left = maxf(_invulnerable_left, 0.3)
	_enter(State.MOVE)


func air_hover(duration: float) -> void:
	velocity.y = maxf(velocity.y, 0.8)
	_hover_left = duration


func start_plunge(aim: Vector3, speed: float) -> void:
	_hover_left = 0.0
	velocity = IsoMath.flat(aim) * 2.0 + Vector3.DOWN * speed
	_enter(State.ATTACK)


func jump_with(speed: float) -> void:
	velocity.y = speed
	_since_floor = COYOTE_TIME + 0.01
	Events.player_action.emit(&"launcher_jump")


func _read_move_input() -> Vector3:
	if move_override != Vector3.ZERO:
		return IsoMath.flat(move_override).limit_length(1.0)
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return IsoMath.screen_to_world(input, get_viewport().get_camera_3d())


func _is_back_input(move_input: Vector3) -> bool:
	if move_input.length() < 0.5:
		return false
	return move_input.normalized().dot(get_aim_direction()) < -0.55


func _handle_action_input(move_input: Vector3) -> void:
	if state == State.HURT or state == State.DEAD or state == State.TAUNT:
		return
	if state == State.SCOOP:
		return
	if Input.is_action_just_pressed(&"dash") and _dash_cooldown_left <= 0.0:
		_start_dash(move_input)
	elif Input.is_action_just_pressed(&"jump") and state == State.MOVE and _since_floor <= COYOTE_TIME:
		_jump()
	elif Input.is_action_just_pressed(&"mount"):
		_use_mount_key()
	elif Input.is_action_just_pressed(&"taunt") and state == State.MOVE and not is_airborne():
		_start_taunt()
	elif Input.is_action_just_pressed(&"attack_saber") and state != State.DASH:
		_saber.attack(get_aim_direction(), _is_back_input(move_input))
		if _saber.is_swinging:
			_enter(State.ATTACK)
	if Input.is_action_just_pressed(&"throw_snowball"):
		_throw_snowball(true)


func _use_mount_key() -> void:
	var hands_free := not is_instance_valid(held_item)
	if hands_free and not is_airborne() and _surf.try_mount():
		_enter(State.RIDE)
		Events.player_action.emit(&"mount")
	elif state == State.MOVE and _try_interact():
		pass
	elif not is_airborne() and _surf.try_mount():
		_enter(State.RIDE)
		Events.player_action.emit(&"mount")


func _handle_ride_input() -> void:
	if Input.is_action_just_pressed(&"attack_saber"):
		_saber.attack(get_aim_direction())
		Events.player_action.emit(&"surf_attack")
	elif Input.is_action_just_pressed(&"jump"):
		_surf.dismount(true)
	elif Input.is_action_just_pressed(&"mount") or Input.is_action_just_pressed(&"dash"):
		_surf.dismount(false)
	elif Input.is_action_just_pressed(&"throw_snowball"):
		_throw_snowball(false)


func _throw_snowball(turn: bool) -> void:
	var aim := get_aim_direction()
	if is_instance_valid(held_item) and held_item.has_method("throw_from"):
		var item := held_item
		held_item = null
		item.throw_from(self, aim)
		_face(aim, true)
		time_since_throw = 0.0
		Events.player_action.emit(&"throw_item")
		return
	if _thrower.try_throw(aim):
		_saber.note_snowball(Waltz.judge_action())
		if turn:
			_face(aim, true)
		time_since_throw = 0.0
		Events.player_action.emit(&"snowball")


func _try_interact() -> bool:
	var thing := interactable_now()
	if thing == null:
		return false
	thing.interact(self)
	return true


func start_scoop() -> void:
	_saber.cancel()
	_enter(State.SCOOP)
	Audio.play(&"scoop", 0.1)
	Events.player_action.emit(&"scoop")


func hold_item(item: Node3D) -> void:
	_drop_held_item()
	held_item = item


func _drop_held_item() -> void:
	if is_instance_valid(held_item) and held_item.has_method("drop"):
		held_item.drop()
	held_item = null


func _pad_aim_direction() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	if stick.length() > 0.3:
		_pad_aim = IsoMath.screen_to_world(stick, camera).normalized()
		return _pad_aim
	var move := _read_move_input()
	if move.length() > 0.3:
		_pad_aim = move.normalized()
	var aim := _pad_aim if _pad_aim != Vector3.ZERO else _facing
	return _assist(aim)


func _assist(aim: Vector3) -> Vector3:
	var best := aim
	var best_distance := AIM_ASSIST_RANGE
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Node3D
		if enemy.has_method(&"is_emerging") and enemy.is_emerging():
			continue
		var to_enemy := IsoMath.flat(enemy.global_position - global_position)
		var distance := to_enemy.length()
		if distance < best_distance and distance > 0.1 and rad_to_deg(aim.angle_to(to_enemy)) < AIM_ASSIST_DEGREES:
			best = to_enemy / distance
			best_distance = distance
	return best


func _walk(move_input: Vector3, delta: float) -> void:
	var control := air_control if is_airborne() else 1.0
	var speed: float = move_speed * (1.0 + AURA_SPEED[aura_level])
	velocity = SlidePhysics.steer(velocity, move_input * speed, acceleration * control, current_surface(), delta)


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y <= 0.0:
		return
	var scale := gravity_scale * (0.12 if _hover_left > 0.0 else 1.0)
	velocity.y -= _gravity * scale * delta
	if _hover_left > 0.0:
		velocity.y = maxf(velocity.y, -1.0)


func _stay_off_mice(velocity_before: Vector3) -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if not collision.get_collider() is MouseEnemy:
			continue
		velocity.y = minf(velocity.y, maxf(velocity_before.y, 0.0))
		if collision.get_normal().y > 0.4:
			var away := IsoMath.flat(global_position - (collision.get_collider() as Node3D).global_position)
			velocity += (away.normalized() if away.length() > 0.05 else _facing) * 2.5
			velocity.y = minf(velocity.y, -1.0)


func _check_landing() -> void:
	var airborne := not is_on_floor()
	if _was_airborne and not airborne:
		Audio.play(&"land", 0.1, -6.0)
		Fx.snow_burst(global_position + Vector3.UP * 0.1, 6)
		Events.player_action.emit(&"land")
	_was_airborne = airborne


func _jump() -> void:
	velocity.y = jump_speed
	_since_floor = COYOTE_TIME + 0.01
	Waltz.judge_action()
	Audio.play(&"jump", 0.05, -3.0)
	Events.player_action.emit(&"jump")


func _start_dash(move_input: Vector3) -> void:
	var direction := move_input.normalized() if move_input != Vector3.ZERO else _facing
	_saber.cancel()
	velocity.x = direction.x * dash_speed
	velocity.z = direction.z * dash_speed
	_dash_cooldown_left = dash_cooldown
	_dodged_this_dash = false
	_enter(State.DASH)
	Waltz.judge_action()
	Audio.play(&"dash")
	Events.player_action.emit(&"dash")


func _on_swing_started(swing: Dictionary, aim: Vector3) -> void:
	if state == State.RIDE:
		return
	_face(aim, true)
	var lunge: float = swing["lunge"]
	if lunge > 0.0:
		velocity.x = aim.x * lunge
		velocity.z = aim.z * lunge
	Events.player_action.emit(&"saber")


func _perfect_dodge() -> void:
	if _dodged_this_dash:
		return
	_dodged_this_dash = true
	StyleMeter.register(&"perfect_dodge")
	Audio.play(&"perfect_dodge", 0.0)
	Audio.play(&"dodge_flash", 0.0, 2.0)
	Audio.play(&"slowmo", 0.0, -4.0)
	Fx.perfect_dodge(global_position)
	Fx.slow_motion(DODGE_SLOW_TIME)
	_visual.spawn_ghost(Color(1.0, 1.0, 1.0, 0.8), 0.6)
	_visual.flash(0.12)
	_set_aura(mini(aura_level + 1, AURA_MAX))
	Events.player_action.emit(&"perfect_dodge")


func _tick_aura(delta: float) -> void:
	if aura_level == 0:
		return
	_aura_left -= delta
	if _aura_left <= 0.0:
		_set_aura(aura_level - 1)


func _set_aura(level: int) -> void:
	_aura_left = AURA_TIME
	if level == aura_level:
		return
	aura_level = level
	if _dodge_aura:
		_dodge_aura.set_level(level)
	aura_changed.emit(level)


func _start_taunt() -> void:
	_saber.cancel()
	_enter(State.TAUNT)
	Audio.play(&"taunt", 0.05)
	Fx.callout(global_position + Vector3.UP * 2.4, "CALLOUT_TAUNT", Color(1.0, 0.9, 0.5), 0.8)


func _finish_taunt() -> void:
	var watching := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if global_position.distance_to((node as Node3D).global_position) <= TAUNT_RADIUS:
			watching += 1
	if watching > 0:
		StyleMeter.register(&"taunt", minf(watching, 4.0))
	Events.player_action.emit(&"taunt")
	_enter(State.MOVE)


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0


func _face(direction: Vector3, instant := false) -> void:
	var flat_direction := IsoMath.flat(direction)
	if flat_direction.length_squared() < 0.0001:
		return
	_facing = flat_direction.normalized()
	if instant:
		_visual.rotation.y = IsoMath.yaw_of(_facing)


func _update_visual(delta: float) -> void:
	_visual.rotation.y = lerp_angle(_visual.rotation.y, IsoMath.yaw_of(_facing), 1.0 - exp(-20.0 * delta))
	var fallen_angle := PI * 0.5 if state == State.DEAD else 0.0
	_visual.rotation.x = lerpf(_visual.rotation.x, fallen_angle, 1.0 - exp(-10.0 * delta))
	var blinking := _invulnerable_left > 0.0 and state != State.DEAD and state != State.RIDE
	_visual.visible = not blinking or fmod(_invulnerable_left, 0.14) > 0.07


func current_animation() -> StringName:
	match state:
		State.DEAD:
			return &"death"
		State.HURT:
			return &"hurt"
		State.TAUNT:
			return &"taunt"
		State.DASH:
			return &"dash"
		State.SCOOP:
			return &"scoop"
		State.RIDE:
			return &"ride_attack" if _saber.is_swinging else &"ride"
	if _saber.is_swinging:
		return _saber.move_name()
	if time_since_throw < 0.3:
		return &"throw"
	if is_airborne():
		return &"jump" if velocity.y > 0.0 else &"fall"
	if planar_speed() > 0.4:
		return &"skate" if current_surface().grip < 0.5 and planar_speed() > 2.5 else &"run"
	return &"idle"


func _update_animation() -> void:
	var animation := current_animation()
	if animation != _animation:
		_animation = animation
		animation_changed.emit(animation)

