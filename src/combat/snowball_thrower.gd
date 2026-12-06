class_name SnowballThrower
extends Node3D

signal ammo_changed(ammo: int, max_ammo: int)

@export var snowball_scene: PackedScene
@export var cooldown := 0.3
@export var speed := 13.0
@export var lift := 2.5
@export var max_ammo := 8

var ammo := 0

var _cooldown_left := 0.0


func _ready() -> void:
	ammo = max_ammo
	ammo_changed.emit.call_deferred(ammo, max_ammo)


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta


func try_throw(aim: Vector3) -> bool:
	if _cooldown_left > 0.0 or snowball_scene == null:
		return false
	if ammo <= 0:
		_cooldown_left = cooldown
		Audio.play(&"empty_click", 0.05, -2.0)
		Events.player_action.emit(&"snowball_empty")
		return false
	_cooldown_left = cooldown
	ammo -= 1
	ammo_changed.emit(ammo, max_ammo)
	var ball: Snowball = snowball_scene.instantiate()
	get_tree().current_scene.add_child(ball)
	ball.global_position = global_position + aim * 0.5
	ball.launch(aim * speed + Vector3.UP * lift, get_parent())
	Audio.play(&"snowball_throw")
	return true


func refill(amount: int) -> int:
	var added := mini(amount, max_ammo - ammo)
	if added > 0:
		ammo += added
		ammo_changed.emit(ammo, max_ammo)
	return added

