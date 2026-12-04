class_name EnemySpawner
extends Node3D
## Test-arena spawner: keeps a few mice alive around the Nutcracker.
## Spawn points are the Marker3D children. To be replaced by scripted
## per-zone encounters once the real level is laid out.

## Picked at random; list a scene several times to make it more common.
@export var enemy_scenes: Array[PackedScene] = []
@export var max_alive := 6
@export var spawn_interval := 2.0
@export var min_distance_to_player := 7.0

var _timer := 1.0
var _alive := []


func _physics_process(delta: float) -> void:
	_alive = _alive.filter(func(enemy) -> bool: return is_instance_valid(enemy) and enemy.is_in_group(&"enemies"))
	_timer -= delta
	if _timer > 0.0 or _alive.size() >= max_alive or enemy_scenes.is_empty():
		return
	_timer = spawn_interval
	var point := _pick_spawn_point()
	if point:
		_spawn_at(point.global_position)


func _pick_spawn_point() -> Marker3D:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var candidates: Array[Marker3D] = []
	for child in get_children():
		var marker := child as Marker3D
		if marker == null:
			continue
		if player == null or marker.global_position.distance_to(player.global_position) >= min_distance_to_player:
			candidates.append(marker)
	return candidates.pick_random() if not candidates.is_empty() else null


func _spawn_at(at: Vector3) -> void:
	var enemy: Node3D = enemy_scenes.pick_random().instantiate()
	# Placed before it enters the tree: a body added at the origin first
	# would shove whatever stands there.
	enemy.position = get_parent().to_local(at)
	get_parent().add_child(enemy)
	_alive.append(enemy)
	Fx.snow_burst(at + Vector3.UP * 0.5, 18)
