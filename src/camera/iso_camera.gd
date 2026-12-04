class_name IsoCamera
extends Camera3D
## Orthographic isometric camera (Hades / Diablo-like angle) that follows
## a target smoothly and handles screen shake.

@export var target: Node3D
@export var pitch_degrees := -45.0
@export var yaw_degrees := 45.0
## Only needs to clear the level geometry: projection is orthographic.
@export var distance := 30.0
@export var follow_speed := 8.0
@export var max_shake_offset := 0.6
@export var shake_decay := 2.5

var _trauma := 0.0
var _focus := Vector3.ZERO


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	rotation_degrees = Vector3(pitch_degrees, yaw_degrees, 0.0)
	Events.shake_requested.connect(add_trauma)
	if target == null:
		target = get_tree().get_first_node_in_group(&"player") as Node3D
	if target:
		_focus = target.global_position
	_place(Vector2.ZERO)


## Shake builds up as "trauma" (0..1) and fades out over time.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	if is_instance_valid(target):
		# Frame-rate independent smoothing.
		_focus = _focus.lerp(target.global_position, 1.0 - exp(-follow_speed * delta))
	_trauma = maxf(_trauma - shake_decay * delta, 0.0)
	# Squared trauma: small hits stay subtle, big ones really kick.
	var strength := _trauma * _trauma * max_shake_offset
	_place(Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength)


func _place(shake_offset: Vector2) -> void:
	global_position = _focus + global_transform.basis.z * distance \
		+ global_transform.basis.x * shake_offset.x + global_transform.basis.y * shake_offset.y
