extends Node
## Global signal bus for events that many systems care about (HUD, score,
## camera). When one object simply talks to another, call it directly instead.

signal enemy_killed(enemy: Node3D)
signal player_health_changed(current: int, maximum: int)
signal player_died
signal shake_requested(strength: float)
## The Nutcracker did something on purpose: &"saber", &"snowball", &"dash"
## or &"mount". The tutorial listens to it.
signal player_action(action: StringName)

## Level flow: the HUD shows banners, the boss bar and so on.
signal zone_entered(zone: Node3D)
signal zone_cleared(zone: Node3D)
signal boss_spawned(boss: Node3D)
