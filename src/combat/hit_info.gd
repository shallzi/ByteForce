class_name HitInfo
extends RefCounted
## Everything a target needs to know about one hit. Anything with a
## `take_hit(hit: HitInfo)` method can be hit: mice, the Nutcracker,
## later snow forts and the Mouse King.

var damage: int
## Horizontal velocity added to the target (divided by its weight).
var knockback: Vector3
var stagger_time: float
## Knocked-down targets slide freely and can be ridden.
var knockdown: bool
var source: Node
## Seconds the target is frozen in a block of ice (the Grand Waltz, the
## skating figure); 0 = an ordinary hit.
var freeze := 0.0


func _init(p_damage := 1, p_knockback := Vector3.ZERO, p_stagger_time := 0.25, p_knockdown := false, p_source: Node = null) -> void:
	damage = p_damage
	knockback = p_knockback
	stagger_time = p_stagger_time
	knockdown = p_knockdown
	source = p_source
