class_name Wave
extends Node3D
## One group of enemies inside a Zone: every SpawnPoint child spawns at once.


func spawn() -> Array[Node3D]:
	var spawned: Array[Node3D] = []
	var level := get_tree().current_scene
	for child in get_children():
		var point := child as SpawnPoint
		if point == null or point.enemy_scene == null:
			continue
		var enemy: Node3D = point.enemy_scene.instantiate()
		# Placed before it enters the tree: a body added at the origin first
		# would shove whatever stands there.
		enemy.position = level.to_local(point.global_position)
		level.add_child(enemy)
		Fx.snow_burst(point.global_position + Vector3.UP * 0.5, 18)
		spawned.append(enemy)
		if enemy.is_in_group(&"boss"):
			Events.boss_spawned.emit(enemy)
	return spawned
