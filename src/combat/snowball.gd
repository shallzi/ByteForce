class_name Snowball
extends Area3D
## A thrown snowball: flies straight, bursts on the first thing it touches.

@export var lifetime := 1.1
@export var damage := 1
@export var knockback := 6.0
@export var stagger_time := 0.35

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
	_age += delta
	global_position += _velocity * delta
	if _age >= lifetime:
		_splat()


func _on_body_entered(body: Node3D) -> void:
	if _burst or body == _thrower:
		return
	var hittable: bool = body.has_method("take_hit") and (not body.has_method("can_be_hit") or body.can_be_hit())
	if hittable:
		body.take_hit(HitInfo.new(damage, _velocity.normalized() * knockback, stagger_time, false, _thrower))
		StyleMeter.register(&"snowball_hit")
		Fx.hitstop(0.02)
	_splat()


func _splat() -> void:
	if _burst:
		return
	_burst = true
	Fx.snow_burst(global_position, 10)
	Audio.play(&"snowball_hit")
	queue_free()
