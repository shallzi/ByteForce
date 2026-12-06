class_name Snowball
extends Area3D

@export var damage := 1
@export var knockback := 6.0
@export var stagger_time := 0.35
@export var fall_gravity := 22.0
@export var lifetime := 2.0

var _velocity := Vector3.ZERO
var _thrower: Node
var _age := 0.0
var _burst := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func launch(velocity: Vector3, thrower: Node) -> void:
	_velocity = velocity
	_thrower = thrower


func _physics_process(delta: float) -> void:
	if _burst:
		return
	_age += delta
	_velocity.y -= fall_gravity * delta
	var step := _velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step, Layers.WORLD)
	var blocked := get_world_3d().direct_space_state.intersect_ray(query)
	if not blocked.is_empty():
		var normal: Vector3 = blocked["normal"]
		global_position = blocked["position"] + normal * 0.02
		var collider := blocked["collider"] as Node3D
		SnowSplat.stick(collider if collider else get_parent(), global_position, normal, 0.42 if normal.y > 0.7 else 0.32)
		if collider and collider.has_method("take_hit"):
			_on_body_entered(collider)
		else:
			_splat()
		return
	global_position += step
	if global_position.y < -0.5:
		SnowSplat.stick(get_parent(), Vector3(global_position.x, 0.02, global_position.z), Vector3.UP, 0.42)
		_splat()
	elif _age >= lifetime:
		_splat()


func _on_body_entered(body: Node3D) -> void:
	if _burst or body == _thrower:
		return
	var hittable: bool = body.has_method("take_hit") and (not body.has_method("can_be_hit") or body.can_be_hit())
	if hittable:
		body.take_hit(HitInfo.new(damage, IsoMath.flat(_velocity).normalized() * knockback, stagger_time, false, _thrower))
		StyleMeter.register(&"snowball_hit")
		Fx.hitstop(0.02)
		if body is MouseEnemy:
			var visual := body.get_node_or_null(^"Visual") as Node3D
			var facing := -IsoMath.flat(_velocity).normalized()
			SnowSplat.stick(visual if visual else body, global_position + facing * 0.15, facing, 0.24)
	_splat()


func _splat() -> void:
	if _burst:
		return
	_burst = true
	Fx.snow_burst(global_position, 10)
	Audio.play(&"snowball_hit")
	queue_free()

