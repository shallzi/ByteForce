class_name Wave
extends Node3D


func spawn() -> Array[Node3D]:
	var spawned: Array[Node3D] = []
	var level := get_tree().current_scene
	var queued := {}
	for child in get_children():
		var point := child as SpawnPoint
		if point == null or point.enemy_scene == null:
			continue
		var enemy: Node3D = point.enemy_scene.instantiate()
		var burrow := point.burrow
		enemy.position = level.to_local(burrow.start_point() if burrow else point.global_position)
		level.add_child(enemy)
		if burrow:
			var waiting: int = queued.get(burrow, 0)
			queued[burrow] = waiting + 1
			burrow.emerge(enemy, waiting * Burrow.QUEUE_GAP + spawned.size() * Burrow.ORDER_GAP)
		else:
			Fx.snow_burst(point.global_position + Vector3.UP * 0.5, 18)
		spawned.append(enemy)
		if enemy.is_in_group(&"boss"):
			Events.boss_spawned.emit(enemy)
	return spawned

