class_name Player
extends CharacterBody3D
## The Nutcracker. Owns the state machine, movement and health.
## Weapons and enemy surfing live in child components, so each stays small:
## Saber, SnowballThrower and SurfController.

enum State { MOVE, ATTACK, DASH, RIDE, HURT, DEAD }

@export_group("Movement")
@export var move_speed := 7.0
@export var acceleration := 60.0
## Share of acceleration left mid-swing: the lunge carries you, more so on ice.
@export_range(0.0, 1.0) var attack_control := 0.25

@export_group("Dash")
@export var dash_speed := 17.0
@export var dash_time := 0.18
@export var dash_cooldown := 0.45

@export_group("Health")
## Health is counted in mandarins on the HUD.
@export var max_health := 5
@export var hurt_time := 0.35
@export var invulnerability_time := 1.0

var state := State.MOVE
var health := 0
## Seconds since the last snowball left the hand (the throw animation).
var time_since_throw := INF
## Tests and demos can point the Nutcracker without a mouse (non-zero = used).
var aim_override := Vector3.ZERO

var _state_time := 0.0
var _dash_cooldown_left := 0.0
var _invulnerable_left := 0.0
var _facing := Vector3.FORWARD
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _visual: NutcrackerModel = $Visual
@onready var _saber: Saber = $Saber
@onready var _thrower: SnowballThrower = $SnowballThrower
@onready var _surf: SurfController = $SurfController
@onready var _surface_sensor: SurfaceSensor = $SurfaceSensor


func _ready() -> void:
	add_to_group(&"player")
	health = max_health
	_saber.swing_started.connect(_on_swing_started)
	add_child(BeatRing.new())
	add_child(SkateFigure.new())
	# The HUD may not be ready yet, so announce health on the next frame.
	Events.player_health_changed.emit.call_deferred(health, max_health)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_dash_cooldown_left -= delta
	_invulnerable_left -= delta
	time_since_throw += delta
	# Always facing the cursor (riding faces the board's heading instead).
	if state != State.RIDE and state != State.DEAD:
		_face(get_aim_direction())

	var move_input := _read_move_input()
	if state == State.RIDE:
		_handle_ride_input()
	else:
		_handle_action_input(move_input)

	match state:
		State.MOVE:
			_walk(move_input, delta)
		State.ATTACK:
			# Committed attack: no steering, the lunge just fades out.
			velocity = SlidePhysics.steer(velocity, Vector3.ZERO, acceleration * attack_control, current_surface(), delta)
			if not _saber.is_swinging:
				_enter(State.MOVE)
		State.DASH:
			if _state_time >= dash_time:
				_enter(State.MOVE)
		State.RIDE:
			_surf.update_ride(delta, move_input)
		State.HURT:
			velocity = SlidePhysics.coast(velocity, current_surface(), delta)
			if _state_time >= hurt_time:
				_enter(State.MOVE)
		State.DEAD:
			velocity = SlidePhysics.coast(velocity, current_surface(), delta)

	# While riding, SurfController places us on top of the board instead.
	if state != State.RIDE:
		if not is_on_floor():
			velocity.y -= _gravity * delta
		move_and_slide()

	StyleMeter.track_player_motion(planar_speed(), delta)
	_update_visual(delta)


# --- Public API ---------------------------------------------------------------

func take_hit(hit: HitInfo) -> void:
	if state == State.DEAD:
		return
	if state == State.DASH:
		# Dashed through an attack: the most stylish way not to get hurt.
		StyleMeter.register(&"perfect_dodge")
		Audio.play(&"perfect_dodge", 0.0)
		return
	if state == State.RIDE or _invulnerable_left > 0.0:
		return

	health -= hit.damage
	velocity += hit.knockback
	_invulnerable_left = invulnerability_time
	_saber.cancel()
	StyleMeter.on_player_damaged()
	_visual.flash(0.1)
	Events.player_health_changed.emit(health, max_health)
	Fx.shake(0.5)
	Fx.hitstop(0.06)
	Audio.play(&"player_hurt")
	if health <= 0:
		_enter(State.DEAD)
		Events.player_died.emit()
	else:
		_enter(State.HURT)


## Healing pickups (mandarins, baursaks) will call this.
func heal(amount: int) -> void:
	if state == State.DEAD:
		return
	health = mini(health + amount, max_health)
	Events.player_health_changed.emit(health, max_health)


func is_alive() -> bool:
	return state != State.DEAD


func state_time() -> float:
	return _state_time


func planar_speed() -> float:
	return IsoMath.flat(velocity).length()


func current_surface() -> SurfaceProfile:
	return _surface_sensor.current


