class_name MouseEnemy
extends CharacterBody3D
## A soldier of the Mouse King. Scouts and armoured heavies share this script
## and differ only in exported stats (see mouse_scout.tscn, mouse_heavy.tscn).
##
## All movement goes through SlidePhysics, so mice skid on ice exactly like
## the Nutcracker does. Knocked-down mice slide freely and bowl over anything
## in their way — that's where most of the style points come from.

## Emitted while being ridden when the ride has to stop (wall crash, death).
signal board_crashed
## For health bars (the Mouse King's one on the HUD).
signal health_changed(current: int, maximum: int)

enum State { CHASE, WINDUP, STRIKE, STAGGER, KNOCKED_DOWN, RIDDEN, DEAD, FROZEN }

## Slower than this, a tumbling mouse just stops against things.
const BUMP_MIN_SPEED := 5.0
const WALL_SPLAT_SPEED := 8.0
## Stops the same pair of mice from bumping every frame while touching.
const BUMP_COOLDOWN := 0.4
const STRIKE_TIME := 0.35
const DEATH_SLIDE_TIME := 0.8
## Surfaces with less grip than this count as ice.
const ICE_GRIP := 0.4
## A frozen mouse is an ice puck: hits send it much further, it barely
## slows down, and it smashes into pieces against walls.
const FROZEN_KNOCKBACK := 1.6
const FROZEN_FRICTION := 0.5
const SHATTER_SPEED := 6.0
const SHATTER_DAMAGE := 3
const FROZEN_TINT := Color(0.55, 0.8, 1.0, 0.45)

@export_group("Stats")
@export var max_health := 3
@export var move_speed := 5.0
@export var acceleration := 28.0
## Incoming knockback is divided by weight.
@export var weight := 1.0

@export_group("Attack")
@export var attack_range := 1.3
@export var attack_damage := 1
@export var windup_time := 0.5
@export var strike_lunge := 6.0
@export var attack_cooldown := 1.2

@export_group("Balance")
## Knockback faster than this trips the mouse over.
@export var knockdown_speed := 8.0
## Heavies keep their footing on snow but fall over from any hit on ice.
@export var slips_on_ice := false
## Big mice can be ridden while merely staggered, not only when knocked down.
@export var mountable_when_staggered := false
@export var down_time := 1.1
## Height of the body when lying on its belly (about the capsule radius).
@export var lying_height := 0.3

var state := State.CHASE

var _health := 0
var _state_time := 0.0
var _stagger_time := 0.0
var _cooldown_left := 0.0
var _facing := Vector3.FORWARD
var _bump_cooldowns := {}  # instance id -> seconds until we may bump that body again
var _player: Player
var _scale_tween: Tween
var _frozen_time := 0.0
var _ice_block: IceBlock
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _visual: MouseModel = $Visual
@onready var _surface_sensor: SurfaceSensor = $SurfaceSensor


func _ready() -> void:
	add_to_group(&"enemies")
	_health = max_health
	# Spread out the first attacks so a fresh group doesn't strike in unison.
	_cooldown_left = randf_range(0.3, attack_cooldown)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_cooldown_left -= delta
	_tick_bump_cooldowns(delta)

	match state:
		State.CHASE:
			_chase(delta)
		State.WINDUP:
			_windup(delta)
		State.STRIKE:
			_coast(delta)
			if _state_time >= STRIKE_TIME:
				_cooldown_left = attack_cooldown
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
			pass  # SurfController drives our velocity.
		State.DEAD:
			_coast(delta)
			if _state_time >= DEATH_SLIDE_TIME:
				_pop()
				return
		State.FROZEN:
			_slide_frozen(delta)

	if not is_on_floor():
		velocity.y -= _gravity * delta
	var velocity_before_move := velocity
	move_and_slide()
	_resolve_impacts(velocity_before_move)
	_update_visual(delta)


# --- Public API ---------------------------------------------------------------

func can_be_hit() -> bool:
	return state != State.DEAD and state != State.RIDDEN


func take_hit(hit: HitInfo) -> void:
	if not can_be_hit():
		return
	if state == State.FROZEN:
		# The ice takes the blow and slides away with the mouse inside.
		velocity += hit.knockback * FROZEN_KNOCKBACK / weight
		_visual.flash(0.06, Color(0.85, 0.95, 1.0, 0.7))
		Audio.play(&"bump", 0.1, -4.0)
		if hit.freeze > 0.0:
			_frozen_time = maxf(_frozen_time, _freeze_duration(hit.freeze))
		return
	velocity += hit.knockback / weight
	_punch()
	Audio.play(&"mouse_squeak")
	_damage(hit.damage)
	if state == State.DEAD:
		return
	if hit.freeze > 0.0:
		freeze(hit.freeze)
		return
	var on_ice := get_surface().grip < ICE_GRIP
	if hit.knockdown or planar_speed() > knockdown_speed or (slips_on_ice and on_ice):
		_enter(State.KNOCKED_DOWN)
	elif state != State.KNOCKED_DOWN:
		_stagger_time = hit.stagger_time
		_enter(State.STAGGER)


## Encases the mouse in ice for `seconds` (less for heavy mice).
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


func can_be_mounted() -> bool:
	return state == State.KNOCKED_DOWN or (mountable_when_staggered and state == State.STAGGER)


func start_ride() -> void:
	_enter(State.RIDDEN)


func end_ride() -> void:
	if state == State.RIDDEN:
		_enter(State.KNOCKED_DOWN)


