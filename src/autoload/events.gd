extends Node

signal enemy_killed(enemy: Node3D)
signal player_health_changed(current: int, maximum: int)
signal player_died
signal shake_requested(strength: float)
signal player_action(action: StringName)

signal zone_entered(zone: Node3D)
signal zone_cleared(zone: Node3D)
signal boss_spawned(boss: Node3D)
signal floor_entered(floor_index: int, title_key: String)