## True when a mouse close by can be ridden right now (for the HUD prompt).
func can_mount_now() -> bool:
	return state != State.RIDE and state != State.DEAD and _surf.find_board() != null


## Where attacks go: toward the mouse cursor (like in Hades), or straight
## ahead when the cursor sits right on top of the Nutcracker.
func get_aim_direction() -> Vector3:
	if aim_override != Vector3.ZERO:
		return IsoMath.flat(aim_override).normalized()
	var point: Variant = IsoMath.mouse_on_ground(get_viewport(), global_position.y)
	if point == null:
		return _facing
	var to_cursor := IsoMath.flat(point - global_position)
	return to_cursor.normalized() if to_cursor.length() > 0.3 else _facing


## Called by SurfController every frame of a ride.
func ride_follow(top_of_board: Vector3, heading: Vector3, board_velocity: Vector3) -> void:
	global_position = top_of_board
	velocity = board_velocity
	_face(heading)


## Called by SurfController when a ride ends for any reason.
func on_dismounted(launch_velocity: Vector3) -> void:
	velocity = launch_velocity
	_invulnerable_left = maxf(_invulnerable_left, 0.3)
	_enter(State.MOVE)


# --- Input --------------------------------------------------------------------

func _read_move_input() -> Vector3:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return IsoMath.screen_to_world(input, get_viewport().get_camera_3d())


func _handle_action_input(move_input: Vector3) -> void:
	if state == State.HURT or state == State.DEAD:
		return
	if Input.is_action_just_pressed(&"dash") and _dash_cooldown_left <= 0.0:
		_start_dash(move_input)
	elif Input.is_action_just_pressed(&"mount") and _surf.try_mount():
		_enter(State.RIDE)
		Events.player_action.emit(&"mount")
	elif Input.is_action_just_pressed(&"attack_saber") and state != State.DASH:
		_saber.attack(get_aim_direction())
		_enter(State.ATTACK)
	# Snowballs work alongside everything else: mixing weapons is the point.
	if Input.is_action_just_pressed(&"throw_snowball"):
		var aim := get_aim_direction()
		if _thrower.try_throw(aim):
			Waltz.judge_action()
			_face(aim, true)
			time_since_throw = 0.0
			Events.player_action.emit(&"snowball")


func _handle_ride_input() -> void:
	if Input.is_action_just_pressed(&"attack_saber"):
		_surf.dismount(true)
	elif Input.is_action_just_pressed(&"mount") or Input.is_action_just_pressed(&"dash"):
		_surf.dismount(false)
	elif Input.is_action_just_pressed(&"throw_snowball"):
		if _thrower.try_throw(get_aim_direction()):
			Waltz.judge_action()
			time_since_throw = 0.0
			Events.player_action.emit(&"snowball")


# --- Movement -----------------------------------------------------------------

func _walk(move_input: Vector3, delta: float) -> void:
	velocity = SlidePhysics.steer(velocity, move_input * move_speed, acceleration, current_surface(), delta)


func _start_dash(move_input: Vector3) -> void:
	var direction := move_input.normalized() if move_input != Vector3.ZERO else _facing
	_saber.cancel()
	velocity.x = direction.x * dash_speed
	velocity.z = direction.z * dash_speed
	_dash_cooldown_left = dash_cooldown
	_enter(State.DASH)
	Waltz.judge_action()
	Audio.play(&"dash")
	Events.player_action.emit(&"dash")


func _on_swing_started(swing: Dictionary, aim: Vector3) -> void:
	_face(aim, true)
	var lunge: float = swing["lunge"]
	velocity.x = aim.x * lunge
	velocity.z = aim.z * lunge
	Events.player_action.emit(&"saber")


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0


# --- Visuals ------------------------------------------------------------------

func _face(direction: Vector3, instant := false) -> void:
	var flat_direction := IsoMath.flat(direction)
	if flat_direction.length_squared() < 0.0001:
		return
	_facing = flat_direction.normalized()
	if instant:
		_visual.rotation.y = IsoMath.yaw_of(_facing)


func _update_visual(delta: float) -> void:
	_visual.rotation.y = lerp_angle(_visual.rotation.y, IsoMath.yaw_of(_facing), 1.0 - exp(-20.0 * delta))
	# A toy falls stiffly onto its back.
	var fallen_angle := PI * 0.5 if state == State.DEAD else 0.0
	_visual.rotation.x = lerpf(_visual.rotation.x, fallen_angle, 1.0 - exp(-10.0 * delta))
	# Blink while invulnerable after taking a hit.
	var blinking := _invulnerable_left > 0.0 and state != State.DEAD and state != State.RIDE
	_visual.visible = not blinking or fmod(_invulnerable_left, 0.14) > 0.07