## SurfController sets our horizontal velocity every frame of a ride.
func drive(planar_velocity: Vector3) -> void:
	velocity.x = planar_velocity.x
	velocity.z = planar_velocity.z


func state_time() -> float:
	return _state_time


func get_surface() -> SurfaceProfile:
	return _surface_sensor.current


func planar_speed() -> float:
	return IsoMath.flat(velocity).length()


# --- Behaviour ----------------------------------------------------------------

func _chase(delta: float) -> void:
	var player := _find_player()
	if player == null or not player.is_alive():
		_coast(delta)
		return
	var to_player := IsoMath.flat(player.global_position - global_position)
	if to_player.length() <= attack_range and _cooldown_left <= 0.0:
		_enter(State.WINDUP)
		_telegraph()
		return
	# Same steering as the player: on ice mice overshoot and skid past.
	velocity = SlidePhysics.steer(velocity, to_player.normalized() * move_speed, acceleration, get_surface(), delta)
	_face(to_player)


func _windup(delta: float) -> void:
	_coast(delta)
	var player := _find_player()
	if player:
		_face(player.global_position - global_position)
	if _state_time >= windup_time:
		_strike()


func _strike() -> void:
	_enter(State.STRIKE)
	_tween_scale(Vector3.ONE, 0.12, Tween.TRANS_BACK)
	velocity += _facing * strike_lunge
	Audio.play(&"mouse_squeak", 0.15)
	var player := _find_player()
	if player == null:
		return
	var to_player := IsoMath.flat(player.global_position - global_position)
	if to_player.length() <= attack_range + 0.6 and _facing.dot(to_player.normalized()) > 0.4:
		player.take_hit(HitInfo.new(attack_damage, _facing * 7.0, 0.3, false, self))


func _coast(delta: float) -> void:
	velocity = SlidePhysics.coast(velocity, get_surface(), delta)


func _freeze_duration(seconds: float) -> float:
	return seconds / sqrt(weight)


func _slide_frozen(delta: float) -> void:
	var drag := exp(-FROZEN_FRICTION * delta)
	velocity.x *= drag
	velocity.z *= drag
	if is_instance_valid(_ice_block):
		_ice_block.set_crack(clampf((_state_time - _frozen_time + 0.8) / 0.8, 0.0, 1.0))
	if _state_time >= _frozen_time:
		_thaw(false)


## Out of the ice: melted (shaken, but fine) or smashed (hurts a lot).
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
	state = new_state
	_state_time = 0.0


func _find_player() -> Player:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	return _player


# --- Sliding impacts ----------------------------------------------------------

func _is_tumbling() -> bool:
	return state in [State.STAGGER, State.KNOCKED_DOWN, State.RIDDEN, State.DEAD, State.FROZEN]


## A fast-sliding mouse hits things: other mice get bowled over (momentum
## passes on like billiard balls), walls cause a painful "wall splat".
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
			# The floor never gets here: its normal is perpendicular to the slide.
			_wall_splat(other, collision.get_normal(), impact)
			return


func _bump_into(other: MouseEnemy, impact: Vector3) -> void:
	var id := other.get_instance_id()
	if _bump_cooldowns.has(id) or not other.can_be_hit():
		return
	_bump_cooldowns[id] = BUMP_COOLDOWN
	# A block of ice hits harder than a mouse.
	other.take_hit(HitInfo.new(2 if state == State.FROZEN else 1, impact * 0.85, 0.4, true, self))
	# We hand most of our momentum over and keep sliding at half speed.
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
	# Breakable decorations (snow forts, gift piles) take the hit too.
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


# --- Health -------------------------------------------------------------------

func _damage(amount: int) -> void:
	_health -= amount
	health_changed.emit(maxi(_health, 0), max_health)
	if _health <= 0 and state != State.DEAD:
		_die()


func _die() -> void:
	if state == State.RIDDEN:
		board_crashed.emit()
	if is_instance_valid(_ice_block):
		_ice_block.break_apart(true)
		_visual.frozen = false
		_visual.clear_tint()
	_enter(State.DEAD)
	remove_from_group(&"enemies")
	Events.enemy_killed.emit(self)


## The body slides on for a moment after death (still bowling others over),
## then vanishes in a puff of snow.
func _pop() -> void:
	Fx.snow_burst(global_position + Vector3.UP * 0.5, 20)
	Audio.play(&"mouse_squeak", 0.2)
	queue_free()


# --- Visuals ------------------------------------------------------------------

func _is_lying() -> bool:
	return state in [State.KNOCKED_DOWN, State.RIDDEN, State.DEAD]


func _face(direction: Vector3) -> void:
	var flat_direction := IsoMath.flat(direction)
	if flat_direction.length_squared() > 0.0001:
		_facing = flat_direction.normalized()


func _update_visual(delta: float) -> void:
	var lying := _is_lying()
	if lying and planar_speed() > 1.0:
		_face(velocity)  # Slide head first, belly down, like a sled.
	var blend := 1.0 - exp(-14.0 * delta)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, IsoMath.yaw_of(_facing), blend)
	_visual.rotation.x = lerpf(_visual.rotation.x, -PI * 0.5 if lying else 0.0, blend)
	_visual.position.y = lerpf(_visual.position.y, lying_height if lying else 0.0, blend)


## Wind-up cue: the mouse puffs up before it strikes.
func _telegraph() -> void:
	_tween_scale(Vector3.ONE * 1.25, windup_time, Tween.TRANS_SINE)


## Squash and a white flash on hit.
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
