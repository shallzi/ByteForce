class_name SnowballThrower
extends Node3D
## Ranged weapon. Snowballs are weak but fast: they keep the style combo
## alive from a distance and nudge mice onto the ice.

@export var snowball_scene: PackedScene
@export var cooldown := 0.3
@export var speed := 22.0

var _cooldown_left := 0.0


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta


func try_throw(aim: Vector3) -> bool:
	if _cooldown_left > 0.0 or snowball_scene == null:
		return false
	_cooldown_left = cooldown
	var ball: Snowball = snowball_scene.instantiate()
	# Added to the level, not to us, so it doesn't follow the Nutcracker around.
	get_tree().current_scene.add_child(ball)
	ball.global_position = global_position + aim * 0.5
	ball.launch(aim * speed, get_parent())
	Audio.play(&"snowball_throw")
	return true
